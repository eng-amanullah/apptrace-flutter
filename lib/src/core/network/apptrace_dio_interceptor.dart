import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Dio interceptor that records requests, responses, and errors into [AppTraceCore]
/// and intercepts matching requests when an active [MockRule] is configured.
class AppTraceDioInterceptor extends Interceptor {
  static const String _logIdKey = '_apptrace_log_id';
  final AppTraceCore _trace;

  AppTraceDioInterceptor([AppTraceCore? trace])
    : _trace = trace ?? AppTraceCore.instance;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final method = options.method.toUpperCase();
    final url = options.uri.toString();
    final mock = _trace.mockStore.findMatch(method, url);

    final shouldCapture = _trace.isCapturing;
    String? id;
    if (shouldCapture) {
      id = _trace.nextId();
      options.extra[_logIdKey] = id;

      final headers = _flattenHeaders(options.headers);
      final body = _trace.config.captureRequestBody ? options.data : null;
      final size = _estimateSize(body);

      _trace.store.add(
        NetworkLog(
          id: id,
          method: method,
          url: url,
          requestTime: DateTime.now(),
          requestHeaders: _trace.config.sanitizeHeaders(headers),
          requestBody: _trace.config.sanitizeBody(body),
          requestSize: size,
          isMocked: mock != null,
          mockRuleId: mock?.id,
        ),
      );
    }

    if (mock != null) {
      if (mock.delayMs > 0) {
        await Future<void>.delayed(Duration(milliseconds: mock.delayMs));
      }
      final parsedData = _tryDecodeJson(mock.responseBody);
      final responseHeaders = Headers();
      mock.responseHeaders.forEach((k, v) => responseHeaders.set(k, v));

      final response = Response<dynamic>(
        requestOptions: options,
        data: parsedData,
        statusCode: mock.statusCode,
        statusMessage: 'MOCK',
        headers: responseHeaders,
      );

      if (id != null) {
        final bodyBytes = utf8.encode(mock.responseBody);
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
            responseSize: bodyBytes.length,
            isMocked: true,
            mockRuleId: mock.id,
          ),
        );
      }

      handler.resolve(response);
      return;
    }

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final id = response.requestOptions.extra[_logIdKey] as String?;
    if (id != null) {
      final headers = _flattenHeaderList(response.headers.map);
      final body = _trace.config.captureResponseBody ? response.data : null;
      final size = _estimateSize(body);
      final now = DateTime.now();

      _trace.store.updateById(
        id,
        (current) => current.copyWith(
          statusCode: response.statusCode,
          statusMessage: response.statusMessage,
          responseTime: now,
          responseHeaders: _trace.config.sanitizeHeaders(headers),
          responseBody: _trace.config.sanitizeBody(body),
          responseSize: size,
        ),
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final id = err.requestOptions.extra[_logIdKey] as String?;
    if (id != null) {
      final response = err.response;
      final headers = response != null
          ? _flattenHeaderList(response.headers.map)
          : const <String, String>{};
      final body = (_trace.config.captureResponseBody && response != null)
          ? response.data
          : null;
      final now = DateTime.now();

      _trace.store.updateById(
        id,
        (current) => current.copyWith(
          statusCode: response?.statusCode,
          statusMessage: response?.statusMessage,
          responseTime: now,
          responseHeaders: _trace.config.sanitizeHeaders(headers),
          responseBody: _trace.config.sanitizeBody(body),
          responseSize: _estimateSize(body),
          error: err.message ?? err.type.name,
          stackTrace: err.stackTrace.toString(),
        ),
      );
    }
    handler.next(err);
  }

  static Object _tryDecodeJson(String source) {
    final trimmed = source.trim();
    if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
        (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
      try {
        return jsonDecode(trimmed) as Object;
      } catch (_) {
        return source;
      }
    }
    return source;
  }

  static Map<String, String> _flattenHeaders(Map<String, dynamic> raw) {
    final result = <String, String>{};
    for (final entry in raw.entries) {
      result[entry.key] = entry.value?.toString() ?? '';
    }
    return result;
  }

  static Map<String, String> _flattenHeaderList(Map<String, List<String>> raw) {
    final result = <String, String>{};
    for (final entry in raw.entries) {
      result[entry.key] = entry.value.join(', ');
    }
    return result;
  }

  static int? _estimateSize(Object? data) {
    if (data == null) return null;
    if (data is List<int>) return data.length;
    if (data is String) return utf8.encode(data).length;
    try {
      return utf8.encode(jsonEncode(data)).length;
    } catch (_) {
      return utf8.encode(data.toString()).length;
    }
  }
}
