import 'dart:async';

import '../../domain/entities/db_entry.dart';
import '../../domain/repositories/local_db_repository.dart';

/// Default in-memory implementation of [LocalDbRepository].
class InMemoryLocalDbRepository implements LocalDbRepository {
  final List<DbTable> _tables = <DbTable>[];
  final StreamController<List<DbTable>> _controller =
      StreamController<List<DbTable>>.broadcast();

  @override
  List<DbTable> get tables => List<DbTable>.unmodifiable(_tables);

  @override
  Stream<List<DbTable>> get stream => _controller.stream;

  @override
  void upsertTable(DbTable table) {
    final index = _tables.indexWhere((t) => t.name == table.name);
    if (index >= 0) {
      _tables[index] = table;
    } else {
      _tables.add(table);
    }
    _emit();
  }

  @override
  void removeTable(String name) {
    final before = _tables.length;
    _tables.removeWhere((t) => t.name == name);
    if (_tables.length != before) {
      _emit();
    }
  }

  @override
  void clearTableRows(String name) {
    final index = _tables.indexWhere((t) => t.name == name);
    if (index < 0) return;
    _tables[index] = _tables[index].copyWith(
      rows: const [],
      updatedAt: DateTime.now(),
    );
    _emit();
  }

  @override
  void clearAll() {
    if (_tables.isEmpty) return;
    _tables.clear();
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(tables);
    }
  }

  @override
  Future<void> dispose() => _controller.close();
}
