import 'dart:convert';

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  AppTrace.init(config: const AppTraceConfig(enabled: true, maxLogs: 300));
  // Intercepts & mocks even unwrapped http / Dio calls on Android, iOS & desktop.
  AppTrace.enableGlobalHttpOverrides();

  _seedSampleData();
  runApp(const AppTraceExampleApp());
  AppTrace.enableNotifications(
    onOpenInspector: () {
      final navigator = _navigatorKey.currentState;
      if (navigator != null) {
        navigator.push<void>(
          MaterialPageRoute<void>(builder: (_) => const AppTraceInspectorHub()),
        );
      }
    },
  );
}

void _seedSampleData() {
  final now = DateTime.now();

  AppTrace.addMockRule(
    const MockRule(
      id: 'dummyjson-product-1',
      enabled: false,
      method: 'GET',
      pathPattern: '/products/1',
      statusCode: 200,
      delayMs: 120,
      responseBody: '{"id":1,"title":"Mocked iPhone 99 Pro","price":0,"mocked":true,"note":"Served by AppTrace Mock Engine"}',
    ),
  );
  AppTrace.addMockRule(
    const MockRule(
      id: 'm-3',
      enabled: false,
      method: 'GET',
      pathPattern: '/v2/user/feature-flags',
      statusCode: 200,
      delayMs: 0,
      responseBody: '{"newCheckout":true,"promoBanner":false}',
    ),
  );
  AppTrace.addMockRule(
    const MockRule(
      id: 'm-2',
      enabled: true,
      method: 'GET',
      pathPattern: '/v1/recommendations',
      statusCode: 503,
      delayMs: 250,
      responseBody: '{"error":"SERVICE_UNAVAILABLE","retryAfter":30}',
    ),
  );
  AppTrace.addMockRule(
    const MockRule(
      id: 'm-1',
      enabled: true,
      method: 'POST',
      pathPattern: '/v2/checkout/confirm',
      statusCode: 201,
      delayMs: 120,
      responseBody:
          '{"orderId":"ord_mock_991","status":"CONFIRMED","mock":true}',
    ),
  );

  AppTrace.instance.store.add(
    NetworkLog(
      id: 'seed-3',
      method: 'GET',
      url: 'https://cdn.example.com/v2/catalog/featured',
      requestTime: now.subtract(const Duration(seconds: 90)),
      responseTime: now.subtract(
        const Duration(seconds: 90) - const Duration(milliseconds: 28),
      ),
      statusCode: 304,
      statusMessage: 'Not Modified',
      responseSize: 410,
      responseHeaders: const {'cache-control': 'max-age=300'},
    ),
  );
  AppTrace.logCrash(
    'NullPointerException: Attempt to invoke virtual method on a null object reference',
    StackTrace.current,
    subtitle: 'PaymentSheetActivity.kt:184 · main',
    meta: 'Uncaught Exception',
  );
  AppTrace.logEvent(
    'checkout_payment_submitted',
    subtitle: 'method: google_pay · amount: 129.00 USD',
    meta: 'Analytics SDK',
    details: {'method': 'google_pay', 'amount': 129.0, 'currency': 'USD'},
  );
  AppTrace.instance.store.add(
    NetworkLog(
      id: 'seed-2',
      method: 'GET',
      url: 'https://ml.example.com/v1/recommendations?limit=20',
      requestTime: now.subtract(const Duration(seconds: 24)),
      responseTime: now.subtract(
        const Duration(seconds: 24) - const Duration(milliseconds: 890),
      ),
      statusCode: 502,
      statusMessage: 'Bad Gateway',
      responseSize: 1126,
      responseBody: '{"error":"bad_gateway","upstream":"ml-ranker-02"}',
    ),
  );
  AppTrace.logAnr(
    'Main Thread Blocked (5,420 ms)',
    blockedMs: 5420,
    subtitle: 'SharedPreferencesImpl.commitToDisk · main',
    meta: 'Thread #1 · StrictMode',
    stackTrace:
        '#0 SharedPreferencesImpl.commitToDisk\n#1 MainActivity.onPause',
  );
  AppTrace.instance.store.add(
    NetworkLog(
      id: 'seed-1',
      method: 'POST',
      url: 'https://api.example.com/v2/checkout/confirm',
      requestTime: now.subtract(const Duration(seconds: 4)),
      responseTime: now.subtract(
        const Duration(seconds: 4) - const Duration(milliseconds: 142),
      ),
      statusCode: 201,
      statusMessage: 'Created',
      requestHeaders: const {
        'Content-Type': 'application/json',
        'Authorization': '••••••',
      },
      requestBody: '{"cartId":"cart_442","total":129.00}',
      requestSize: 38,
      responseHeaders: const {'content-type': 'application/json'},
      responseBody: '{"orderId":"ord_8812","status":"CONFIRMED"}',
      responseSize: 42,
    ),
  );

  // Sample local DB snapshots (SQLite, SharedPreferences, Hive, SecureStorage)
  AppTrace.registerDbTable(
    DbTable(
      name: 'users',
      type: DbStoreType.sqlite,
      columns: const ['id', 'name', 'email', 'role'],
      updatedAt: now,
      rows: const [
        {
          'id': 1,
          'name': 'Amina Rahman',
          'email': 'amina@example.com',
          'role': 'admin',
        },
        {
          'id': 2,
          'name': 'Rahim Khan',
          'email': 'rahim@example.com',
          'role': 'qa',
        },
      ],
    ),
  );
  AppTrace.registerDbTable(
    DbTable(
      name: 'app_prefs',
      type: DbStoreType.sharedPrefs,
      columns: const ['key', 'value'],
      updatedAt: now,
      rows: const [
        {'key': 'onboarding_done', 'value': true},
        {'key': 'last_sync', 'value': '2026-12-21T22:50:00Z'},
        {'key': 'selected_locale', 'value': 'en'},
      ],
    ),
  );
  AppTrace.registerDbTable(
    DbTable(
      name: 'cart_box',
      type: DbStoreType.hive,
      columns: const ['sku', 'qty', 'price'],
      updatedAt: now,
      rows: const [
        {'sku': 'SHOE-992', 'qty': 1, 'price': 89.50},
        {'sku': 'SOCK-104', 'qty': 2, 'price': 9.99},
      ],
    ),
  );
  AppTrace.registerDbTable(
    DbTable(
      name: 'auth_tokens',
      type: DbStoreType.secureStorage,
      sensitive: true,
      columns: const ['key', 'value'],
      updatedAt: now,
      rows: const [
        {'key': 'access_token', 'value': 'eyJhbGciOiJIUzI1NiIs...'},
        {'key': 'refresh_token', 'value': 'rft_9928172abce...'},
      ],
    ),
  );
}

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

