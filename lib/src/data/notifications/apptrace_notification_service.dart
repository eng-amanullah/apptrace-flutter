import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../apptrace.dart';
import '../../domain/entities/network_log.dart';
import '../../domain/entities/trace_event.dart';
import '../../domain/repositories/notification_service.dart';

/// Chucker-style live notification service for [AppTrace].
///
/// Updates a single summary notification whenever HTTP requests, crashes, ANRs,
/// or custom events are recorded, with a **Clear** action button and tap-to-open
/// support. Respects the `Persistent Notification` toggle in Settings.
class AppTraceNotificationService implements NotificationService {
  static const int _notificationId = 77101;
  static const String _channelId = 'apptrace_inspector';
  static const String _channelName = 'AppTrace Inspector';
  static const String _channelDescription =
      'Live HTTP traffic, crash, ANR, and event summary';
  static const String _clearActionId = 'apptrace_clear';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<List<NetworkLog>>? _logsSub;
  StreamSubscription<List<TraceEvent>>? _eventsSub;
  VoidCallback? _settingsListener;
  VoidCallback? _onOpenInspector;
  bool _initialized = false;

  /// Initializes notification channels, permissions, and reactive listeners.
  @override
  Future<void> init({AppTrace? trace, VoidCallback? onOpenInspector}) async {
    if (kIsWeb) return;
    _onOpenInspector = onOpenInspector;
    final appTrace = trace ?? AppTrace.instance;

    if (!_initialized) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      try {
        await _plugin.initialize(
          settings: settings,
          onDidReceiveNotificationResponse: _handleResponse,
        );
        final launchDetails = await _plugin.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp ?? false) {
          final response = launchDetails?.notificationResponse;
          if (response != null) {
            _handleResponse(response);
          }
        }
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        _initialized = true;
      } catch (error) {
        debugPrint('AppTraceNotificationService init skipped: $error');
        return;
      }
    }

    await _logsSub?.cancel();
    await _eventsSub?.cancel();
    if (_settingsListener != null) {
      appTrace.settings.removeListener(_settingsListener!);
    }

    _logsSub = appTrace.store.stream.listen((_) => _sync(appTrace));
    _eventsSub = appTrace.eventStore.stream.listen((_) => _sync(appTrace));
    _settingsListener = () => _sync(appTrace);
    appTrace.settings.addListener(_settingsListener!);

    await _sync(appTrace);
  }

  void _handleResponse(NotificationResponse response) {
    if (response.actionId == _clearActionId) {
      AppTrace.clearAll();
      unawaited(cancel());
      return;
    }
    _onOpenInspector?.call();
  }

  Future<void> _sync(AppTrace trace) async {
    if (!_initialized) return;
    if (!trace.settingsRepository.current.persistentNotificationEnabled) {
      await cancel();
      return;
    }

    final logs = trace.store.logs;
    final events = trace.eventStore.events;
    if (logs.isEmpty && events.isEmpty) {
      await cancel();
      return;
    }

    final crashes = events.where((e) => e.type == TraceEventType.crash).length;
    final anrs = events.where((e) => e.type == TraceEventType.anr).length;
    final customEvents = events.length - crashes - anrs;

    final titleParts = <String>[
      if (logs.isNotEmpty) '${logs.length} API',
      if (crashes > 0) '$crashes Crash',
      if (anrs > 0) '$anrs ANR',
      if (customEvents > 0) '$customEvents Events',
    ];
    final title = 'AppTrace · ${titleParts.join(' · ')}';

    final latestLines = _buildLatestLines(logs, events);
    final body = latestLines.isEmpty
        ? 'Tap to open inspector'
        : latestLines.first;

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      styleInformation: InboxStyleInformation(
        latestLines,
        summaryText: '${logs.length + events.length} captured',
      ),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          _clearActionId,
          'Clear',
          // Route to the main isolate so AppTrace.clearAll() empties the live
          // in-memory feed immediately instead of running in a separate isolate.
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentSound: false,
      presentBadge: false,
    );

    try {
      await _plugin.show(
        id: _notificationId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
          macOS: darwinDetails,
        ),
      );
    } catch (error) {
      debugPrint('AppTraceNotificationService show skipped: $error');
    }
  }

  List<String> _buildLatestLines(
    List<NetworkLog> logs,
    List<TraceEvent> events,
  ) {
    final entries = <({DateTime time, String text})>[
      for (final l in logs)
        (
          time: l.requestTime,
          text:
              '[${l.statusCode ?? (l.error != null ? 'ERR' : '...')}] '
              '${l.method} ${l.path}${l.isMocked ? ' (MOCK)' : ''}',
        ),
      for (final e in events)
        (time: e.timestamp, text: '[${e.badgeLabel}] ${e.title}'),
    ]..sort((a, b) => b.time.compareTo(a.time));

    return entries.take(5).map((e) => e.text).toList(growable: false);
  }

  /// Dismisses the active AppTrace summary notification.
  @override
  Future<void> cancel() async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _notificationId);
    } catch (_) {}
  }

  /// Cancels subscriptions and detaches listeners.
  @override
  Future<void> dispose() async {
    await _logsSub?.cancel();
    await _eventsSub?.cancel();
    if (_settingsListener != null) {
      AppTrace.instance.settings.removeListener(_settingsListener!);
      _settingsListener = null;
    }
  }
}
