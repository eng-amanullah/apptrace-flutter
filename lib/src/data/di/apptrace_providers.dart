import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apptrace_core.dart';

/// Dependency-injection root for [AppTraceCore].
///
/// Override any repository or use-case provider in a [ProviderScope] to swap
/// in a custom implementation (for example SQLite/Drift persistence or fakes
/// in tests).
final appTraceProvider = Provider<AppTraceCore>((ref) => AppTraceCore.instance);

final networkLogRepositoryProvider = Provider<NetworkLogRepository>(
  (ref) => ref.watch(appTraceProvider).store,
);

final traceEventRepositoryProvider = Provider<TraceEventRepository>(
  (ref) => ref.watch(appTraceProvider).eventStore,
);

final mockRuleRepositoryProvider = Provider<MockRuleRepository>(
  (ref) => ref.watch(appTraceProvider).mockStore,
);

final localDbRepositoryProvider = Provider<LocalDbRepository>(
  (ref) => ref.watch(appTraceProvider).dbStore,
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => ref.watch(appTraceProvider).settingsRepository,
);

// ---------------------------------------------------------------------------
// Domain Use Cases (SOLID DIP / SRP)
// ---------------------------------------------------------------------------

final pruneExpiredLogsUseCaseProvider = Provider<PruneExpiredLogsUseCase>(
  (ref) => PruneExpiredLogsUseCase(
    networkLogRepository: ref.watch(networkLogRepositoryProvider),
    traceEventRepository: ref.watch(traceEventRepositoryProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
  ),
);

final clearInspectorDataUseCaseProvider = Provider<ClearInspectorDataUseCase>(
  (ref) => ClearInspectorDataUseCase(
    networkLogRepository: ref.watch(networkLogRepositoryProvider),
    traceEventRepository: ref.watch(traceEventRepositoryProvider),
  ),
);

final manageMockRulesUseCaseProvider = Provider<ManageMockRulesUseCase>(
  (ref) =>
      ManageMockRulesUseCase(repository: ref.watch(mockRuleRepositoryProvider)),
);

final manageLocalDbUseCaseProvider = Provider<ManageLocalDbUseCase>(
  (ref) =>
      ManageLocalDbUseCase(repository: ref.watch(localDbRepositoryProvider)),
);

final updateSettingsUseCaseProvider = Provider<UpdateSettingsUseCase>(
  (ref) =>
      UpdateSettingsUseCase(repository: ref.watch(settingsRepositoryProvider)),
);

/// Aggregated domain use cases bundle matching `apptrace-android`.
final inspectorUseCasesProvider = Provider<InspectorUseCases>(
  (ref) => InspectorUseCases(
    pruneExpiredLogs: ref.watch(pruneExpiredLogsUseCaseProvider),
    clearFeed: ref.watch(clearInspectorDataUseCaseProvider),
    mockRules: ref.watch(manageMockRulesUseCaseProvider),
    localDb: ref.watch(manageLocalDbUseCaseProvider),
    updateSettings: ref.watch(updateSettingsUseCaseProvider),
  ),
);

// ---------------------------------------------------------------------------
// Reactive Streams & Controllers (Android ViewModel / StateFlow style)
// ---------------------------------------------------------------------------

/// Reactive stream of captured HTTP transactions (newest-first).
final networkLogsProvider = StreamProvider<List<NetworkLog>>((ref) async* {
  final repo = ref.watch(networkLogRepositoryProvider);
  yield repo.logs;
  yield* repo.stream;
});

/// Reactive stream of captured crashes, ANRs, and events (newest-first).
final traceEventsProvider = StreamProvider<List<TraceEvent>>((ref) async* {
  final repo = ref.watch(traceEventRepositoryProvider);
  yield repo.events;
  yield* repo.stream;
});

/// Reactive stream of API mock rules.
final mockRulesProvider = StreamProvider<List<MockRule>>((ref) async* {
  final repo = ref.watch(mockRuleRepositoryProvider);
  yield repo.rules;
  yield* repo.stream;
});

/// Reactive stream of registered local DB tables / key-value stores.
final localDbTablesProvider = StreamProvider<List<DbTable>>((ref) async* {
  final repo = ref.watch(localDbRepositoryProvider);
  yield repo.tables;
  yield* repo.stream;
});

/// Reactive runtime configuration controller.
final appTraceConfigProvider =
    NotifierProvider<AppTraceConfigController, AppTraceConfig>(
      AppTraceConfigController.new,
    );

class AppTraceConfigController extends Notifier<AppTraceConfig> {
  @override
  AppTraceConfig build() {
    final trace = ref.watch(appTraceProvider);
    void listener() => state = trace.configListenable.value;
    trace.configListenable.addListener(listener);
    ref.onDispose(() => trace.configListenable.removeListener(listener));
    return trace.config;
  }

  void update(AppTraceConfig Function(AppTraceConfig current) transform) {
    final trace = ref.read(appTraceProvider);
    final next = transform(trace.config);
    AppTraceCore.init(config: next);
  }
}

/// Reactive UI & capture preferences controller.
final appTraceSettingsProvider =
    NotifierProvider<AppTraceSettingsController, AppTraceSettings>(
      AppTraceSettingsController.new,
    );

class AppTraceSettingsController extends Notifier<AppTraceSettings> {
  @override
  AppTraceSettings build() {
    final repo = ref.watch(settingsRepositoryProvider);
    void listener() => state = repo.current;
    repo.listenable.addListener(listener);
    ref.onDispose(() => repo.listenable.removeListener(listener));
    return repo.current;
  }

  void update(AppTraceSettings Function(AppTraceSettings current) transform) {
    ref.read(settingsRepositoryProvider).update(transform);
  }

  int pruneExpiredLogs() => ref.read(pruneExpiredLogsUseCaseProvider)();
}

/// Mock rule mutations controller (delegates to [ManageMockRulesUseCase]).
final mockRulesControllerProvider = Provider<MockRulesController>(
  (ref) => MockRulesController(ref.watch(manageMockRulesUseCaseProvider)),
);

class MockRulesController {
  final ManageMockRulesUseCase _useCase;

  const MockRulesController(this._useCase);

  void add(MockRule rule) => _useCase.add(rule);

  void upsert(MockRule rule) => _useCase.upsert(rule);

  void toggle(String id) => _useCase.toggle(id);

  void remove(String id) => _useCase.remove(id);

  void clear() => _useCase.clear();
}

/// Local DB snapshot mutations controller (delegates to [ManageLocalDbUseCase]).
final localDbControllerProvider = Provider<LocalDbController>(
  (ref) => LocalDbController(ref.watch(manageLocalDbUseCaseProvider)),
);

class LocalDbController {
  final ManageLocalDbUseCase _useCase;

  const LocalDbController(this._useCase);

  void registerTable(DbTable table) => _useCase.registerTable(table);

  void clearTableRows(String name) => _useCase.clearTableRows(name);

  void clearAll() => _useCase.clearAll();
}

/// Reactive pause/resume capturing state.
final appTracePausedProvider = NotifierProvider<AppTracePausedController, bool>(
  AppTracePausedController.new,
);

class AppTracePausedController extends Notifier<bool> {
  @override
  bool build() {
    final trace = ref.watch(appTraceProvider);
    void listener() => state = trace.paused.value;
    trace.paused.addListener(listener);
    ref.onDispose(() => trace.paused.removeListener(listener));
    return trace.paused.value;
  }

  void toggle() => AppTraceCore.togglePause();
  void pause() => AppTraceCore.pause();
  void resume() => AppTraceCore.resume();
}

/// Derived alert count (failed HTTP requests + crashes + ANRs).
final appTraceAlertCountProvider = Provider<int>((ref) {
  final logs =
      ref.watch(networkLogsProvider).valueOrNull ??
      ref.watch(networkLogRepositoryProvider).logs;
  final events =
      ref.watch(traceEventsProvider).valueOrNull ??
      ref.watch(traceEventRepositoryProvider).events;
  final failedHttp = logs.where((l) => l.isError).length;
  final crashOrAnr = events
      .where(
        (e) => e.type == TraceEventType.crash || e.type == TraceEventType.anr,
      )
      .length;
  return failedHttp + crashOrAnr;
});
