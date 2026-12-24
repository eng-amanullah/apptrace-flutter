import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Feed filter tabs matching `apptrace-android`'s `FeedFilter`.
enum FeedFilter { all, http, crash, anr, event }

/// Represents a swipeable page in the Feed pager.
class FeedPageSpec {
  final FeedFilter filter;
  final String method;

  const FeedPageSpec({required this.filter, this.method = 'ALL'});

  @override
  bool operator ==(Object other) =>
      other is FeedPageSpec && other.filter == filter && other.method == method;

  @override
  int get hashCode => Object.hash(filter, method);
}

/// Unified feed item matching `apptrace-android`'s `UnifiedFeedItem`.
sealed class UnifiedFeedItem {
  const UnifiedFeedItem();

  String get id;
  DateTime get sortTime;
}

class NetworkFeedItem extends UnifiedFeedItem {
  final NetworkLog log;

  const NetworkFeedItem(this.log);

  @override
  String get id => log.id;

  @override
  DateTime get sortTime => log.requestTime;
}

class EventFeedItem extends UnifiedFeedItem {
  final TraceEvent event;

  const EventFeedItem(this.event);

  @override
  String get id => event.id;

  @override
  DateTime get sortTime => event.timestamp;
}

/// Immutable state snapshot matching `apptrace-android`'s `InspectorState`.
///
/// In Flutter this state is held by Riverpod's `inspectorNotifierProvider`
/// instead of an Android `ViewModel` / `StateFlow`.
class InspectorState implements MviState {
  static const List<String> httpMethods = [
    'ALL',
    'GET',
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
    'HEAD',
    'OPTIONS',
  ];

  static const List<FeedPageSpec> feedPages = [
    FeedPageSpec(filter: FeedFilter.all),
    FeedPageSpec(filter: FeedFilter.http, method: 'ALL'),
    FeedPageSpec(filter: FeedFilter.crash),
    FeedPageSpec(filter: FeedFilter.anr),
    FeedPageSpec(filter: FeedFilter.event),
  ];

  final int activeHubTab;
  final int activeFeedPageIndex;
  final int activeDbTab;
  final Map<String, int> networkDetailTabs;
  final Map<String, int> eventDetailTabs;
  final String activeHttpMethod;
  final String feedSearch;
  final bool showFeedSearch;
  final String dbSearch;
  final Set<String> revealedTables;
  final Set<String> seenItemIds;
  final bool isPaused;
  final List<NetworkLog> logs;
  final List<TraceEvent> events;
  final List<MockRule> mockRules;
  final List<DbTable> dbTables;
  final AppTraceSettings settings;

  const InspectorState({
    this.activeHubTab = 0,
    this.activeFeedPageIndex = 0,
    this.activeDbTab = 0,
    this.networkDetailTabs = const {},
    this.eventDetailTabs = const {},
    this.activeHttpMethod = 'ALL',
    this.feedSearch = '',
    this.showFeedSearch = false,
    this.dbSearch = '',
    this.revealedTables = const {},
    this.seenItemIds = const {},
    this.isPaused = false,
    this.logs = const [],
    this.events = const [],
    this.mockRules = const [],
    this.dbTables = const [],
    this.settings = const AppTraceSettings(),
  });

  FeedPageSpec get activePage =>
      (activeFeedPageIndex >= 0 && activeFeedPageIndex < feedPages.length)
      ? feedPages[activeFeedPageIndex]
      : feedPages.first;

  FeedFilter get activeFilter => activePage.filter;

  List<UnifiedFeedItem> get unifiedItems {
    final items = <UnifiedFeedItem>[
      for (final log in logs) NetworkFeedItem(log),
      for (final event in events) EventFeedItem(event),
    ];
    items.sort((a, b) => b.sortTime.compareTo(a.sortTime));
    return items;
  }

  int get crashCount =>
      events.where((e) => e.type == TraceEventType.crash).length;
  int get anrCount => events.where((e) => e.type == TraceEventType.anr).length;
  int get eventCount =>
      events.where((e) => e.type == TraceEventType.event).length;
  int get alertCount =>
      logs.where((l) => l.isError).length + crashCount + anrCount;

