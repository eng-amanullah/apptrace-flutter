import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    AppTrace.init(config: const AppTraceConfig(enabled: true, maxLogs: 50));
    AppTrace.resume();
    AppTrace.clearAll();
    AppTrace.instance.mockStore.clear();
    AppTrace.clearDb();
    AppTrace.updateSettings((_) => const AppTraceSettings());
  });

  group('Clean Architecture use cases', () {
    test('PruneExpiredLogsUseCase removes logs and events past retention', () {
      final logsRepo = InMemoryNetworkLogRepository();
      final eventsRepo = InMemoryTraceEventRepository();
      final settingsRepo = InMemorySettingsRepository();
      settingsRepo.update(
        (s) => s.copyWith(retentionPeriod: const Duration(minutes: 10)),
      );

      final now = DateTime(2026, 12, 23, 12, 0);
      logsRepo.add(
        NetworkLog(
          id: 'old-log',
          method: 'GET',
          url: 'https://example.com/old',
          requestTime: now.subtract(const Duration(minutes: 20)),
        ),
      );
      logsRepo.add(
        NetworkLog(
          id: 'fresh-log',
          method: 'GET',
          url: 'https://example.com/fresh',
          requestTime: now.subtract(const Duration(minutes: 2)),
        ),
      );
      eventsRepo.add(
        TraceEvent(
          id: 'old-ev',
          type: TraceEventType.event,
          title: 'old',
          timestamp: now.subtract(const Duration(minutes: 30)),
        ),
      );

      final useCase = PruneExpiredLogsUseCase(
        networkLogRepository: logsRepo,
        traceEventRepository: eventsRepo,
        settingsRepository: settingsRepo,
      );

      final removed = useCase(now: now);
      expect(removed, 2);
      expect(logsRepo.logs.map((l) => l.id).toList(), ['fresh-log']);
      expect(eventsRepo.events, isEmpty);
    });

    test('ClearInspectorDataUseCase clears logs and events', () {
      final logsRepo = InMemoryNetworkLogRepository();
      final eventsRepo = InMemoryTraceEventRepository();
      logsRepo.add(
        NetworkLog(
          id: '1',
          method: 'GET',
          url: 'https://example.com',
          requestTime: DateTime.now(),
        ),
      );
      eventsRepo.add(
        TraceEvent(
          id: '2',
          type: TraceEventType.event,
          title: 'tap',
          timestamp: DateTime.now(),
        ),
      );

      final useCase = ClearInspectorDataUseCase(
        networkLogRepository: logsRepo,
        traceEventRepository: eventsRepo,
      );

      useCase.clearLogs();
      expect(logsRepo.logs, isEmpty);
      expect(eventsRepo.events.length, 1);

      useCase();
      expect(eventsRepo.events, isEmpty);
    });
  });

  group('Riverpod feature controllers', () {
    test('appTraceConfigProvider updates reactively', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(appTraceConfigProvider).maxBodyLength, 100 * 1024);

      container
          .read(appTraceConfigProvider.notifier)
          .update((c) => c.copyWith(maxBodyLength: 250 * 1024));

      expect(container.read(appTraceConfigProvider).maxBodyLength, 250 * 1024);
    });

    test('mockRulesControllerProvider supports upsert, toggle, remove', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(mockRulesControllerProvider);
      const rule = MockRule(
        id: 'm1',
        method: 'GET',
        pathPattern: '/v1/users',
        statusCode: 200,
        delayMs: 0,
        responseBody: '[]',
      );

      controller.upsert(rule);
      expect(AppTrace.mockRules.length, 1);
      expect(AppTrace.mockRules.first.enabled, isTrue);

      controller.toggle('m1');
      expect(AppTrace.mockRules.first.enabled, isFalse);

      controller.remove('m1');
      expect(AppTrace.mockRules, isEmpty);
    });

    test('localDbControllerProvider registers and clears tables', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(localDbControllerProvider);
      controller.registerTable(
        DbTable(
          name: 'users',
          type: DbStoreType.sqlite,
          updatedAt: DateTime(2026, 12, 23, 12, 0),
          rows: const [
            {'id': '1', 'name': 'Alice'},
          ],
        ),
      );
      expect(AppTrace.dbTables.first.rows.length, 1);

      controller.clearTableRows('users');
      expect(AppTrace.dbTables.first.rows, isEmpty);
    });
  });
}
