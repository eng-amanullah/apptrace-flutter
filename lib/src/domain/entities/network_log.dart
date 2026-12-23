import 'dart:convert';

import '../../core/format/curl_formatter.dart';

/// Status group used to filter captured network logs.
enum NetworkStatusGroup {
  info1xx,
  success2xx,
  redirect3xx,
  clientError4xx,
  serverError5xx,
  error,
  pending,
}

/// Immutable representation of a captured HTTP request/response transaction.
class NetworkLog {
  final String id;
  final String method;
  final String url;
  final DateTime requestTime;
  final Map<String, String> requestHeaders;
  final Object? requestBody;
  final int? requestSize;

  final int? statusCode;
  final String? statusMessage;
  final DateTime? responseTime;
  final Map<String, String> responseHeaders;
  final Object? responseBody;
  final int? responseSize;

  final String? error;
  final String? stackTrace;
  final bool isMocked;
  final String? mockRuleId;

  const NetworkLog({
    required this.id,
    required this.method,
    required this.url,
    required this.requestTime,
    this.requestHeaders = const {},
    this.requestBody,
    this.requestSize,
    this.statusCode,
    this.statusMessage,
    this.responseTime,
    this.responseHeaders = const {},
    this.responseBody,
    this.responseSize,
    this.error,
    this.stackTrace,
    this.isMocked = false,
    this.mockRuleId,
  });

  Uri? get uri => Uri.tryParse(url);

  String get host => uri?.host ?? '';

  String get path => (uri?.path.isNotEmpty ?? false) ? uri!.path : '/';

  Duration? get duration => responseTime?.difference(requestTime);

  int? get durationMs => duration?.inMilliseconds;

  bool get isPending => statusCode == null && error == null;

  bool get isError =>
      error != null || (statusCode != null && statusCode! >= 400);

  bool get isSuccess =>
      statusCode != null && statusCode! >= 200 && statusCode! < 300;

  String? get contentType =>
      _findHeader(responseHeaders, 'content-type') ??
      _findHeader(requestHeaders, 'content-type');

  NetworkStatusGroup get statusGroup {
    if (error != null && statusCode == null) return NetworkStatusGroup.error;
    final code = statusCode;
    if (code == null) return NetworkStatusGroup.pending;
    if (code >= 100 && code < 200) return NetworkStatusGroup.info1xx;
    if (code >= 200 && code < 300) return NetworkStatusGroup.success2xx;
    if (code >= 300 && code < 400) return NetworkStatusGroup.redirect3xx;
    if (code >= 400 && code < 500) return NetworkStatusGroup.clientError4xx;
    if (code >= 500) return NetworkStatusGroup.serverError5xx;
    return NetworkStatusGroup.error;
  }

  /// Returns a pretty-printed string version of [requestBody] when possible.
  String? get formattedRequestBody => formatBody(requestBody);

  /// Returns a pretty-printed string version of [responseBody] when possible.
  String? get formattedResponseBody => formatBody(responseBody);

  /// Builds a copy-pastable cURL command for this request.
  String toCurl({Set<String> redactedHeaders = const {}}) {
    return CurlFormatter.format(this, redactedHeaders: redactedHeaders);
  }

  NetworkLog copyWith({
    String? id,
    String? method,
    String? url,
    DateTime? requestTime,
    Map<String, String>? requestHeaders,
    Object? requestBody,
    int? requestSize,
    int? statusCode,
    String? statusMessage,
    DateTime? responseTime,
    Map<String, String>? responseHeaders,
    Object? responseBody,
    int? responseSize,
    String? error,
    String? stackTrace,
    bool? isMocked,
    String? mockRuleId,
  }) {
    return NetworkLog(
      id: id ?? this.id,
      method: method ?? this.method,
      url: url ?? this.url,
      requestTime: requestTime ?? this.requestTime,
      requestHeaders: requestHeaders ?? this.requestHeaders,
      requestBody: requestBody ?? this.requestBody,
      requestSize: requestSize ?? this.requestSize,
      statusCode: statusCode ?? this.statusCode,
      statusMessage: statusMessage ?? this.statusMessage,
      responseTime: responseTime ?? this.responseTime,
      responseHeaders: responseHeaders ?? this.responseHeaders,
      responseBody: responseBody ?? this.responseBody,
      responseSize: responseSize ?? this.responseSize,
      error: error ?? this.error,
      stackTrace: stackTrace ?? this.stackTrace,
      isMocked: isMocked ?? this.isMocked,
      mockRuleId: mockRuleId ?? this.mockRuleId,
    );
  }

  static String? formatBody(Object? body) {
    if (body == null) return null;
    if (body is String) {
      final trimmed = body.trim();
      if (trimmed.isEmpty) return '';
      if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
          (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
        try {
          final decoded = jsonDecode(trimmed);
          return const JsonEncoder.withIndent('  ').convert(decoded);
        } catch (_) {
          return body;
        }
      }
      return body;
    }
    if (body is Map || body is List) {
      try {
        return const JsonEncoder.withIndent('  ').convert(body);
      } catch (_) {
        return body.toString();
      }
    }
    return body.toString();
  }

  static String? _findHeader(Map<String, String> headers, String key) {
    final target = key.toLowerCase();
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == target) {
        return entry.value;
      }
    }
    return null;
  }
}

/// Filter criteria for querying captured [NetworkLog] entries.
class NetworkLogFilter {
  final String query;
  final Set<String> methods;
  final Set<NetworkStatusGroup> statusGroups;

  const NetworkLogFilter({
    this.query = '',
    this.methods = const {},
    this.statusGroups = const {},
  });

  bool matches(NetworkLog log) {
    if (methods.isNotEmpty && !methods.contains(log.method.toUpperCase())) {
      return false;
    }
    if (statusGroups.isNotEmpty && !statusGroups.contains(log.statusGroup)) {
      return false;
    }
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isNotEmpty) {
      final statusMatch = log.statusCode?.toString().contains(trimmed) ?? false;
      final urlMatch = log.url.toLowerCase().contains(trimmed);
      final methodMatch = log.method.toLowerCase().contains(trimmed);
      final errorMatch = log.error?.toLowerCase().contains(trimmed) ?? false;
      if (!urlMatch && !methodMatch && !statusMatch && !errorMatch) {
        return false;
      }
    }
    return true;
  }
}
