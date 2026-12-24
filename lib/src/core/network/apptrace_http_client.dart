import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Wrapping `package:http` [http.BaseClient] that records HTTP traffic into
/// [AppTraceCore] and serves active [MockRule] responses when matched.
class AppTraceHttpClient extends http.BaseClient {
  final http.Client _inner;
  final AppTraceCore _trace;

  AppTraceHttpClient([http.Client? inner, AppTraceCore? trace])
    : _inner = inner ?? http.Client(),
      _trace = trace ?? AppTraceCore.instance;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final method = request.method.toUpperCase();
    final url = request.url.toString();
    final mock = _trace.mockStore.findMatch(method, url);
    final shouldCapture = _trace.isCapturing;

    if (!shouldCapture && mock == null) {
      return _inner.send(request);
    }

    String? id;
    if (shouldCapture) {
      id = _trace.nextId();
      Object? requestBody;
      int? requestSize;
      if (_trace.config.captureRequestBody) {
        if (request is http.Request) {
          requestBody = request.body;
          requestSize = request.bodyBytes.length;
        } else if (request is http.MultipartRequest) {
          requestBody = {
            'fields': request.fields,
            'files': request.files
                .map(
                  (f) =>
                      '${f.field}: ${f.filename ?? 'file'} (${f.length} bytes)',
                )
                .toList(),
          };
        }
      }

      _trace.store.add(
        NetworkLog(
          id: id,
          method: method,
          url: url,
          requestTime: DateTime.now(),
          requestHeaders: _trace.config.sanitizeHeaders(request.headers),
          requestBody: _trace.config.sanitizeBody(requestBody),
          requestSize: requestSize,
          isMocked: mock != null,
          mockRuleId: mock?.id,
        ),
      );
    }

    if (mock != null) {
      if (mock.delayMs > 0) {
        await Future<void>.delayed(Duration(milliseconds: mock.delayMs));
      }
      final bytes = utf8.encode(mock.responseBody);
      if (id != null) {
        _trace.store.updateById(
          id,
          (current) => current.copyWith(
            statusCode: mock.statusCode,
            statusMessage: 'MOCK',
            responseTime: DateTime.now(),
            responseHeaders: _trace.config.sanitizeHeaders(
              mock.responseHeaders,
            ),
            responseBody: _trace.config.sanitizeBody(mock.responseBody),
            responseSize: bytes.length,
            isMocked: true,
            mockRuleId: mock.id,
          ),
        );
      }
      return http.StreamedResponse(
        http.ByteStream.fromBytes(bytes),
        mock.statusCode,
        contentLength: bytes.length,
        request: request,
        headers: mock.responseHeaders,
        reasonPhrase: 'MOCK',
      );
    }

    try {
      final response = await _inner.send(request);
      final bytes = await response.stream.toBytes();
      final bodyText = _trace.config.captureResponseBody
          ? _decodeBytes(bytes, response.headers)
          : null;

      if (id != null) {
        _trace.store.updateById(
          id,
          (current) => current.copyWith(
            statusCode: response.statusCode,
            statusMessage: response.reasonPhrase,
            responseTime: DateTime.now(),
            responseHeaders: _trace.config.sanitizeHeaders(response.headers),
            responseBody: _trace.config.sanitizeBody(bodyText),
            responseSize: bytes.length,
          ),
        );
      }

      return http.StreamedResponse(
        http.ByteStream.fromBytes(bytes),
        response.statusCode,
        contentLength: bytes.length,
        request: response.request,
        headers: response.headers,
        isRedirect: response.isRedirect,
        persistentConnection: response.persistentConnection,
        reasonPhrase: response.reasonPhrase,
      );
    } catch (error, stackTrace) {
      if (id != null) {
        _trace.store.updateById(
          id,
          (current) => current.copyWith(
            responseTime: DateTime.now(),
            error: error.toString(),
            stackTrace: stackTrace.toString(),
          ),
        );
      }
      rethrow;
    }
  }

  @override
  void close() {
    _inner.close();
  }

  static String _decodeBytes(List<int> bytes, Map<String, String> headers) {
    final contentType = headers.entries
        .firstWhere(
          (e) => e.key.toLowerCase() == 'content-type',
          orElse: () => const MapEntry('', ''),
        )
        .value
        .toLowerCase();
    if (contentType.startsWith('image/') ||
        contentType.startsWith('audio/') ||
        contentType.startsWith('video/') ||
        contentType.contains('octet-stream')) {
      return '[Binary data: ${bytes.length} bytes]';
    }
    return utf8.decode(bytes, allowMalformed: true);
  }
}
