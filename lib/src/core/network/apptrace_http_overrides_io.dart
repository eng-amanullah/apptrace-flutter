import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Installs a global [HttpOverrides] that routes all `dart:io` [HttpClient]
/// requests (including unwrapped `Dio` and `package:http` clients) through
/// [AppTraceCore] for capturing and API mocking on Android, iOS, and desktop.
void installGlobalHttpOverrides([AppTraceCore? trace]) {
  HttpOverrides.global = _AppTraceHttpOverrides(trace ?? AppTraceCore.instance);
}

class _AppTraceHttpOverrides extends HttpOverrides {
  final AppTraceCore _trace;

  _AppTraceHttpOverrides(this._trace);

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final inner = super.createHttpClient(context);
    return _AppTraceIoHttpClient(inner, _trace);
  }
}

class _AppTraceIoHttpClient implements HttpClient {
  final HttpClient _inner;
  final AppTraceCore _trace;

  _AppTraceIoHttpClient(this._inner, this._trace);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final upperMethod = method.toUpperCase();
    final mock = _trace.mockStore.findMatch(upperMethod, url.toString());
    if (mock != null) {
      return _MockIoHttpClientRequest(upperMethod, url, mock, _trace);
    }
    // Returned to the caller, which closes the HttpClientRequest.
    // ignore: close_sinks
    final request = await _inner.openUrl(method, url);
    return _TracingIoHttpClientRequest(request, _trace);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);

  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);

  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);

  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) => openUrl(method, Uri(scheme: 'http', host: host, port: port, path: path));

  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      open('GET', host, port, path);

  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      open('POST', host, port, path);

  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      open('PUT', host, port, path);

  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      open('DELETE', host, port, path);

  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      open('PATCH', host, port, path);

  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      open('HEAD', host, port, path);

  @override
  bool get autoUncompress => _inner.autoUncompress;
  @override
  set autoUncompress(bool value) => _inner.autoUncompress = value;

  @override
  Duration? get connectionTimeout => _inner.connectionTimeout;
  @override
  set connectionTimeout(Duration? value) => _inner.connectionTimeout = value;

  @override
  Duration get idleTimeout => _inner.idleTimeout;
  @override
  set idleTimeout(Duration value) => _inner.idleTimeout = value;

  @override
  int? get maxConnectionsPerHost => _inner.maxConnectionsPerHost;
  @override
  set maxConnectionsPerHost(int? value) => _inner.maxConnectionsPerHost = value;

  @override
  String? get userAgent => _inner.userAgent;
  @override
  set userAgent(String? value) => _inner.userAgent = value;

  @override
  void addCredentials(
    Uri url,
    String realm,
    HttpClientCredentials credentials,
  ) => _inner.addCredentials(url, realm, credentials);

  @override
  void addProxyCredentials(
    String host,
    int port,
    String realm,
    HttpClientCredentials credentials,
  ) => _inner.addProxyCredentials(host, port, realm, credentials);

  @override
  set authenticate(
    Future<bool> Function(Uri url, String scheme, String? realm)? f,
  ) => _inner.authenticate = f;

  @override
  set authenticateProxy(
    Future<bool> Function(String host, int port, String scheme, String? realm)?
    f,
  ) => _inner.authenticateProxy = f;

  @override
  set badCertificateCallback(
    bool Function(X509Certificate cert, String host, int port)? callback,
  ) => _inner.badCertificateCallback = callback;

  @override
  set connectionFactory(
    Future<ConnectionTask<Socket>> Function(
      Uri url,
      String? proxyHost,
      int? proxyPort,
    )?
    f,
  ) => _inner.connectionFactory = f;

  @override
  set findProxy(String Function(Uri url)? f) => _inner.findProxy = f;

  @override
  set keyLog(void Function(String line)? callback) => _inner.keyLog = callback;

  @override
  void close({bool force = false}) => _inner.close(force: force);
}

class _TracingIoHttpClientRequest implements HttpClientRequest {
  final HttpClientRequest _inner;
  final AppTraceCore _trace;
  final List<int> _bodyBytes = <int>[];

  _TracingIoHttpClientRequest(this._inner, this._trace);

