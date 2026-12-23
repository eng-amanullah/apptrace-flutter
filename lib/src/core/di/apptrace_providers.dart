import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../apptrace.dart';
import '../../domain/entities/db_entry.dart';
import '../../domain/entities/inspector_settings.dart';
import '../../domain/entities/mock_rule.dart';
import '../../domain/entities/network_log.dart';
import '../../domain/entities/trace_event.dart';
import '../../domain/repositories/local_db_repository.dart';
import '../../domain/repositories/mock_rule_repository.dart';
import '../../domain/repositories/network_log_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/trace_event_repository.dart';

/// Dependency-injection root for [AppTrace].
///
/// Override any repository provider in a [ProviderScope] to swap in a custom
/// implementation (for example SQLite/Drift persistence or fakes in tests).
final appTraceProvider = Provider<AppTrace>((ref) => AppTrace.instance);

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

  void toggle() => AppTrace.togglePause();
  void pause() => AppTrace.pause();
  void resume() => AppTrace.resume();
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
