import 'dart:convert';

import '../../domain/entities/network_log.dart';
import '../../domain/entities/trace_event.dart';

/// Exports full [AppTrace] sessions in industry-standard **HAR 1.2** format
/// (importable into Chrome DevTools, Charles Proxy, Postman, and Insomnia) as
/// well as a combined JSON debug bundle and plain-text QA summary.
abstract final class HarFormatter {
  static const JsonEncoder _pretty = JsonEncoder.withIndent('  ');

  /// Generates a HAR 1.2 JSON string from captured [logs].
  static String toHar(
    List<NetworkLog> logs, {
    String creatorName = 'AppTrace',
    String creatorVersion = '0.1.0',
  }) {
    final entries = logs.map((log) {
      final uri = log.uri;
      final queryString = uri == null
          ? const <Map<String, String>>[]
          : uri.queryParameters.entries
                .map((e) => {'name': e.key, 'value': e.value})
                .toList();

      final reqHeaders = log.requestHeaders.entries
          .map((e) => {'name': e.key, 'value': e.value})
          .toList();
      final resHeaders = log.responseHeaders.entries
          .map((e) => {'name': e.key, 'value': e.value})
          .toList();

      final reqBody = log.formattedRequestBody;
      final resBody = log.formattedResponseBody;
      final duration = log.durationMs ?? 0;

      return {
        'startedDateTime': log.requestTime.toUtc().toIso8601String(),
        'time': duration,
        'request': {
          'method': log.method,
          'url': log.url,
          'httpVersion': 'HTTP/1.1',
          'cookies': const <Object>[],
          'headers': reqHeaders,
          'queryString': queryString,
          if (reqBody != null && reqBody.isNotEmpty)
            'postData': {
              'mimeType':
                  _headerValue(log.requestHeaders, 'content-type') ??
                  'application/json',
              'text': reqBody,
            },
          'headersSize': -1,
          'bodySize': log.requestSize ?? -1,
        },
        'response': {
          'status': log.statusCode ?? 0,
          'statusText': log.statusMessage ?? (log.error ?? ''),
          'httpVersion': 'HTTP/1.1',
          'cookies': const <Object>[],
          'headers': resHeaders,
          'content': {
            'size': log.responseSize ?? 0,
            'mimeType':
                _headerValue(log.responseHeaders, 'content-type') ??
                'text/plain',
            'text': ?resBody,
          },
          'redirectURL': '',
          'headersSize': -1,
          'bodySize': log.responseSize ?? -1,
        },
        'cache': const <String, Object>{},
        'timings': {'send': 0, 'wait': duration, 'receive': 0},
        'comment': log.isMocked ? 'Served by AppTrace Mock Engine' : '',
      };
    }).toList();

    return _pretty.convert({
      'log': {
        'version': '1.2',
        'creator': {'name': creatorName, 'version': creatorVersion},
        'entries': entries,
      },
    });
  }

  /// Generates a complete JSON bundle containing network logs + events/crashes/ANRs.
  static String toSessionJson({
    required List<NetworkLog> logs,
    required List<TraceEvent> events,
    String appName = 'AppTrace',
  }) {
    return _pretty.convert({
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'app': appName,
      'summary': {
        'totalRequests': logs.length,
        'failedRequests': logs.where((l) => l.isError).length,
        'mockedRequests': logs.where((l) => l.isMocked).length,
        'crashes': events.where((e) => e.type == TraceEventType.crash).length,
        'anrs': events.where((e) => e.type == TraceEventType.anr).length,
        'events': events.where((e) => e.type == TraceEventType.event).length,
      },
      'requests': logs
          .map(
            (l) => {
              'id': l.id,
              'method': l.method,
              'url': l.url,
              'statusCode': l.statusCode,
              'durationMs': l.durationMs,
              'isMocked': l.isMocked,
              'error': l.error,
              'requestTime': l.requestTime.toIso8601String(),
            },
          )
          .toList(),
      'events': events
          .map(
            (e) => {
              'id': e.id,
              'type': e.type.name,
              'title': e.title,
              'subtitle': e.subtitle,
              'meta': e.meta,
              'blockedMs': e.blockedMs,
              'timestamp': e.timestamp.toIso8601String(),
            },
          )
          .toList(),
    });
  }

  /// Generates a concise plain-text QA bug report summary for Slack / Jira.
  static String toQaSummary({
    required List<NetworkLog> logs,
    required List<TraceEvent> events,
    String appName = 'AppTrace',
  }) {
    final failed = logs.where((l) => l.isError).toList();
    final crashes = events
        .where((e) => e.type == TraceEventType.crash)
        .toList();
    final anrs = events.where((e) => e.type == TraceEventType.anr).toList();

    final buffer = StringBuffer()
      ..writeln('=== $appName Debug Report ===')
      ..writeln('Exported: ${DateTime.now().toIso8601String()}')
      ..writeln(
        'Summary: ${logs.length} API (${failed.length} failed), '
        '${crashes.length} Crash, ${anrs.length} ANR, '
        '${events.length - crashes.length - anrs.length} Events',
      );

    if (failed.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Failed Requests ---');
      for (final log in failed.take(10)) {
        buffer.writeln(
          '- [${log.statusCode ?? 'ERR'}] ${log.method} ${log.url} (${log.durationMs ?? '-'} ms)',
        );
      }
    }

    if (crashes.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- Crashes ---');
      for (final c in crashes.take(5)) {
        buffer.writeln('- ${c.title} (${c.subtitle})');
      }
    }

    if (anrs.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('--- ANRs ---');
      for (final a in anrs.take(5)) {
        buffer.writeln('- ${a.title} (${a.blockedMs ?? '-'} ms)');
      }
    }

    return buffer.toString().trimRight();
  }

  static String? _headerValue(Map<String, String> headers, String key) {
    final target = key.toLowerCase();
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == target) return entry.value;
    }
    return null;
  }
}