  @override
  Future<HttpClientResponse> close() async {
    final shouldCapture = _trace.isCapturing;
    final id = shouldCapture ? _trace.nextId() : null;

    if (id != null) {
      final reqHeaders = _flattenIoHeaders(_inner.headers);
      final reqBody = _trace.config.captureRequestBody && _bodyBytes.isNotEmpty
          ? utf8.decode(_bodyBytes, allowMalformed: true)
          : null;
      _trace.store.add(
        NetworkLog(
          id: id,
          method: _inner.method.toUpperCase(),
          url: _inner.uri.toString(),
          requestTime: DateTime.now(),
          requestHeaders: _trace.config.sanitizeHeaders(reqHeaders),
          requestBody: _trace.config.sanitizeBody(reqBody),
          requestSize: _bodyBytes.isEmpty ? null : _bodyBytes.length,
        ),
      );
    }

    try {
      final response = await _inner.close();
      if (id == null) return response;

      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
      }
      final resHeaders = _flattenIoHeaders(response.headers);
      final resBody = _trace.config.captureResponseBody
          ? utf8.decode(bytes, allowMalformed: true)
          : null;

      _trace.store.updateById(
        id,
        (c) => c.copyWith(
          statusCode: response.statusCode,
          statusMessage: response.reasonPhrase,
          responseTime: DateTime.now(),
          responseHeaders: _trace.config.sanitizeHeaders(resHeaders),
          responseBody: _trace.config.sanitizeBody(resBody),
          responseSize: bytes.length,
        ),
      );

      return _BufferedHttpClientResponse(response, bytes);
    } catch (error, stackTrace) {
      if (id != null) {
        _trace.store.updateById(
          id,
          (c) => c.copyWith(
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
  void add(List<int> data) {
    if (_trace.config.captureRequestBody) _bodyBytes.addAll(data);
    _inner.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _inner.addError(error, stackTrace);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      add(chunk);
    }
  }

  @override
  void abort([Object? exception, StackTrace? stackTrace]) =>
      _inner.abort(exception, stackTrace);

  @override
  bool get bufferOutput => _inner.bufferOutput;
  @override
  set bufferOutput(bool value) => _inner.bufferOutput = value;

  @override
  HttpConnectionInfo? get connectionInfo => _inner.connectionInfo;

  @override
  int get contentLength => _inner.contentLength;
  @override
  set contentLength(int value) => _inner.contentLength = value;

  @override
  List<Cookie> get cookies => _inner.cookies;

  @override
  Future<HttpClientResponse> get done => _inner.done;

  @override
  Encoding get encoding => _inner.encoding;
  @override
  set encoding(Encoding value) => _inner.encoding = value;

  @override
  Future<void> flush() => _inner.flush();

  @override
  bool get followRedirects => _inner.followRedirects;
  @override
  set followRedirects(bool value) => _inner.followRedirects = value;

  @override
  HttpHeaders get headers => _inner.headers;

  @override
  int get maxRedirects => _inner.maxRedirects;
  @override
  set maxRedirects(int value) => _inner.maxRedirects = value;

  @override
  String get method => _inner.method;

  @override
  bool get persistentConnection => _inner.persistentConnection;
  @override
  set persistentConnection(bool value) => _inner.persistentConnection = value;

  @override
  Uri get uri => _inner.uri;

  @override
  void write(Object? object) {
    final text = object?.toString() ?? '';
    if (text.isNotEmpty) add(encoding.encode(text));
  }

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {
    write(objects.join(separator));
  }

  @override
  void writeCharCode(int charCode) => write(String.fromCharCode(charCode));

  @override
  void writeln([Object? object = '']) => write('$object\n');
}

class _MockIoHttpClientRequest implements HttpClientRequest {
  @override
  final String method;
  @override
  final Uri uri;
  final MockRule _mock;
  final AppTraceCore _trace;
  final _SimpleHttpHeaders _headers = _SimpleHttpHeaders();
  final List<int> _bodyBytes = <int>[];
  final Completer<HttpClientResponse> _done = Completer<HttpClientResponse>();

  @override
  bool bufferOutput = true;
  @override
  int contentLength = -1;
  @override
  Encoding encoding = utf8;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;

  _MockIoHttpClientRequest(this.method, this.uri, this._mock, this._trace);

  @override
  HttpHeaders get headers => _headers;

  @override
  List<Cookie> get cookies => const [];

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  Future<HttpClientResponse> get done => _done.future;

  @override
  void add(List<int> data) => _bodyBytes.addAll(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _bodyBytes.addAll(chunk);
    }
  }

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  Future<void> flush() async {}

  @override
  void write(Object? object) {
    final text = object?.toString() ?? '';
    if (text.isNotEmpty) _bodyBytes.addAll(encoding.encode(text));
  }

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) =>
      write(objects.join(separator));

  @override
  void writeCharCode(int charCode) => write(String.fromCharCode(charCode));

  @override
  void writeln([Object? object = '']) => write('$object\n');

  @override
  Future<HttpClientResponse> close() async {
    final requestTime = DateTime.now();
    if (_mock.delayMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: _mock.delayMs));
    }

