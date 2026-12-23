import 'dart:convert';

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TraceShareFormatter', () {
    final sampleLog = NetworkLog(
      id: 'log-1',
      method: 'POST',
      url: 'https://api.example.com/v2/checkout/confirm',
      requestTime: DateTime.utc(2026, 12, 21, 14, 22, 8),
      responseTime: DateTime.utc(2026, 12, 21, 14, 22, 8, 142),
      statusCode: 201,
      statusMessage: 'Created',
      requestHeaders: const {'Authorization': '••••••'},
      requestBody: const {'cartId': 'c1'},
      responseHeaders: const {'content-type': 'application/json'},
      responseBody: const {'orderId': 'o1'},
      isMocked: true,
      mockRuleId: 'm1',
    );

    final sampleEvent = TraceEvent(
      id: 'ev-1',
      type: TraceEventType.crash,
      title: 'NullPointerException',
      subtitle: 'MainScreen.dart:42',
      meta: 'Uncaught',
      timestamp: DateTime.utc(2026, 12, 21, 14, 22, 8),
      details: const {'screen': 'home'},
      stackTrace: '#0 main',
    );

    test('networkToText includes method, status, headers, and bodies', () {
      final text = TraceShareFormatter.networkToText(sampleLog);
      expect(
        text,
        contains('POST https://api.example.com/v2/checkout/confirm'),
      );
      expect(text, contains('Status: 201 Created'));
      expect(text, contains('Mocked: true'));
      expect(text, contains('Authorization: ••••••'));
      expect(text, contains('"cartId": "c1"'));
      expect(text, contains('"orderId": "o1"'));
    });

    test('networkToJson produces valid JSON containing all fields', () {
      final jsonStr = TraceShareFormatter.networkToJson(sampleLog);
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(map['method'], 'POST');
      expect(map['statusCode'], 201);
      expect(map['durationMs'], 142);
      expect(map['isMocked'], isTrue);
    });

    test(
      'eventToText and eventToJson format event details and stack trace',
      () {
        final text = TraceShareFormatter.eventToText(sampleEvent);
        expect(text, contains('[CRASH] NullPointerException'));
        expect(text, contains('#0 main'));

        final jsonStr = TraceShareFormatter.eventToJson(sampleEvent);
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        expect(map['type'], 'crash');
        expect(map['badge'], 'CRASH');
      },
    );

    test('builds safe filenames for network and event exports', () {
      expect(
        TraceShareFormatter.fileNameForNetwork(sampleLog, 'json'),
        'apptrace_post_v2_checkout_confirm.json',
      );
      expect(
        TraceShareFormatter.fileNameForEvent(sampleEvent, '.txt'),
        'apptrace_crash_nullpointerexception.txt',
      );
    });
  });
}
