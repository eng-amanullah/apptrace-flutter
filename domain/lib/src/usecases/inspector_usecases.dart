import '../model/db_entry.dart';
import '../model/inspector_settings.dart';
import '../model/mock_rule.dart';
import '../repositories/local_db_repository.dart';
import '../repositories/mock_rule_repository.dart';
import '../repositories/network_log_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/trace_event_repository.dart';

/// Removes captured network logs and trace events older than the configured
/// retention period.
class PruneExpiredLogsUseCase {
  final NetworkLogRepository _networkLogRepository;
  final TraceEventRepository _traceEventRepository;
  final SettingsRepository _settingsRepository;

  const PruneExpiredLogsUseCase({
    required this._networkLogRepository,
    required this._traceEventRepository,
    required this._settingsRepository,
  });

  /// Executes pruning relative to [now] (defaults to `DateTime.now()`).
  /// Returns the total number of removed entries.
  int call({DateTime? now}) {
    final cutoff = (now ?? DateTime.now()).subtract(
      _settingsRepository.current.retentionPeriod,
    );
    final keptLogs = _networkLogRepository.logs
        .where((l) => l.requestTime.isAfter(cutoff))
        .toList(growable: false);
    final keptEvents = _traceEventRepository.events
        .where((e) => e.timestamp.isAfter(cutoff))
        .toList(growable: false);

    final removed =
        (_networkLogRepository.logs.length - keptLogs.length) +
        (_traceEventRepository.events.length - keptEvents.length);

    if (keptLogs.length != _networkLogRepository.logs.length) {
      _networkLogRepository.clear();
      for (final log in keptLogs.reversed) {
        _networkLogRepository.add(log);
      }
    }
    if (keptEvents.length != _traceEventRepository.events.length) {
      _traceEventRepository.clear();
      for (final event in keptEvents.reversed) {
        _traceEventRepository.add(event);
      }
    }
    return removed;
  }
}

/// Clears captured network logs and trace events from the inspector.
class ClearInspectorDataUseCase {
  final NetworkLogRepository _networkLogRepository;
  final TraceEventRepository _traceEventRepository;

  const ClearInspectorDataUseCase({
    required this._networkLogRepository,
    required this._traceEventRepository,
  });

  /// Clears only HTTP network logs.
  void clearLogs() => _networkLogRepository.clear();

  /// Clears both HTTP network logs and non-HTTP trace events.
  void call() {
    _networkLogRepository.clear();
    _traceEventRepository.clear();
  }
}

/// Encapsulates API mock rule mutations against [MockRuleRepository].
class ManageMockRulesUseCase {
  final MockRuleRepository _repository;

  const ManageMockRulesUseCase({required this._repository});

  void add(MockRule rule) => _repository.add(rule);

  void upsert(MockRule rule) => _repository.upsert(rule);

  void toggle(String id) => _repository.toggle(id);

  void remove(String id) => _repository.remove(id);

  void clear() => _repository.clear();
}

/// Encapsulates local database snapshot mutations against [LocalDbRepository].
class ManageLocalDbUseCase {
  final LocalDbRepository _repository;

  const ManageLocalDbUseCase({required this._repository});

  void registerTable(DbTable table) => _repository.upsertTable(table);

  void clearTableRows(String name) => _repository.clearTableRows(name);

  void clearAll() => _repository.clearAll();
}

/// Updates [AppTraceSettings] via [SettingsRepository].
class UpdateSettingsUseCase {
  final SettingsRepository _repository;

  const UpdateSettingsUseCase({required this._repository});

  void call(AppTraceSettings Function(AppTraceSettings current) transform) =>
      _repository.update(transform);
}

/// Aggregates inspector-related domain use cases, matching `apptrace-android`'s
/// `InspectorUseCases` composition bundle.
class InspectorUseCases {
  final PruneExpiredLogsUseCase pruneExpiredLogs;
  final ClearInspectorDataUseCase clearFeed;
  final ManageMockRulesUseCase mockRules;
  final ManageLocalDbUseCase localDb;
  final UpdateSettingsUseCase updateSettings;

  const InspectorUseCases({
    required this.pruneExpiredLogs,
    required this.clearFeed,
    required this.mockRules,
    required this.localDb,
    required this.updateSettings,
  });

  /// Factory matching Android's `createInspectorUseCases(...)`.
  factory InspectorUseCases.create({
    required NetworkLogRepository logRepository,
    required TraceEventRepository eventRepository,
    required MockRuleRepository mockRuleRepository,
    required LocalDbRepository localDbRepository,
    required SettingsRepository settingsRepository,
  }) => InspectorUseCases(
    pruneExpiredLogs: PruneExpiredLogsUseCase(
      networkLogRepository: logRepository,
      traceEventRepository: eventRepository,
      settingsRepository: settingsRepository,
    ),
    clearFeed: ClearInspectorDataUseCase(
      networkLogRepository: logRepository,
      traceEventRepository: eventRepository,
    ),
    mockRules: ManageMockRulesUseCase(repository: mockRuleRepository),
    localDb: ManageLocalDbUseCase(repository: localDbRepository),
    updateSettings: UpdateSettingsUseCase(repository: settingsRepository),
  );
}
