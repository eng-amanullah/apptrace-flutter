import 'package:flutter/foundation.dart';

import '../../domain/entities/inspector_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// Default in-memory [SettingsRepository] backed by a [ValueNotifier].
class InMemorySettingsRepository implements SettingsRepository {
  final ValueNotifier<AppTraceSettings> _notifier;

  InMemorySettingsRepository({
    AppTraceSettings initial = const AppTraceSettings(),
  }) : _notifier = ValueNotifier<AppTraceSettings>(initial);

  @override
  ValueListenable<AppTraceSettings> get listenable => _notifier;

  @override
  AppTraceSettings get current => _notifier.value;

  @override
  void update(AppTraceSettings Function(AppTraceSettings current) transform) {
    _notifier.value = transform(_notifier.value);
  }
}
