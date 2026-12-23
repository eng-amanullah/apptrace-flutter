import 'dart:convert';
import 'dart:typed_data';

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:dio/dio.dart';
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
        expect(AppTrace.logs.first.requestHeaders['Authorization'], '••••••');
        expect(
          AppTrace.logs.first.formattedResponseBody,
          contains('"hello": "world"'),
        );
      },
    );

    test('records binary response marker instead of decoding bytes', () async {
      final mockClient = MockClient((request) async {
        return http.Response.bytes(
          Uint8List.fromList([1, 2, 3, 4]),
          200,
          headers: {'content-type': 'image/png'},
        );
      });

      final client = AppTrace.wrapHttpClient(mockClient);
      await client.get(Uri.parse('https://cdn.example.com/logo.png'));

      expect(AppTrace.logs.first.responseBody, '[Binary data: 4 bytes]');
    });

    test('records error and rethrows when inner client throws', () async {
      final mockClient = MockClient((request) async {
        throw Exception('socket down');
      });

      final client = AppTrace.wrapHttpClient(mockClient);
      await expectLater(
        () => client.get(Uri.parse('https://api.example.com/fail')),
        throwsA(isA<Exception>()),
      );

      expect(AppTrace.logs.first.error, contains('socket down'));
      expect(AppTrace.logs.first.isError, isTrue);
    });

    test('serves active mock rule without calling inner client', () async {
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
          responseBody: '{"orderId":"ord_mock_991"}',
        ),
      );

      final client = AppTrace.wrapHttpClient(mockClient);
      final response = await client.post(
        Uri.parse('https://api.shopflow.io/v2/checkout/confirm'),
      );

      expect(innerCalled, isFalse);
      expect(response.statusCode, 201);
      expect(AppTrace.logs.first.isMocked, isTrue);
    });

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

  group('AppTraceDioInterceptor', () {
    test('captures successful Dio request and redacts headers', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeAdapter(
        (options) => ResponseBody.fromString(
          jsonEncode({'ok': true}),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        ),
      );
      dio.interceptors.add(AppTrace.dioInterceptor());

      final response = await dio.get<dynamic>(
        'https://api.example.com/status',
        options: Options(headers: {'Authorization': 'Bearer top-secret'}),
      );

      expect(response.statusCode, 200);
      expect(AppTrace.logs.first.requestHeaders['Authorization'], '••••••');
      expect(AppTrace.logs.first.statusCode, 200);
    });

    test('serves mock rule via Dio without calling adapter', () async {
      var adapterCalled = false;
      final dio = Dio();
      dio.httpClientAdapter = _FakeAdapter((options) {
        adapterCalled = true;
        return ResponseBody.fromString('real', 200);
      });
      dio.interceptors.add(AppTrace.dioInterceptor());

      AppTrace.addMockRule(
        const MockRule(
          id: 'dm1',
          method: 'GET',
          pathPattern: '/v1/profile',
          statusCode: 202,
          delayMs: 0,
          responseBody: '{"mocked":true}',
        ),
      );

      final response = await dio.get<dynamic>(
        'https://api.example.com/v1/profile',
      );
      expect(adapterCalled, isFalse);
      expect(response.statusCode, 202);
      expect(response.data, {'mocked': true});
      expect(AppTrace.logs.first.isMocked, isTrue);
    });

    test('captures Dio errors', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeAdapter(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
          message: 'timeout',
        ),
      );
      dio.interceptors.add(AppTrace.dioInterceptor());

      await expectLater(
        () => dio.get<dynamic>('https://api.example.com/slow'),
        throwsA(isA<DioException>()),
      );

      expect(AppTrace.logs.first.error, 'timeout');
      expect(AppTrace.logs.first.isError, isTrue);
    });
  });

  group('Global HttpOverrides', () {
    test('intercepts and mocks unwrapped package:http calls', () async {
      AppTrace.enableGlobalHttpOverrides();
      AppTrace.addMockRule(
        const MockRule(
          id: 'io-m1',
          method: 'GET',
          pathPattern: '/v2/global-mock-test',
          statusCode: 200,
          delayMs: 0,
          responseBody: '{"globalMock":true}',
        ),
      );

      final client = http.Client();
      addTearDown(client.close);
      final response = await client.get(
        Uri.parse('https://example.invalid/v2/global-mock-test'),
      );

      expect(response.statusCode, 200);
      expect(jsonDecode(response.body), {'globalMock': true});
      expect(AppTrace.logs.first.isMocked, isTrue);
    });
  });
}

class _FakeAdapter implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) _handler;

  _FakeAdapter(this._handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}
