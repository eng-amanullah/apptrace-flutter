import '../entities/mock_rule.dart';

/// Contract for managing API [MockRule] definitions and matching requests.
abstract interface class MockRuleRepository {
  List<MockRule> get rules;
  Stream<List<MockRule>> get stream;
  int get activeCount;

  void add(MockRule rule);
  void upsert(MockRule rule);
  void toggle(String id);
  void remove(String id);
  MockRule? findMatch(String method, String url);
  void clear();
  Future<void> dispose();
}
