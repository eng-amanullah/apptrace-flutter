import 'dart:async';

import '../../domain/entities/network_log.dart';
import '../../domain/repositories/network_log_repository.dart';

/// Default in-memory ring-buffer implementation of [NetworkLogRepository].
///
/// Works identically across Android, iOS, Web, and desktop without platform plugins.
class AppTraceStore implements NetworkLogRepository {
  int _maxLogs;
  final List<NetworkLog> _logs = <NetworkLog>[];
  final StreamController<List<NetworkLog>> _controller =
      StreamController<List<NetworkLog>>.broadcast();

  AppTraceStore({int maxLogs = 300})
    // ignore: prefer_initializing_formals
    : _maxLogs = maxLogs;

  @override
  int get maxLogs => _maxLogs;

  @override
  set maxLogs(int value) {
    _maxLogs = value < 1 ? 1 : value;
    if (_logs.length > _maxLogs) {
      _logs.removeRange(_maxLogs, _logs.length);
      _emit();
    }
  }

  @override
  List<NetworkLog> get logs => List<NetworkLog>.unmodifiable(_logs);

  @override
  Stream<List<NetworkLog>> get stream => _controller.stream;

  @override
  void add(NetworkLog log) {
    _logs.insert(0, log);
    if (_logs.length > _maxLogs) {
      _logs.removeRange(_maxLogs, _logs.length);
    }
    _emit();
  }

  @override
  void upsert(NetworkLog log) {
    final index = _logs.indexWhere((item) => item.id == log.id);
    if (index >= 0) {
      _logs[index] = log;
    } else {
      _logs.insert(0, log);
      if (_logs.length > _maxLogs) {
        _logs.removeRange(_maxLogs, _logs.length);
      }
    }
    _emit();
  }

  @override
  void updateById(
    String id,
    NetworkLog Function(NetworkLog current) transform,
  ) {
    final index = _logs.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _logs[index] = transform(_logs[index]);
    _emit();
  }

  @override
  NetworkLog? findById(String id) {
    for (final item in _logs) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  List<NetworkLog> filtered(NetworkLogFilter filter) {
    return _logs.where(filter.matches).toList(growable: false);
  }

  @override
  void clear() {
    if (_logs.isEmpty) return;
    _logs.clear();
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(logs);
    }
  }

  @override
  Future<void> dispose() => _controller.close();
}

/// Alias highlighting the Clean Architecture data-layer naming.
typedef InMemoryNetworkLogRepository = AppTraceStore;