  static int pageIndexFor(FeedFilter filter) {
    final idx = feedPages.indexWhere((p) => p.filter == filter);
    return idx >= 0 ? idx : 0;
  }

  /// Filters unified feed items using the exact same rules as
  /// `apptrace-android`'s `InspectorState.filteredItemsFor`.
  List<UnifiedFeedItem> filteredItemsFor(FeedPageSpec spec) {
    final q = feedSearch.trim().toLowerCase();
    return unifiedItems
        .where((item) {
          switch (item) {
            case NetworkFeedItem(:final log):
              if (spec.filter != FeedFilter.all &&
                  spec.filter != FeedFilter.http) {
                return false;
              }
              if (spec.filter == FeedFilter.http &&
                  activeHttpMethod != 'ALL' &&
                  log.method.toUpperCase() != activeHttpMethod.toUpperCase()) {
                return false;
              }
              if (q.isEmpty) return true;
              return log.url.toLowerCase().contains(q) ||
                  log.method.toLowerCase().contains(q) ||
                  (log.statusCode?.toString().contains(q) ?? false) ||
                  (log.statusMessage?.toLowerCase().contains(q) ?? false) ||
                  (log.error?.toLowerCase().contains(q) ?? false) ||
                  (log.formattedRequestBody?.toLowerCase().contains(q) ??
                      false) ||
                  (log.formattedResponseBody?.toLowerCase().contains(q) ??
                      false) ||
                  log.requestHeaders.entries.any(
                    (e) =>
                        e.key.toLowerCase().contains(q) ||
                        e.value.toLowerCase().contains(q),
                  ) ||
                  log.responseHeaders.entries.any(
                    (e) =>
                        e.key.toLowerCase().contains(q) ||
                        e.value.toLowerCase().contains(q),
                  );
            case EventFeedItem(:final event):
              final matches =
                  spec.filter == FeedFilter.all ||
                  (spec.filter == FeedFilter.crash &&
                      event.type == TraceEventType.crash) ||
                  (spec.filter == FeedFilter.anr &&
                      event.type == TraceEventType.anr) ||
                  (spec.filter == FeedFilter.event &&
                      event.type == TraceEventType.event);
              if (!matches) return false;
              if (q.isEmpty) return true;
              return event.title.toLowerCase().contains(q) ||
                  event.subtitle.toLowerCase().contains(q) ||
                  event.badgeLabel.toLowerCase().contains(q);
          }
        })
        .toList(growable: false);
  }

  InspectorState copyWith({
    int? activeHubTab,
    int? activeFeedPageIndex,
    int? activeDbTab,
    Map<String, int>? networkDetailTabs,
    Map<String, int>? eventDetailTabs,
    String? activeHttpMethod,
    String? feedSearch,
    bool? showFeedSearch,
    String? dbSearch,
    Set<String>? revealedTables,
    Set<String>? seenItemIds,
    bool? isPaused,
    List<NetworkLog>? logs,
    List<TraceEvent>? events,
    List<MockRule>? mockRules,
    List<DbTable>? dbTables,
    AppTraceSettings? settings,
  }) => InspectorState(
    activeHubTab: activeHubTab ?? this.activeHubTab,
    activeFeedPageIndex: activeFeedPageIndex ?? this.activeFeedPageIndex,
    activeDbTab: activeDbTab ?? this.activeDbTab,
    networkDetailTabs: networkDetailTabs ?? this.networkDetailTabs,
    eventDetailTabs: eventDetailTabs ?? this.eventDetailTabs,
    activeHttpMethod: activeHttpMethod ?? this.activeHttpMethod,
    feedSearch: feedSearch ?? this.feedSearch,
    showFeedSearch: showFeedSearch ?? this.showFeedSearch,
    dbSearch: dbSearch ?? this.dbSearch,
    revealedTables: revealedTables ?? this.revealedTables,
    seenItemIds: seenItemIds ?? this.seenItemIds,
    isPaused: isPaused ?? this.isPaused,
    logs: logs ?? this.logs,
    events: events ?? this.events,
    mockRules: mockRules ?? this.mockRules,
    dbTables: dbTables ?? this.dbTables,
    settings: settings ?? this.settings,
  );
}