    final resBytes = utf8.encode(_mock.responseBody);
    final responseHeaders = _SimpleHttpHeaders();
    _mock.responseHeaders.forEach(responseHeaders.set);

    if (_trace.isCapturing) {
      final reqBody = _bodyBytes.isEmpty
          ? null
          : utf8.decode(_bodyBytes, allowMalformed: true);
      _trace.store.add(
        NetworkLog(
          id: _trace.nextId(),
          method: method,
          url: uri.toString(),
          requestTime: requestTime,
          responseTime: DateTime.now(),
          requestHeaders: _trace.config.sanitizeHeaders(_headers.toMap()),
          requestBody: _trace.config.sanitizeBody(reqBody),
          requestSize: _bodyBytes.isEmpty ? null : _bodyBytes.length,
          statusCode: _mock.statusCode,
          statusMessage: 'MOCK',
          responseHeaders: _trace.config.sanitizeHeaders(_mock.responseHeaders),
          responseBody: _trace.config.sanitizeBody(_mock.responseBody),
          responseSize: resBytes.length,
          isMocked: true,
          mockRuleId: _mock.id,
        ),
      );
    }

    final response = _MockHttpClientResponse(
      statusCode: _mock.statusCode,
      headers: responseHeaders,
      bytes: resBytes,
    );
    if (!_done.isCompleted) _done.complete(response);
    return response;
  }
}

class _BufferedHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final HttpClientResponse _inner;
  final List<int> _bytes;

  _BufferedHttpClientResponse(this._inner, this._bytes);

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  X509Certificate? get certificate => _inner.certificate;
  @override
  HttpClientResponseCompressionState get compressionState =>
      _inner.compressionState;
  @override
  HttpConnectionInfo? get connectionInfo => _inner.connectionInfo;
  @override
  int get contentLength => _bytes.length;
  @override
  List<Cookie> get cookies => _inner.cookies;
  @override
  Future<Socket> detachSocket() => _inner.detachSocket();
  @override
  HttpHeaders get headers => _inner.headers;
  @override
  bool get isRedirect => _inner.isRedirect;
  @override
  bool get persistentConnection => _inner.persistentConnection;
  @override
  String get reasonPhrase => _inner.reasonPhrase;
  @override
  Future<HttpClientResponse> redirect([
    String? method,
    Uri? url,
    bool? followLoops,
  ]) => _inner.redirect(method, url, followLoops);
  @override
  List<RedirectInfo> get redirects => _inner.redirects;
  @override
  int get statusCode => _inner.statusCode;
}

class _MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  final int statusCode;
  @override
  final HttpHeaders headers;
  final List<int> _bytes;

  _MockHttpClientResponse({
    required this.statusCode,
    required this.headers,
    required this._bytes,
  });

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  X509Certificate? get certificate => null;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  HttpConnectionInfo? get connectionInfo => null;
  @override
  int get contentLength => _bytes.length;
  @override
  List<Cookie> get cookies => const [];
  @override
  Future<Socket> detachSocket() => throw UnsupportedError('mock response');
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => false;
  @override
  String get reasonPhrase => 'MOCK';
  @override
  Future<HttpClientResponse> redirect([
    String? method,
    Uri? url,
    bool? followLoops,
  ]) => throw UnsupportedError('mock response');
  @override
  List<RedirectInfo> get redirects => const [];
}

class _SimpleHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = <String, List<String>>{};

  @override
  bool chunkedTransferEncoding = false;
  @override
  int contentLength = -1;
  @override
  ContentType? contentType;
  @override
  DateTime? date;
  @override
  DateTime? expires;
  @override
  String? host;
  @override
  DateTime? ifModifiedSince;
  @override
  bool persistentConnection = false;
  @override
  int? port;

  Map<String, String> toMap() => _map.map((k, v) => MapEntry(k, v.join(', ')));

  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    final key = name.toLowerCase();
    _map.putIfAbsent(key, () => <String>[]).add(value.toString());
  }

  @override
  void clear() => _map.clear();

  @override
  void forEach(void Function(String name, List<String> values) action) =>
      _map.forEach(action);

  @override
  void noFolding(String name) {}

  @override
  void remove(String name, Object value) {
    _map[name.toLowerCase()]?.remove(value.toString());
  }

  @override
  void removeAll(String name) => _map.remove(name.toLowerCase());

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _map[name.toLowerCase()] = <String>[value.toString()];
  }

  @override
  String? value(String name) {
    final values = _map[name.toLowerCase()];
    return (values == null || values.isEmpty) ? null : values.first;
  }
}

Map<String, String> _flattenIoHeaders(HttpHeaders headers) {
  final map = <String, String>{};
  headers.forEach((name, values) {
    map[name] = values.join(', ');
  });
  return map;
}
