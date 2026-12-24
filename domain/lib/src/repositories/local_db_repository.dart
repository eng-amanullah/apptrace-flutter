import '../model/db_entry.dart';

/// Contract for registering and inspecting local database tables / key-value
/// stores inside the AppTraceCore **DB** tab.
///
/// Host apps can register snapshots from `sqflite`, `Drift`, `Hive`, `Isar`,
/// `SharedPreferences`, or `FlutterSecureStorage` — or override this provider
/// in Riverpod with a live adapter.
abstract interface class LocalDbRepository {
  List<DbTable> get tables;
  Stream<List<DbTable>> get stream;

  void upsertTable(DbTable table);
  void removeTable(String name);
  void clearTableRows(String name);
  void clearAll();
  Future<void> dispose();
}
