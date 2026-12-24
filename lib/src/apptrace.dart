import 'dart:async';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/core/network/apptrace_core_network.dart';
import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Main facade for AppTrace inspection, mocking, and telemetry.
///
/// Delegates runtime storage and telemetry to [AppTraceCore.instance] while
/// exposing network adapter factories from `apptrace_core_network`.
class AppTrace {
  static AppTraceCore get instance => AppTraceCore.instance;

  AppTrace._();

  /// Initializes or updates [AppTrace] configuration.
  static void init({AppTraceConfig config = const AppTraceConfig()}) =>
      AppTraceCore.init(config: config);

  /// Updates the live configuration using [transform].
  static void updateConfig(
    AppTraceConfig Function(AppTraceConfig current) transform,
  ) => AppTraceCore.updateConfig(transform);

  /// Updates Inspector Hub UI settings using [transform].
  static void updateSettings(
    AppTraceSettings Function(AppTraceSettings current) transform,
  ) => AppTraceCore.updateSettings(transform);

  /// Pauses capturing new network logs and events.
  static void pause() => AppTraceCore.pause();

  /// Resumes capturing new network logs and events.
  static void resume() => AppTraceCore.resume();

  /// Toggles the pause state.
  static void togglePause() => AppTraceCore.togglePause();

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
      AppTraceCore.enableNotifications(onOpenInspector: onOpenInspector);

  /// Current captured network logs ordered newest-first.
  static List<NetworkLog> get logs => AppTraceCore.logs;

  /// Stream emitting updated network log lists on every change.
  static Stream<List<NetworkLog>> get stream => AppTraceCore.stream;

  /// Current captured non-HTTP events ordered newest-first.
  static List<TraceEvent> get events => AppTraceCore.events;

  /// Stream emitting updated event lists on every change.
  static Stream<List<TraceEvent>> get eventStream => AppTraceCore.eventStream;

  /// Current API mock rules ordered newest-first.
  static List<MockRule> get mockRules => AppTraceCore.mockRules;

  /// Records a custom analytics or debug event.
  static void logEvent(
    String title, {
    String subtitle = '',
    String meta = 'Analytics',
    Object? details,
  }) => AppTraceCore.logEvent(
    title,
    subtitle: subtitle,
    meta: meta,
    details: details,
  );

  /// Records a crash or uncaught exception.
  static void logCrash(
    Object error,
    StackTrace? stackTrace, {
    String subtitle = '',
    String meta = 'Uncaught Exception',
  }) => AppTraceCore.logCrash(
    error,
    stackTrace,
    subtitle: subtitle,
    meta: meta,
  );

  /// Records an ANR / main-thread stall event.
  static void logAnr(
    String title, {
    int? blockedMs,
    String subtitle = '',
    String meta = 'Main Thread Watchdog',
    String? stackTrace,
  }) => AppTraceCore.logAnr(
    title,
    blockedMs: blockedMs,
    subtitle: subtitle,
    meta: meta,
    stackTrace: stackTrace,
  );

  /// Current registered local DB tables / key-value stores.
  static List<DbTable> get dbTables => AppTraceCore.dbTables;

  /// Registers or updates a local database table snapshot for inspection.
  static void registerDbTable(DbTable table) =>
      AppTraceCore.registerDbTable(table);

  /// Clears rows inside a registered local database table.
  static void clearDbTable(String name) => AppTraceCore.clearDbTable(name);

  /// Removes all registered local database snapshots.
  static void clearDb() => AppTraceCore.clearDb();

  /// Adds an API mock rule.
  static void addMockRule(MockRule rule) => AppTraceCore.addMockRule(rule);

  /// Toggles an API mock rule by [id].
  static void toggleMockRule(String id) => AppTraceCore.toggleMockRule(id);

  /// Removes an API mock rule by [id].
  static void removeMockRule(String id) => AppTraceCore.removeMockRule(id);

  /// Removes network logs and trace events older than the configured
  /// [AppTraceSettings.retentionPeriod]. Returns the total number of removed items.
  static int pruneExpiredLogs() => AppTraceCore.pruneExpiredLogs();

  /// Clears all captured network logs.
  static void clear() => AppTraceCore.clear();

  /// Clears both captured network logs and trace events.
  static void clearAll() => AppTraceCore.clearAll();
}
