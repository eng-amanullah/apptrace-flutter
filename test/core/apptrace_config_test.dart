import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTraceConfig', () {
    test('sanitizeHeaders masks configured headers case-insensitively', () {
      const config = AppTraceConfig(enabled: true);
      final sanitized = config.sanitizeHeaders({
        'Authorization': 'Bearer abc',
        'x-api-key': 'secret',
        'Content-Type': 'application/json',
      });

      expect(sanitized['Authorization'], '••••••');
      expect(sanitized['x-api-key'], '••••••');
      expect(sanitized['Content-Type'], 'application/json');
    });

    test('sanitizeHeaders returns copy when redactedHeaders is empty', () {
      const config = AppTraceConfig(enabled: true, redactedHeaders: {});
      final input = {'Authorization': 'Bearer abc'};
      final output = config.sanitizeHeaders(input);

      expect(output, equals(input));
      expect(identical(output, input), isFalse);
    });

    test('sanitizeBody truncates strings longer than maxBodyLength', () {
      const config = AppTraceConfig(enabled: true, maxBodyLength: 10);
      final result = config.sanitizeBody('0123456789abcdef') as String;

      expect(result, startsWith('0123456789'));
      expect(result, contains('[truncated 6 chars]'));
      expect(config.sanitizeBody(null), isNull);
    });

    test('copyWith updates only provided fields', () {
      const original = AppTraceConfig(enabled: true, maxLogs: 100);
      final updated = original.copyWith(maxBodyLength: 2048);

      expect(updated.enabled, isTrue);
      expect(updated.maxLogs, 100);
      expect(updated.maxBodyLength, 2048);
    });
  });

  group('CurlFormatter', () {
    test('formats method, headers, body, and URL', () {
      final log = NetworkLog(
        id: '1',
        method: 'POST',
        url: 'https://api.example.com/items',
        requestTime: DateTime(2026, 1, 1),
        requestHeaders: const {'Content-Type': 'application/json'},
        requestBody: const {'name': 'Book'},
      );

      final curl = log.toCurl();
      expect(curl, contains('curl -X POST'));
      expect(curl, contains("-H 'Content-Type: application/json'"));
      expect(curl, contains('--data-raw \'{"name":"Book"}\''));
      expect(curl, contains("'https://api.example.com/items'"));
    });

    test('redacts sensitive headers when requested', () {
      final log = NetworkLog(
        id: '2',
        method: 'GET',
        url: 'https://api.example.com/me',
        requestTime: DateTime(2026, 1, 1),
        requestHeaders: const {
          'Authorization': 'Bearer real-token',
          'Accept': 'application/json',
        },
      );

      final curl = log.toCurl(redactedHeaders: const {'authorization'});
      expect(curl, contains("-H 'Authorization: ••••••'"));
      expect(curl, isNot(contains('real-token')));
      expect(curl, contains("-H 'Accept: application/json'"));
    });
  });
}
