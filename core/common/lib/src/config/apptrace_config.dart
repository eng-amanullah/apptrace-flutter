import 'package:flutter/foundation.dart';

/// Configuration options for [AppTraceCore].
class AppTraceConfig {
  /// Whether network capturing is active. Defaults to [kDebugMode].
  final bool enabled;

  /// Maximum number of transactions kept in the in-memory ring buffer.
  final int maxLogs;

  /// Maximum character length kept per string body before truncating.
  final int maxBodyLength;

  /// Whether to record request payloads.
  final bool captureRequestBody;

  /// Whether to record response payloads.
  final bool captureResponseBody;

  /// Lowercase header names whose values are masked in stored logs.
  final Set<String> redactedHeaders;

  /// Optional manual host overrides displayed in the Inspector Hub header.
  /// When empty, domains are auto-detected from captured network traffic.
  final Set<String> appDomains;

  const AppTraceConfig({
    this.enabled = kDebugMode,
    this.maxLogs = 300,
    this.maxBodyLength = 100 * 1024,
    this.captureRequestBody = true,
    this.captureResponseBody = true,
    this.redactedHeaders = const {
      'authorization',
      'cookie',
      'set-cookie',
      'proxy-authorization',
      'x-api-key',
    },
    this.appDomains = const {},
  });

  /// Returns a copy of [headers] with configured sensitive headers masked.
  Map<String, String> sanitizeHeaders(Map<String, String> headers) {
    if (redactedHeaders.isEmpty) return Map<String, String>.from(headers);
    final sanitized = <String, String>{};
    for (final entry in headers.entries) {
      if (redactedHeaders.contains(entry.key.toLowerCase())) {
        sanitized[entry.key] = '••••••';
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  /// Truncates overly large string bodies to avoid unbounded memory growth.
  Object? sanitizeBody(Object? body) {
    if (body == null) return null;
    if (body is String && body.length > maxBodyLength) {
      return '${body.substring(0, maxBodyLength)}\n... [truncated ${body.length - maxBodyLength} chars]';
    }
    return body;
  }

  /// Returns a copy of this configuration with the given fields replaced.
  AppTraceConfig copyWith({
    bool? enabled,
    int? maxLogs,
    int? maxBodyLength,
    bool? captureRequestBody,
    bool? captureResponseBody,
    Set<String>? redactedHeaders,
    Set<String>? appDomains,
  }) {
    return AppTraceConfig(
      enabled: enabled ?? this.enabled,
      maxLogs: maxLogs ?? this.maxLogs,
      maxBodyLength: maxBodyLength ?? this.maxBodyLength,
      captureRequestBody: captureRequestBody ?? this.captureRequestBody,
      captureResponseBody: captureResponseBody ?? this.captureResponseBody,
      redactedHeaders: redactedHeaders ?? this.redactedHeaders,
      appDomains: appDomains ?? this.appDomains,
    );
  }
}
