import '../model/trace_event.dart';

/// Contract for storing and observing captured [TraceEvent] entries
/// (crashes, ANRs, and custom analytics/debug events).
abstract interface class TraceEventRepository {
  int get maxEvents;
  set maxEvents(int value);

  List<TraceEvent> get events;
  Stream<List<TraceEvent>> get stream;

  void add(TraceEvent event);
  void removeByIds(Set<String> ids);
  void clear();
  Future<void> dispose();
}
