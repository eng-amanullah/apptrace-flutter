import 'dart:convert';

import '../../domain/entities/network_log.dart';

/// Generates shell-safe cURL commands from a [NetworkLog].
class CurlFormatter {
  const CurlFormatter._();

  static String format(
    NetworkLog log, {
    Set<String> redactedHeaders = const {},
  }) {
    final buffer = StringBuffer()..write('curl -X ${log.method.toUpperCase()}');

    for (final entry in log.requestHeaders.entries) {
      final lowerKey = entry.key.toLowerCase();
      if (lowerKey == 'content-length') continue;
      final value = redactedHeaders.contains(lowerKey) ? '••••••' : entry.value;
      buffer.write(" \\\n  -H '${_escape(entry.key)}: ${_escape(value)}'");
    }

    final bodyString = _stringifyBody(log.requestBody);
    if (bodyString != null && bodyString.isNotEmpty) {
      buffer.write(" \\\n  --data-raw '${_escape(bodyString)}'");
    }

    buffer.write(" \\\n  '${_escape(log.url)}'");
    return buffer.toString();
  }

  static String? _stringifyBody(Object? body) {
    if (body == null) return null;
    if (body is String) return body;
    if (body is Map || body is List) {
      try {
        return jsonEncode(body);
      } catch (_) {
        return body.toString();
      }
    }
    return body.toString();
  }

  static String _escape(String input) => input.replaceAll("'", "'\\''");
}
