import 'dart:convert';

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HarFormatter', () {
    final logs = [
      NetworkLog(
        id: 'h1',
        method: 'POST',
        url: 'https://api.example.com/v2/orders?dryRun=true',
        requestTime: DateTime.utc(2026, 12, 21, 10, 0, 0),
        responseTime: DateTime.utc(2026, 12, 21, 10, 0, 0, 210),
        statusCode: 201,
        statusMessage: 'Created',
        requestHeaders: const {'content-type': 'application/json'},
        requestBody: const {'item': 'book'},
        requestSize: 15,
        responseHeaders: const {'content-type': 'application/json'},
        responseBody: const {'id': 'ord_1'},
        responseSize: 14,
        isMocked: true,
      ),
      NetworkLog(
        id: 'h2',
        method: 'GET',
        url: 'https://api.example.com/v1/fail',
        requestTime: DateTime.utc(2026, 12, 21, 10, 1, 0),
        statusCode: 500,
        statusMessage: 'Server Error',
      ),
    ];

    final events = [
      TraceEvent(
        id: 'c1',
        type: TraceEventType.crash,
        title: 'StateError: bad state',
        subtitle: 'main.dart:12',
        timestamp: DateTime.utc(2026, 12, 21, 10, 2, 0),
      ),
      TraceEvent(
        id: 'a1',
        type: TraceEventType.anr,
        title: 'Main thread stalled',
        blockedMs: 5100,
        timestamp: DateTime.utc(2026, 12, 21, 10, 3, 0),
      ),
      TraceEvent(
        id: 'e1',
        type: TraceEventType.event,
        title: 'user_signed_in',
        timestamp: DateTime.utc(2026, 12, 21, 10, 4, 0),
      ),
    ];

    test('toHar produces valid HAR 1.2 schema with entries and timings', () {
      final decoded =
          jsonDecode(HarFormatter.toHar(logs)) as Map<String, dynamic>;
      final log = decoded['log'] as Map<String, dynamic>;
      expect(log['version'], '1.2');

      final entries = log['entries'] as List<dynamic>;
      expect(entries.length, 2);

      final first = entries.first as Map<String, dynamic>;
      expect(first['time'], 210);
      expect(first['comment'], contains('Mock Engine'));

      final req = first['request'] as Map<String, dynamic>;
      expect(req['method'], 'POST');
      expect((req['queryString'] as List<dynamic>).length, 1);
      expect(req['postData'], isNotNull);

      final res = first['response'] as Map<String, dynamic>;
      expect(res['status'], 201);
    });

    test(
      'toSessionJson summarizes counts and includes requests and events',
      () {
        final decoded = jsonDecode(
          HarFormatter.toSessionJson(
            logs: logs,
            events: events,
            appName: 'AppTrace',
          ),
        ) as Map<String, dynamic>;

        final summary = decoded['summary'] as Map<String, dynamic>;
        expect(summary['totalRequests'], 2);
        expect(summary['failedRequests'], 1);
        expect(summary['mockedRequests'], 1);
        expect(summary['crashes'], 1);
        expect(summary['anrs'], 1);
        expect(summary['events'], 1);
      },
    );

    test('toQaSummary highlights failed requests, crashes, and ANRs', () {
      final report = HarFormatter.toQaSummary(
        logs: logs,
        events: events,
        appName: 'AppTrace',
      );

      expect(report, contains('2 API (1 failed)'));
      expect(report, contains('1 Crash'));
      expect(report, contains('1 ANR'));
      expect(report, contains('1 Events'));
      expect(report, contains('[500] GET https://api.example.com/v1/fail'));
      expect(report, contains('StateError: bad state'));
      expect(report, contains('5100 ms'));
    });
  });
}
