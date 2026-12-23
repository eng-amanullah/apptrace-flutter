import 'dart:convert';

import '../../domain/entities/network_log.dart';
import '../../domain/entities/trace_event.dart';

/// Formats [NetworkLog] and [TraceEvent] records for clipboard copy, text
/// sharing, and file exports (`.json`, `.txt`, cURL).
abstract final class TraceShareFormatter {
  static const JsonEncoder _prettyJson = JsonEncoder.withIndent('  ');

  /// Builds a readable multi-section plain text report for a [NetworkLog].
  static String networkToText(NetworkLog log) {
    final buffer = StringBuffer()
      ..writeln('${log.method} ${log.url}')
      ..writeln(
        'Status: ${log.statusCode ?? (log.error != null ? 'ERROR' : 'PENDING')}'
        '${log.statusMessage != null && log.statusMessage!.isNotEmpty ? ' ${log.statusMessage}' : ''}',
      )
      ..writeln('Time: ${log.requestTime.toIso8601String()}')
      ..writeln('Duration: ${log.durationMs ?? '-'} ms')
      ..writeln('Mocked: ${log.isMocked}');

    if (log.error != null) {
      buffer
        ..writeln()
        ..writeln('--- Error ---')
        ..writeln(log.error);
    }

    if (log.requestHeaders.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Request Headers ---');
      for (final entry in log.requestHeaders.entries) {
        buffer.writeln('${entry.key}: ${entry.value}');
      }
    }

    final reqBody = log.formattedRequestBody;
    if (reqBody != null && reqBody.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Request Body ---')
        ..writeln(reqBody);
    }

    if (log.responseHeaders.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Response Headers ---');
      for (final entry in log.responseHeaders.entries) {
        buffer.writeln('${entry.key}: ${entry.value}');
      }
    }

    final resBody = log.formattedResponseBody;
    if (resBody != null && resBody.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Response Body ---')
        ..writeln(resBody);
    }

    if (log.stackTrace != null && log.stackTrace!.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Stack Trace ---')
        ..writeln(log.stackTrace);
    }

    return buffer.toString().trimRight();
  }

  /// Serializes a [NetworkLog] to pretty-printed JSON.
  static String networkToJson(NetworkLog log) {
    return _prettyJson.convert({
      'id': log.id,
      'method': log.method,
      'url': log.url,
      'requestTime': log.requestTime.toIso8601String(),
      'responseTime': log.responseTime?.toIso8601String(),
      'durationMs': log.durationMs,
      'statusCode': log.statusCode,
      'statusMessage': log.statusMessage,
      'isMocked': log.isMocked,
      'mockRuleId': log.mockRuleId,
      'requestHeaders': log.requestHeaders,
      'requestBody': log.requestBody,
      'requestSize': log.requestSize,
      'responseHeaders': log.responseHeaders,
      'responseBody': log.responseBody,
      'responseSize': log.responseSize,
      'error': log.error,
      'stackTrace': log.stackTrace,
    });
  }

  /// Builds a readable plain text report for a [TraceEvent].
  static String eventToText(TraceEvent event) {
    final buffer = StringBuffer()
      ..writeln('[${event.badgeLabel}] ${event.title}')
      ..writeln('Time: ${event.timestamp.toIso8601String()}');
    if (event.subtitle.isNotEmpty) buffer.writeln('Detail: ${event.subtitle}');
    if (event.meta.isNotEmpty) buffer.writeln('Source: ${event.meta}');
    if (event.blockedMs != null) {
      buffer.writeln('Blocked: ${event.blockedMs} ms');
    }
    final details = event.formattedDetails;
    if (details != null && details.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Payload ---')
        ..writeln(details);
    }
    if (event.stackTrace != null && event.stackTrace!.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Stack Trace ---')
        ..writeln(event.stackTrace);
    }
    return buffer.toString().trimRight();
  }

  /// Serializes a [TraceEvent] to pretty-printed JSON.
  static String eventToJson(TraceEvent event) {
    return _prettyJson.convert({
      'id': event.id,
      'type': event.type.name,
      'badge': event.badgeLabel,
      'title': event.title,
      'subtitle': event.subtitle,
      'meta': event.meta,
      'timestamp': event.timestamp.toIso8601String(),
      'blockedMs': event.blockedMs,
      'details': event.details,
      'stackTrace': event.stackTrace,
    });
  }

  /// Builds a safe filename for exported files.
  static String fileNameForNetwork(NetworkLog log, String extension) {
    final slug = '${log.method}_${log.path}'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final ext = extension.startsWith('.') ? extension : '.$extension';
    return 'apptrace_${slug.isEmpty ? 'request' : slug}$ext';
  }

  /// Builds a safe filename for exported [TraceEvent] files.
  static String fileNameForEvent(TraceEvent event, String extension) {
    final slug = '${event.type.name}_${event.title}'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final trimmed = slug.length > 48 ? slug.substring(0, 48) : slug;
    final ext = extension.startsWith('.') ? extension : '.$extension';
    return 'apptrace_${trimmed.isEmpty ? 'event' : trimmed}$ext';
  }
}
