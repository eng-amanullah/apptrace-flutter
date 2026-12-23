import 'package:flutter/foundation.dart';

/// Describes which runtime capabilities are available on the current platform
/// (`Android`, `iOS`, `Web`, `macOS`, `Windows`, `Linux`).
abstract final class AppTracePlatform {
  static bool get isWeb => kIsWeb;

  static bool get supportsGlobalHttpOverrides => !kIsWeb;

  static bool get supportsLocalNotifications => !kIsWeb;

  static String get name {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }
}
