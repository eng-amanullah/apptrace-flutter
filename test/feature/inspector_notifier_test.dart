import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    AppTrace.init(config: const AppTraceConfig(enabled: true, maxLogs: 50));
    AppTrace.resume();
    AppTrace.clearAll();
    AppTrace.instance.mockStore.clear();
    AppTrace.clearDb();
    AppTrace.updateSettings((_) => const AppTraceSettings());
  });

  group('InspectorNotifier (Riverpod MVI Store)', () {
    test('dispatches UI navigation, search, reveal, and seen intents', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(inspectorNotifierProvider.notifier);

      notifier.dispatch(const SelectHubTab(2));
      expect(container.read(inspectorNotifierProvider).activeHubTab, 2);

      notifier.dispatch(const ToggleFeedSearch());
      expect(container.read(inspectorNotifierProvider).showFeedSearch, isTrue);

      notifier.dispatch(const UpdateFeedSearch('checkout'));
      expect(container.read(inspectorNotifierProvider).feedSearch, 'checkout');

      // Closing search clears query (matching Android InspectorHubContent.kt).
      notifier.dispatch(const ToggleFeedSearch());
      expect(container.read(inspectorNotifierProvider).showFeedSearch, isFalse);
      expect(container.read(inspectorNotifierProvider).feedSearch, isEmpty);

      notifier.dispatch(const ToggleDbReveal('users'));
      expect(
        container.read(inspectorNotifierProvider).revealedTables,
        contains('users'),
      );
      notifier.dispatch(const ToggleDbReveal('users'));
      expect(container.read(inspectorNotifierProvider).revealedTables, isEmpty);

      notifier.dispatch(const MarkItemSeen('log-1'));
      expect(
        container.read(inspectorNotifierProvider).seenItemIds,
        contains('log-1'),
      );
    });

    test('filters unified feed items identically to Android InspectorState', () {
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'n1',
          method: 'GET',
          url: 'https://api.example.com/v1/users',
          requestTime: DateTime(2026, 12, 23, 12, 0),
          statusCode: 200,
        ),
      );
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'n2',
          method: 'POST',
          url: 'https://api.example.com/v1/checkout',
          requestTime: DateTime(2026, 12, 23, 12, 1),
          statusCode: 500,
        ),
      );
      AppTrace.logCrash(StateError('boom'), null);
      AppTrace.logAnr('blocked', blockedMs: 5000);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(inspectorNotifierProvider.notifier);
      final state = container.read(inspectorNotifierProvider);

      expect(state.crashCount, 1);
      expect(state.anrCount, 1);
      expect(state.alertCount, 3); // 500 + crash + anr

      expect(
        state.filteredItemsFor(const FeedPageSpec(filter: FeedFilter.all)).length,
        4,
      );
      expect(
        state.filteredItemsFor(const FeedPageSpec(filter: FeedFilter.crash)).length,
        1,
      );

      notifier.dispatch(const SelectHttpMethod('POST'));
      final postOnly = container
          .read(inspectorNotifierProvider)
          .filteredItemsFor(const FeedPageSpec(filter: FeedFilter.http));
      expect(postOnly.map((e) => e.id).toList(), ['n2']);

      notifier.dispatch(const SelectHttpMethod('ALL'));
      notifier.dispatch(const UpdateFeedSearch('users'));
      final searched = container
          .read(inspectorNotifierProvider)
          .filteredItemsFor(const FeedPageSpec(filter: FeedFilter.all));
      expect(searched.map((e) => e.id).toList(), ['n1']);
    });

    test('delegates mock and clear intents through InspectorUseCases', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(inspectorNotifierProvider.notifier);
      notifier.dispatch(
        const UpsertMockRule(
          MockRule(
            id: 'm1',
            method: 'GET',
            pathPattern: '/health',
            statusCode: 200,
            delayMs: 0,
            responseBody: '{"ok":true}',
          ),
        ),
      );
      expect(AppTrace.mockRules.length, 1);

      notifier.dispatch(const ToggleMockRule('m1'));
      expect(AppTrace.mockRules.first.enabled, isFalse);

      notifier.dispatch(const RemoveMockRule('m1'));
      expect(AppTrace.mockRules, isEmpty);

      AppTrace.logEvent('tap');
      expect(AppTrace.events.length, 1);
      notifier.dispatch(const ClearFeed());
      expect(AppTrace.events, isEmpty);
    });

    test('persists DB and detail tab indices across intents', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(inspectorNotifierProvider.notifier);

      notifier.dispatch(const SelectDbTab(1));
      expect(container.read(inspectorNotifierProvider).activeDbTab, 1);

      notifier.dispatch(const SelectDbTab(99));
      expect(container.read(inspectorNotifierProvider).activeDbTab, 1);

      notifier.dispatch(const SelectNetworkDetailTab('log-1', 3));
      expect(
        container.read(inspectorNotifierProvider).networkDetailTabs['log-1'],
        3,
      );

      notifier.dispatch(const SelectEventDetailTab('ev-1', 2));
      expect(
        container.read(inspectorNotifierProvider).eventDetailTabs['ev-1'],
        2,
      );
    });

    test('DeleteFeedItems removes targeted logs/events and clears seen IDs', () {
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'l1',
          method: 'GET',
          url: 'https://api.example.com/a',
          requestTime: DateTime(2026, 12, 24, 7, 0),
          statusCode: 200,
        ),
      );
      AppTrace.instance.store.add(
        NetworkLog(
          id: 'l2',
          method: 'POST',
          url: 'https://api.example.com/b',
          requestTime: DateTime(2026, 12, 24, 7, 1),
          statusCode: 201,
        ),
      );
      AppTrace.logEvent('evt_keep');
      final eventId = AppTrace.events.first.id;

      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(inspectorNotifierProvider.notifier);
      notifier.dispatch(const MarkItemSeen('l1'));
      notifier.dispatch(MarkItemSeen(eventId));
      notifier.dispatch(DeleteFeedItems(logIds: const {'l1'}, eventIds: {eventId}));

      expect(AppTrace.instance.store.logs.map((l) => l.id).toList(), ['l2']);
      expect(AppTrace.events, isEmpty);
      expect(container.read(inspectorNotifierProvider).seenItemIds, isEmpty);
    });

    test('MockRule conflict detection ignores HTTP method per endpoint', () {
      const activeGet = MockRule(
        id: 'm1',
        enabled: true,
        method: 'GET',
        pathPattern: '/api/v1/orders/',
      );
      const disabledPost = MockRule(
        id: 'm2',
        enabled: false,
        method: 'POST',
        pathPattern: '/API/V1/ORDERS',
      );
      const differentPath = MockRule(
        id: 'm3',
        enabled: true,
        method: 'GET',
        pathPattern: '/api/v1/users',
      );

      expect(disabledPost.conflictsWith(activeGet), isTrue);
      expect(differentPath.conflictsWith(activeGet), isFalse);
      expect(activeGet.conflictsWith(activeGet), isFalse);
      expect(
        MockRule.findConflictingActive(
          disabledPost,
          const [activeGet, disabledPost, differentPath],
        ).map((r) => r.id).toList(),
        ['m1'],
      );
    });
  });
}
