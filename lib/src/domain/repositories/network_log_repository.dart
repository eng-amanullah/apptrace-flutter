import '../model/network_log.dart';

/// Contract for storing and observing captured [NetworkLog] entries.
///
/// Swap the default in-memory implementation with a persistent backend
/// (e.g. SQLite/Drift) via Riverpod provider overrides without changing
/// any adapter or UI code.
abstract interface class NetworkLogRepository {
  int get maxLogs;
  set maxLogs(int value);

  List<NetworkLog> get logs;
  Stream<List<NetworkLog>> get stream;

  void add(NetworkLog log);
  void upsert(NetworkLog log);
  void updateById(String id, NetworkLog Function(NetworkLog current) transform);
  NetworkLog? findById(String id);
  List<NetworkLog> filtered(NetworkLogFilter filter);
  void removeByIds(Set<String> ids);
  void clear();
  Future<void> dispose();
}
