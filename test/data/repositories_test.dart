import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryNetworkLogRepository', () {
    late InMemoryNetworkLogRepository repo;

    setUp(() => repo = InMemoryNetworkLogRepository(maxLogs: 2));
    tearDown(() => repo.dispose());

    test('add stores newest-first and evicts oldest past maxLogs', () {
      repo.add(_log('1'));
      repo.add(_log('2'));
      repo.add(_log('3'));
      expect(repo.logs.map((e) => e.id).toList(), ['3', '2']);
    });

    test('maxLogs setter clamps to 1 and trims existing items', () {
      repo.add(_log('1'));
      repo.add(_log('2'));
      repo.maxLogs = 0;
      expect(repo.maxLogs, 1);
      expect(repo.logs.map((e) => e.id).toList(), ['2']);
    });

    test('upsert inserts new log and updates existing log by id', () {
      repo.upsert(_log('1', statusCode: 200));
      repo.upsert(_log('1', statusCode: 201));
      expect(repo.logs.length, 1);
      expect(repo.findById('1')?.statusCode, 201);
      expect(repo.findById('missing'), isNull);
    });

    test('updateById transforms existing log and ignores unknown id', () {
      repo.add(_log('1', statusCode: 200));
      repo.updateById('1', (c) => c.copyWith(statusCode: 404));
      repo.updateById('unknown', (c) => c.copyWith(statusCode: 500));
      expect(repo.findById('1')?.statusCode, 404);
    });

    test('filtered matches method, status group, and query', () {
      repo.maxLogs = 10;
      repo.add(
        _log('ok', method: 'GET', url: 'https://a.io/users', statusCode: 200),
      );
      repo.add(
        _log(
          'fail',
          method: 'POST',
          url: 'https://a.io/login',
          statusCode: 401,
        ),
      );

      final result = repo.filtered(
        const NetworkLogFilter(
          methods: {'POST'},
          statusGroups: {NetworkStatusGroup.clientError4xx},
          query: 'login',
        ),
      );
      expect(result.map((e) => e.id).toList(), ['fail']);
    });

    test('clear empties logs and notifies stream', () async {
      final emitted = <int>[];
      final sub = repo.stream.listen((list) => emitted.add(list.length));
      addTearDown(sub.cancel);

      repo.add(_log('1'));
      repo.clear();
      await Future<void>.delayed(Duration.zero);

      expect(repo.logs, isEmpty);
      expect(emitted, [1, 0]);
    });
  });

  group('InMemoryTraceEventRepository', () {
    late InMemoryTraceEventRepository repo;

    setUp(() => repo = InMemoryTraceEventRepository(maxEvents: 2));
    tearDown(() => repo.dispose());

    test(
      'add evicts oldest, clear empties, and stream emits updates',
      () async {
        final counts = <int>[];
        final sub = repo.stream.listen((list) => counts.add(list.length));
        addTearDown(sub.cancel);

        repo.add(_event('1', TraceEventType.event));
        repo.add(_event('2', TraceEventType.crash));
        repo.add(_event('3', TraceEventType.anr));
        expect(repo.events.map((e) => e.id).toList(), ['3', '2']);

        repo.clear();
        await Future<void>.delayed(Duration.zero);
        expect(repo.events, isEmpty);
        expect(counts, [1, 2, 2, 0]);
      },
    );
  });

  group('InMemoryMockRuleRepository', () {
    late InMemoryMockRuleRepository repo;

    setUp(() => repo = InMemoryMockRuleRepository());
    tearDown(() => repo.dispose());

    test('add, upsert, toggle, remove, and activeCount work', () {
      const r1 = MockRule(id: 'r1', method: 'GET', pathPattern: '/users');
      repo.add(r1);
      expect(repo.activeCount, 1);

      repo.upsert(r1.copyWith(statusCode: 503));
      expect(repo.rules.length, 1);
      expect(repo.rules.first.statusCode, 503);

      repo.toggle('r1');
      expect(repo.activeCount, 0);
      expect(repo.findMatch('GET', 'https://api.io/users'), isNull);

      repo.remove('r1');
      expect(repo.rules, isEmpty);
    });

    test('findMatch supports exact, prefix, wildcard, and ANY method', () {
      repo.add(
        const MockRule(id: 'm1', method: 'ANY', pathPattern: '*checkout*'),
      );
      expect(
        repo.findMatch('DELETE', 'https://api.io/v2/checkout/cancel')?.id,
        'm1',
      );
      expect(repo.findMatch('GET', 'https://api.io/profile'), isNull);
    });
  });

  group('InMemorySettingsRepository', () {
    test('update mutates settings and notifies listenable', () {
      final repo = InMemorySettingsRepository();
      var notifications = 0;
      repo.listenable.addListener(() => notifications++);

      repo.update(
        (s) => s.copyWith(themeMode: ThemeMode.dark, compactDensity: true),
      );

      expect(repo.current.themeMode, ThemeMode.dark);
      expect(repo.current.compactDensity, isTrue);
      expect(notifications, 1);
    });
  });
}

NetworkLog _log(
  String id, {
  String method = 'GET',
  String url = 'https://example.com',
  int? statusCode,
}) {
  return NetworkLog(
    id: id,
    method: method,
    url: url,
    requestTime: DateTime(2026, 1, 1),
    statusCode: statusCode,
  );
}

TraceEvent _event(String id, TraceEventType type) {
  return TraceEvent(
    id: id,
    type: type,
    title: 'Event $id',
    timestamp: DateTime(2026, 1, 1),
  );
}
