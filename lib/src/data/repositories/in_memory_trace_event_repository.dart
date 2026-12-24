import 'dart:async';

import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Default in-memory ring-buffer implementation of [TraceEventRepository].
class AppTraceEventStore implements TraceEventRepository {
  int _maxEvents;
  final List<TraceEvent> _events = <TraceEvent>[];
  final StreamController<List<TraceEvent>> _controller =
      StreamController<List<TraceEvent>>.broadcast();

  AppTraceEventStore({int maxEvents = 300})
    // ignore: prefer_initializing_formals
    : _maxEvents = maxEvents;

  @override
  int get maxEvents => _maxEvents;

  @override
  set maxEvents(int value) {
    _maxEvents = value < 1 ? 1 : value;
    if (_events.length > _maxEvents) {
      _events.removeRange(_maxEvents, _events.length);
      _emit();
    }
  }

  @override
  List<TraceEvent> get events => List<TraceEvent>.unmodifiable(_events);

  @override
  Stream<List<TraceEvent>> get stream => _controller.stream;

  @override
  void add(TraceEvent event) {
    _events.insert(0, event);
    if (_events.length > _maxEvents) {
      _events.removeRange(_maxEvents, _events.length);
    }
    _emit();
  }

  @override
  void removeByIds(Set<String> ids) {
    if (ids.isEmpty) return;
    final before = _events.length;
    _events.removeWhere((item) => ids.contains(item.id));
    if (_events.length != before) {
      _emit();
    }
  }

  @override
  void clear() {
    if (_events.isEmpty) return;
    _events.clear();
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(events);
    }
  }

  @override
  Future<void> dispose() => _controller.close();
}

/// Alias highlighting the Clean Architecture data-layer naming.
typedef InMemoryTraceEventRepository = AppTraceEventStore;
