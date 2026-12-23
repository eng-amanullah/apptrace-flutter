import 'dart:async';

import '../../domain/entities/mock_rule.dart';
import '../../domain/repositories/mock_rule_repository.dart';

/// Default in-memory implementation of [MockRuleRepository].
class AppTraceMockStore implements MockRuleRepository {
  final List<MockRule> _rules = <MockRule>[];
  final StreamController<List<MockRule>> _controller =
      StreamController<List<MockRule>>.broadcast();

  @override
  List<MockRule> get rules => List<MockRule>.unmodifiable(_rules);

  @override
  Stream<List<MockRule>> get stream => _controller.stream;

  @override
  int get activeCount => _rules.where((r) => r.enabled).length;

  @override
  void add(MockRule rule) {
    _rules.insert(0, rule);
    _emit();
  }

  @override
  void upsert(MockRule rule) {
    final index = _rules.indexWhere((r) => r.id == rule.id);
    if (index >= 0) {
      _rules[index] = rule;
    } else {
      _rules.insert(0, rule);
    }
    _emit();
  }

  @override
  void toggle(String id) {
    final index = _rules.indexWhere((r) => r.id == id);
    if (index < 0) return;
    _rules[index] = _rules[index].copyWith(enabled: !_rules[index].enabled);
    _emit();
  }

  @override
  void remove(String id) {
    final before = _rules.length;
    _rules.removeWhere((r) => r.id == id);
    if (_rules.length != before) {
      _emit();
    }
  }

  @override
  MockRule? findMatch(String method, String url) {
    for (final rule in _rules) {
      if (rule.matches(method, url)) return rule;
    }
    return null;
  }

  @override
  void clear() {
    if (_rules.isEmpty) return;
    _rules.clear();
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(rules);
    }
  }

  @override
  Future<void> dispose() => _controller.close();
}

/// Alias highlighting the Clean Architecture data-layer naming.
typedef InMemoryMockRuleRepository = AppTraceMockStore;
