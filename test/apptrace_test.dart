import 'dart:convert';

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    AppTrace.init(config: const AppTraceConfig(enabled: true, maxLogs: 50));
    AppTrace.resume();
    AppTrace.clearAll();
    AppTrace.instance.mockStore.clear();
  });

  group('AppTraceStore', () {
    test('stores newest logs first and enforces maxLogs ring buffer', () {
      final store = AppTraceStore(maxLogs: 2);
      store.add(
        NetworkLog(
          id: '1',
          method: 'GET',
          url: 'https://example.com/1',
          requestTime: DateTime(2026, 1, 1),
        ),
      );
      store.add(
        NetworkLog(
          id: '2',
          method: 'GET',
          url: 'https://example.com/2',
          requestTime: DateTime(2026, 1, 1),
        ),
      );
      store.add(
        NetworkLog(
          id: '3',
          method: 'GET',
          url: 'https://example.com/3',
          requestTime: DateTime(2026, 1, 1),
        ),
      );

      expect(store.logs.map((e) => e.id).toList(), ['3', '2']);
    });

    test('filters logs by method, status group, and query', () {
      final store = AppTraceStore();
      store.add(
        NetworkLog(
          id: 'ok',
          method: 'GET',
          url: 'https://api.example.com/users',
          requestTime: DateTime(2026, 1, 1),
          statusCode: 200,
        ),
      );
      store.add(
        NetworkLog(
          id: 'fail',
          method: 'POST',
          url: 'https://api.example.com/login',
          requestTime: DateTime(2026, 1, 1),
          statusCode: 401,
        ),
      );

      expect(
        store
            .filtered(
              const NetworkLogFilter(
                methods: {'POST'},
                statusGroups: {NetworkStatusGroup.clientError4xx},
                query: 'login',
              ),
            )
            .map((e) => e.id)
            .toList(),
        ['fail'],
      );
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
  });

  group('AppTraceHttpClient', () {
    test(
      'captures request and response while preserving body stream',
      () async {
        final mockClient = MockClient((request) async {
          return http.Response(
            jsonEncode({'hello': 'world'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final client = AppTrace.wrapHttpClient(mockClient);
        final response = await client.post(
          Uri.parse('https://api.example.com/greet'),
          headers: {
            'Authorization': 'Bearer secret-token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'msg': 'hi'}),
        );

        expect(response.statusCode, 200);
        expect(jsonDecode(response.body), {'hello': 'world'});
        expect(AppTrace.logs.length, 1);

        final captured = AppTrace.logs.first;
        expect(captured.method, 'POST');
        expect(captured.statusCode, 200);
        expect(captured.requestHeaders['Authorization'], '••••••');
        expect(captured.formattedResponseBody, contains('"hello": "world"'));
      },
    );

    test(
      'serves active mock rule response without calling inner client',
      () async {
        var innerCalled = false;
        final mockClient = MockClient((request) async {
          innerCalled = true;
          return http.Response('real', 200);
        });

        AppTrace.addMockRule(
          const MockRule(
            id: 'm1',
            method: 'POST',
            pathPattern: '/v2/checkout/confirm',
            statusCode: 201,
            delayMs: 0,
            responseBody: '{"orderId":"ord_mock_991","mock":true}',
          ),
        );

        final client = AppTrace.wrapHttpClient(mockClient);
        final response = await client.post(
          Uri.parse('https://api.shopflow.io/v2/checkout/confirm'),
        );

        expect(innerCalled, isFalse);
        expect(response.statusCode, 201);
        expect(jsonDecode(response.body)['orderId'], 'ord_mock_991');
        expect(AppTrace.logs.first.isMocked, isTrue);
      },
    );

    test('skips capturing when paused', () async {
      AppTrace.pause();
      final mockClient = MockClient(
        (request) async => http.Response('ok', 200),
      );
      final client = AppTrace.wrapHttpClient(mockClient);
      await client.get(Uri.parse('https://api.example.com/ping'));
      expect(AppTrace.logs, isEmpty);
    });
  });

  group('TraceEvent & Inspector Hub UI', () {
    test('records events, crashes, and ANRs', () {
      var vibrations = 0;
      AppTrace.instance.onAlertVibrate = () => vibrations += 1;
      addTearDown(() => AppTrace.instance.onAlertVibrate = null);

      AppTrace.logEvent('checkout_submitted', subtitle: 'google_pay');
      expect(vibrations, 0);

      AppTrace.logCrash(StateError('boom'), StackTrace.current);
      expect(vibrations, 1);

      AppTrace.logAnr('Main Thread Blocked', blockedMs: 5420);
      expect(vibrations, 2);

      AppTrace.pause();
      AppTrace.logCrash(StateError('ignored while paused'), null);
      expect(vibrations, 2);
      AppTrace.resume();

      AppTrace.updateSettings((s) => s.copyWith(vibrateOnAlert: false));
      AppTrace.logCrash(StateError('muted by setting'), null);
      expect(vibrations, 2);
      AppTrace.updateSettings((s) => s.copyWith(vibrateOnAlert: true));

      expect(AppTrace.events.length, 4);
      expect(AppTrace.events.first.type, TraceEventType.crash);
    });

    test('pruneExpiredLogs removes entries older than retentionPeriod', () {
      AppTrace.updateSettings(
        (s) => s.copyWith(retentionPeriod: const Duration(hours: 1)),
      );
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'old',
          method: 'GET',
          url: 'https://example.com/old',
          requestTime: DateTime.now().subtract(const Duration(hours: 3)),
          statusCode: 200,
        ),
      );
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'new',
          method: 'GET',
          url: 'https://example.com/new',
          requestTime: DateTime.now(),
          statusCode: 200,
        ),
      );

      final removed = AppTrace.pruneExpiredLogs();
      expect(removed, 1);
      expect(AppTrace.logs.map((e) => e.id).toList(), ['new']);
    });

    testWidgets('renders all 3 tabs and switches between them', (tester) async {
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'tx-1',
          method: 'POST',
          url: 'https://api.example.com/v2/checkout/confirm',
          requestTime: DateTime(2026, 12, 21, 14, 22, 8),
          statusCode: 201,
        ),
      );
      AppTrace.logAnr(
        'Main Thread Blocked (5,420 ms)',
        blockedMs: 5420,
        subtitle: 'SharedPreferencesImpl.commitToDisk',
      );
      AppTrace.addMockRule(
        const MockRule(
          id: 'm-1',
          method: 'GET',
          pathPattern: '/v1/recommendations',
          statusCode: 503,
          delayMs: 0,
          responseBody: '{"error":"SERVICE_UNAVAILABLE"}',
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: AppTraceInspectorHub(
            title: 'AppTrace',
            subtitle: 'com.example.app · Debug',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Feed tab visible
      expect(find.text('AppTrace'), findsOneWidget);
      expect(find.text('/v2/checkout/confirm'), findsOneWidget);
      expect(find.text('Main Thread Blocked (5,420 ms)'), findsOneWidget);

      // Switch to Mocks tab
      await tester.tap(find.text('Mocks'));
      await tester.pumpAndSettle();
      expect(find.text('1 active • 1 rules'), findsOneWidget);
      expect(find.textContaining('/v1/recommendations'), findsOneWidget);

      // Switch to Settings tab
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('THEME & APPEARANCE'), findsOneWidget);
      expect(find.text('LAUNCHER & NOTIFICATION'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CAPTURE & PRIVACY'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('CAPTURE & PRIVACY'), findsOneWidget);
    });

    testWidgets(
      'Action Detail screen shows Overview, Request, Response, Timing',
      (tester) async {
        final log = NetworkLog(
          id: 'tr_99481',
          method: 'POST',
          url: 'https://api.example.com/v2/checkout/confirm',
          requestTime: DateTime(2026, 12, 21, 14, 22, 8),
          responseTime: DateTime(2026, 12, 21, 14, 22, 8, 142),
          statusCode: 201,
          statusMessage: 'Created',
          requestHeaders: const {
            'Authorization': '••••••',
            'content-type': 'application/json',
          },
          requestBody: '{"cartId":"crt_881"}',
          requestSize: 20,
          responseHeaders: const {'content-type': 'application/json'},
          responseBody: '{"orderId":"ord_554"}',
          responseSize: 21,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: AppTraceActionDetailScreen.network(
              log: log,
              palette: AppTracePalette.light,
              feedCount: 12,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Share'), findsOneWidget);
        expect(find.text('Latency Breakdown'), findsOneWidget);
        expect(find.text('Feed (12)'), findsNothing);

        await tester.tap(find.text('Request'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Request Body'), findsOneWidget);
        expect(find.textContaining('Request Headers'), findsOneWidget);
        expect(find.textContaining('crt_881'), findsOneWidget);

        await tester.tap(find.text('Response'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Response Body'), findsOneWidget);
        expect(find.textContaining('Response Headers'), findsOneWidget);
        expect(find.textContaining('ord_554'), findsOneWidget);

        await tester.tap(find.text('Timing'));
        await tester.pumpAndSettle();
        expect(find.text('Detailed Waterfall'), findsOneWidget);

        await tester.tap(find.text('Mock'));
        await tester.pumpAndSettle();
        expect(find.text('Mock This Endpoint'), findsOneWidget);
        expect(find.text('Matched Path'), findsNothing);
        await tester.tap(find.byType(AppTraceSwitch).first);
        await tester.pumpAndSettle();
        expect(find.text('Matched Path'), findsOneWidget);

        // Open search and verify live match counter
        await tester.tap(find.byTooltip('Search details'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byWidgetPredicate(
            (w) =>
                w is TextField &&
                (w.decoration?.hintText?.toLowerCase().contains('search') ??
                    false),
          ),
          'crt_881',
        );
        await tester.pumpAndSettle();
        expect(find.text('1 match'), findsOneWidget);
      },
    );
  });
}
