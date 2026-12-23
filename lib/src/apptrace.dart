import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'core/config/apptrace_config.dart';
import 'data/adapters/apptrace_dio_interceptor.dart';
import 'data/adapters/apptrace_http_client.dart';
import 'data/adapters/apptrace_http_overrides.dart';
import 'data/notifications/apptrace_notification_service.dart';
import 'data/repositories/in_memory_local_db_repository.dart';
import 'data/repositories/in_memory_mock_rule_repository.dart';
import 'data/repositories/in_memory_network_log_repository.dart';
import 'data/repositories/in_memory_settings_repository.dart';
import 'data/repositories/in_memory_trace_event_repository.dart';
import 'domain/entities/db_entry.dart';
import 'domain/entities/inspector_settings.dart';
import 'domain/entities/mock_rule.dart';
import 'domain/entities/network_log.dart';
import 'domain/entities/trace_event.dart';
import 'domain/repositories/local_db_repository.dart';
import 'domain/repositories/mock_rule_repository.dart';
import 'domain/repositories/network_log_repository.dart';
import 'domain/repositories/settings_repository.dart';
import 'domain/repositories/trace_event_repository.dart';

/// Main facade for AppTrace inspection, mocking, and telemetry.
///
/// Depends on abstract repository interfaces so storage backends can be swapped
/// cleanly via Riverpod overrides or constructor injection.
class AppTrace {
  static final AppTrace instance = AppTrace._();

  AppTrace._();

  AppTraceConfig _config = const AppTraceConfig();
  late final NetworkLogRepository store = InMemoryNetworkLogRepository(
    maxLogs: _config.maxLogs,
  );
  late final TraceEventRepository eventStore = InMemoryTraceEventRepository(
    maxEvents: _config.maxLogs,
  );
  final MockRuleRepository mockStore = InMemoryMockRuleRepository();
  final LocalDbRepository dbStore = InMemoryLocalDbRepository();
  final SettingsRepository settingsRepository = InMemorySettingsRepository();
  final AppTraceNotificationService notifications =
      AppTraceNotificationService();

  /// Reactive Inspector Hub UI settings.
  ValueListenable<AppTraceSettings> get settings =>
      settingsRepository.listenable;

  /// Reactive pause state for live capturing.
  final ValueNotifier<bool> paused = ValueNotifier<bool>(false);

  int _counter = 0;

  /// Optional test hook overriding native vibration for crash/ANR alerts.
  @visibleForTesting
  VoidCallback? onAlertVibrate;

  void _triggerAlertVibration() {
    if (!settingsRepository.current.vibrateOnAlert) return;
    final override = onAlertVibrate;
    if (override != null) {
      override();
      return;
    }
    if (kIsWeb) return;
    try {
      unawaited(HapticFeedback.vibrate().catchError((_) {}));
      unawaited(HapticFeedback.heavyImpact().catchError((_) {}));
    } catch (_) {
      // Ignore when platform services binding is unavailable (e.g. unit tests).
    }
  }

  /// Current configuration.
  AppTraceConfig get config => _config;

  /// Whether capturing is currently enabled and not paused.
  bool get isCapturing => _config.enabled && !paused.value;

  /// Initializes or updates [AppTrace] configuration.
  static void init({AppTraceConfig config = const AppTraceConfig()}) {
    instance._config = config;
    instance.store.maxLogs = config.maxLogs;
    instance.eventStore.maxEvents = config.maxLogs;
  }

  /// Updates the live configuration using [transform].
  static void updateConfig(
    AppTraceConfig Function(AppTraceConfig current) transform,
  ) {
    final next = transform(instance._config);
    init(config: next);
  }

  /// Updates Inspector Hub UI settings using [transform].
  static void updateSettings(
    AppTraceSettings Function(AppTraceSettings current) transform,
  ) {
    instance.settingsRepository.update(transform);
  }

  /// Pauses capturing new network logs and events.
  static void pause() => instance.paused.value = true;

  /// Resumes capturing new network logs and events.
  static void resume() => instance.paused.value = false;

  /// Toggles the pause state.
  static void togglePause() => instance.paused.value = !instance.paused.value;

  /// Creates an [AppTraceDioInterceptor] attached to [instance].
  static AppTraceDioInterceptor dioInterceptor() =>
      AppTraceDioInterceptor(instance);

  /// Wraps an [http.Client] so all requests are captured (and mockable) by [instance].
  static http.Client wrapHttpClient([http.Client? client]) =>
      AppTraceHttpClient(client, instance);

  /// Installs a global `dart:io` `HttpOverrides` so **all** unwrapped `http`
  /// and `Dio` calls are automatically captured and mockable on Android, iOS,
  /// and desktop (no-op on Web).
  static void enableGlobalHttpOverrides() =>
      installGlobalHttpOverrides(instance);

