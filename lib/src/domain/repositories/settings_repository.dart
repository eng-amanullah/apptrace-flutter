import 'package:flutter/foundation.dart';

import '../entities/inspector_settings.dart';

/// Contract for reading, updating, and observing [AppTraceSettings].
abstract interface class SettingsRepository {
  ValueListenable<AppTraceSettings> get listenable;
  AppTraceSettings get current;

  void update(AppTraceSettings Function(AppTraceSettings current) transform);
}
