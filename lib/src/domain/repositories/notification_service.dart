import 'package:flutter/foundation.dart';

/// Platform-agnostic contract for displaying live inspector notifications.
///
/// The default implementation uses `flutter_local_notifications` on mobile and
/// desktop, and safely no-ops on Web (ready for a future Web Notifications /
/// browser extension backend).
abstract interface class NotificationService {
  Future<void> init({VoidCallback? onOpenInspector});
  Future<void> cancel();
  Future<void> dispose();
}