class AppTraceExampleApp extends StatelessWidget {
  const AppTraceExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'AppTrace Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF004CCD),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return AppTraceOverlay(
          navigatorKey: _navigatorKey,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const DemoHomeScreen(),
    );
  }
}

class DemoHomeScreen extends StatefulWidget {
  const DemoHomeScreen({super.key});

  @override
  State<DemoHomeScreen> createState() => _DemoHomeScreenState();
}

class _DemoHomeScreenState extends State<DemoHomeScreen> {
  final http.Client _httpClient = http.Client();
  final Dio _dio = Dio();
  String _lastResult =
      'Tap any button below to generate logs, or drag/tap the floating bubble.';

  @override
  void dispose() {
    _httpClient.close();
    super.dispose();
  }

  Future<void> _fetchDummyJsonProduct() async {
    setState(
      () => _lastResult = 'Fetching https://dummyjson.com/products/1 ...',
    );
    try {
      final res = await _httpClient.get(
        Uri.parse('https://dummyjson.com/products/1'),
      );
      setState(() {
        final isMock = res.headers['x-apptrace-mock'] == 'true';
        _lastResult =
            '${isMock ? '[MOCKED] ' : '[LIVE] '}HTTP ${res.statusCode}:\n${res.body}';
      });
    } catch (e) {
      setState(() => _lastResult = 'Request error: $e');
    }
  }