  /// Enables Chucker-style live notifications summarizing API calls, crashes,
  /// ANRs, and events with a **Clear** action button and tap-to-open support.
  static Future<void> enableNotifications({VoidCallback? onOpenInspector}) =>
      instance.notifications.init(
        trace: instance,
        onOpenInspector: onOpenInspector,
      );

  /// Current captured network logs ordered newest-first.
  static List<NetworkLog> get logs => instance.store.logs;

  /// Stream emitting updated network log lists on every change.
  static Stream<List<NetworkLog>> get stream => instance.store.stream;

  /// Current captured non-HTTP events ordered newest-first.
  static List<TraceEvent> get events => instance.eventStore.events;

  /// Stream emitting updated event lists on every change.
  static Stream<List<TraceEvent>> get eventStream => instance.eventStore.stream;

  /// Current API mock rules ordered newest-first.
  static List<MockRule> get mockRules => instance.mockStore.rules;

  /// Records a custom analytics or debug event.
  static void logEvent(
    String title, {
    String subtitle = '',
    String meta = 'Analytics',
    Object? details,
  }) {
    if (!instance.isCapturing) return;
    instance.eventStore.add(
      TraceEvent(
        id: instance.nextId(),
        type: TraceEventType.event,
        title: title,
        subtitle: subtitle,
        meta: meta,
        timestamp: DateTime.now(),
        details: details,
      ),
    );
  }

  /// Records a crash or uncaught exception.
  static void logCrash(
    Object error,
    StackTrace? stackTrace, {
    String subtitle = '',
    String meta = 'Uncaught Exception',
  }) {
    if (!instance.isCapturing) return;
    instance.eventStore.add(
      TraceEvent(
        id: instance.nextId(),
        type: TraceEventType.crash,
        title: error.toString(),
        subtitle: subtitle,
        meta: meta,
        timestamp: DateTime.now(),
        details: error.toString(),
        stackTrace: stackTrace?.toString(),
      ),
    );
    instance._triggerAlertVibration();
  }

  /// Records an ANR / main-thread stall event.
  static void logAnr(
    String title, {
    int? blockedMs,
    String subtitle = '',
    String meta = 'Main Thread Watchdog',
    String? stackTrace,
  }) {
    if (!instance.isCapturing) return;
    instance.eventStore.add(
      TraceEvent(
        id: instance.nextId(),
        type: TraceEventType.anr,
        title: title,
        subtitle: subtitle,
        meta: meta,
        timestamp: DateTime.now(),
        blockedMs: blockedMs,
        stackTrace: stackTrace,
      ),
    );
    instance._triggerAlertVibration();
  }

  /// Current registered local DB tables / key-value stores.
  static List<DbTable> get dbTables => instance.dbStore.tables;

  /// Registers or updates a local database table snapshot for inspection.
  static void registerDbTable(DbTable table) =>
      instance.dbStore.upsertTable(table);

  /// Clears rows inside a registered local database table.
  static void clearDbTable(String name) =>
      instance.dbStore.clearTableRows(name);

  /// Removes all registered local database snapshots.
  static void clearDb() => instance.dbStore.clearAll();

  /// Adds an API mock rule.
  static void addMockRule(MockRule rule) => instance.mockStore.add(rule);

  /// Toggles an API mock rule by [id].
  static void toggleMockRule(String id) => instance.mockStore.toggle(id);

  /// Removes an API mock rule by [id].
  static void removeMockRule(String id) => instance.mockStore.remove(id);

  /// Removes network logs and trace events older than the configured
  /// [AppTraceSettings.retentionPeriod]. Returns the total number of removed items.
  static int pruneExpiredLogs() {
    final cutoff = DateTime.now().subtract(
      instance.settingsRepository.current.retentionPeriod,
    );
    final keptLogs = instance.store.logs
        .where((l) => l.requestTime.isAfter(cutoff))
        .toList(growable: false);
    final keptEvents = instance.eventStore.events
        .where((e) => e.timestamp.isAfter(cutoff))
        .toList(growable: false);

    final removed =
        (instance.store.logs.length - keptLogs.length) +
        (instance.eventStore.events.length - keptEvents.length);

    if (keptLogs.length != instance.store.logs.length) {
      instance.store.clear();
      for (final log in keptLogs.reversed) {
        instance.store.add(log);
      }
    }
    if (keptEvents.length != instance.eventStore.events.length) {
      instance.eventStore.clear();
      for (final event in keptEvents.reversed) {
        instance.eventStore.add(event);
      }
    }
    return removed;
  }

  /// Clears all captured network logs.
  static void clear() => instance.store.clear();

  /// Clears both captured network logs and trace events.
  static void clearAll() {
    instance.store.clear();
    instance.eventStore.clear();
  }

  /// Generates a unique monotonic identifier.
  String nextId() {
    _counter += 1;
    return '${DateTime.now().microsecondsSinceEpoch}_$_counter';
  }
}