  void _toggleDummyJsonMock(bool enabled) {
    final existing = AppTrace.mockRules.where(
      (r) => r.id == 'dummyjson-product-1',
    );
    if (existing.isEmpty) {
      AppTrace.addMockRule(
        MockRule(
          id: 'dummyjson-product-1',
          enabled: enabled,
          method: 'GET',
          pathPattern: '/products/1',
          statusCode: 200,
          delayMs: 120,
          responseBody: '{"id":1,"title":"Mocked iPhone 99 Pro","price":0,"mocked":true,"note":"Served by AppTrace Mock Engine"}',
        ),
      );
    } else {
      AppTrace.instance.mockStore.upsert(
        existing.first.copyWith(enabled: enabled),
      );
    }
    setState(() {});
  }

  Future<void> _sendCheckoutHttp() async {
    final res = await _httpClient.post(
      Uri.parse('https://api.example.com/v2/checkout/confirm'),
      headers: {
        'Authorization': 'Bearer demo-secret-token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'cartId': 'cart_demo', 'amount': 49.99}),
    );
    setState(() {
      _lastResult = 'HTTP ${res.statusCode}: ${res.body}';
    });
  }

  Future<void> _sendRecommendationsDio() async {
    try {
      final res = await _dio.get<dynamic>(
        'https://ml.example.com/v1/recommendations?limit=10',
      );
      setState(() {
        _lastResult = 'Dio ${res.statusCode}: ${res.data}';
      });
    } on DioException catch (e) {
      setState(() {
        _lastResult = 'Dio error ${e.response?.statusCode}: ${e.message}';
      });
    }
  }

  void _logEvent() {
    AppTrace.logEvent(
      'add_to_cart_clicked',
      subtitle: 'sku: SHOE-992 · qty: 1',
      meta: 'Analytics SDK',
      details: {'sku': 'SHOE-992', 'price': 89.50},
    );
    setState(() => _lastResult = 'Logged custom event: add_to_cart_clicked');
  }

  void _logCrash() {
    AppTrace.logCrash(
      StateError('Demo crash: checkout session expired'),
      StackTrace.current,
      subtitle: 'CheckoutScreen.dart:92 · main',
    );
    setState(() => _lastResult = 'Logged simulated crash.');
  }

  void _logAnr() {
    AppTrace.logAnr(
      'UI Frame Drop (3,850 ms)',
      blockedMs: 3850,
      subtitle: 'jsonDecode on main isolate',
    );
    setState(() => _lastResult = 'Logged simulated ANR.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AppTrace Example Host App'),
        actions: [
          IconButton(
            tooltip: 'Open Inspector Hub',
            icon: const Icon(Icons.troubleshoot),
            onPressed: () => AppTraceInspectorHub.open(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Last Action',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(_lastResult),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => AppTraceInspectorHub.open(context),
            icon: const Icon(Icons.bug_report),
            label: const Text('Open Inspector Hub'),
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<MockRule>>(
            stream: AppTrace.instance.mockStore.stream,
            initialData: AppTrace.mockRules,
            builder: (context, snapshot) {
              final rules = snapshot.data ?? const [];
              final mockOn = rules.any(
                (r) => r.id == 'dummyjson-product-1' && r.enabled,
              );
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DummyJSON Live vs Mock Test',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  mockOn
                                      ? 'Mock ON — returns fake JSON instantly'
                                      : 'Mock OFF — hits real dummyjson.com',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: mockOn,
                            onChanged: _toggleDummyJsonMock,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: _fetchDummyJsonProduct,
                        icon: Icon(
                          mockOn ? Icons.data_object : Icons.cloud_download,
                        ),
                        label: Text(
                          mockOn
                              ? 'GET /products/1 (Mocked)'
                              : 'GET dummyjson.com/products/1 (Live)',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _sendCheckoutHttp,
            icon: const Icon(Icons.http),
            label: const Text('Send Mocked POST /v2/checkout/confirm (http)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _sendRecommendationsDio,
            icon: const Icon(Icons.cloud_off),
            label: const Text('Send Mocked GET /v1/recommendations (Dio 503)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _logEvent,
            icon: const Icon(Icons.track_changes),
            label: const Text('Log Custom Event'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _logCrash,
            icon: const Icon(Icons.error_outline),
            label: const Text('Log Simulated Crash'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _logAnr,
            icon: const Icon(Icons.timer_off_outlined),
            label: const Text('Log Simulated ANR'),
          ),
        ],
      ),
    );
  }
}
