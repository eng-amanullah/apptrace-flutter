import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'inspector_intent.dart';
import 'inspector_state.dart';

/// Riverpod equivalent of `apptrace-android`'s `InspectorHubViewModel` /
/// `InspectorStore`: holds the immutable [InspectorState] and delegates all
/// mutations to [InspectorUseCases].
final inspectorNotifierProvider =
    NotifierProvider<InspectorNotifier, InspectorState>(InspectorNotifier.new);

class InspectorNotifier extends Notifier<InspectorState> {
  @override
  InspectorState build() {
    final logs =
        ref.watch(networkLogsProvider).valueOrNull ??
        ref.watch(networkLogRepositoryProvider).logs;
    final events =
        ref.watch(traceEventsProvider).valueOrNull ??
        ref.watch(traceEventRepositoryProvider).events;
    final mockRules =
        ref.watch(mockRulesProvider).valueOrNull ??
        ref.watch(mockRuleRepositoryProvider).rules;
    final dbTables =
        ref.watch(localDbTablesProvider).valueOrNull ??
        ref.watch(localDbRepositoryProvider).tables;
    final settings = ref.watch(appTraceSettingsProvider);
    final isPaused = ref.watch(appTracePausedProvider);

    final prev = stateOrNull;
    return (prev ?? const InspectorState()).copyWith(
      logs: logs,
      events: events,
      mockRules: mockRules,
      dbTables: dbTables,
      settings: settings,
      isPaused: isPaused,
    );
  }

  /// Processes a unidirectional [InspectorIntent].
  void dispatch(InspectorIntent intent) {
    final useCases = ref.read(inspectorUseCasesProvider);
    switch (intent) {
      case SelectHubTab(:final index):
        state = state.copyWith(activeHubTab: index);
      case SelectFeedPage(:final pageIndex):
        state = state.copyWith(activeFeedPageIndex: pageIndex);
      case SelectDbTab(:final index):
        state = state.copyWith(activeDbTab: index.clamp(0, 1));
      case SelectNetworkDetailTab(:final logId, :final tabIndex):
        state = state.copyWith(
          networkDetailTabs: {
            ...state.networkDetailTabs,
            logId: tabIndex.clamp(0, 3),
          },
        );
      case SelectEventDetailTab(:final eventId, :final tabIndex):
        state = state.copyWith(
          eventDetailTabs: {
            ...state.eventDetailTabs,
            eventId: tabIndex.clamp(0, 2),
          },
        );
      case SelectHttpMethod(:final method):
        state = state.copyWith(activeHttpMethod: method);
      case ToggleFeedSearch():
        final next = !state.showFeedSearch;
        state = state.copyWith(
          showFeedSearch: next,
          feedSearch: next ? state.feedSearch : '',
        );
      case UpdateFeedSearch(:final query):
        state = state.copyWith(feedSearch: query);
      case UpdateDbSearch(:final query):
        state = state.copyWith(dbSearch: query);
      case ToggleDbReveal(:final tableName):
        final next = Set<String>.from(state.revealedTables);
        if (!next.add(tableName)) next.remove(tableName);
        state = state.copyWith(revealedTables: next);
      case MarkItemSeen(:final id):
        if (!state.seenItemIds.contains(id)) {
          state = state.copyWith(seenItemIds: {...state.seenItemIds, id});
        }
      case TogglePause(:final paused):
        final controller = ref.read(appTracePausedProvider.notifier);
        if (paused == null) {
          controller.toggle();
        } else if (paused) {
          controller.pause();
        } else {
          controller.resume();
        }
      case ClearFeed():
        useCases.clearFeed();
        state = state.copyWith(seenItemIds: const {});
      case DeleteFeedItems(:final logIds, :final eventIds):
        if (logIds.isNotEmpty) {
          ref.read(networkLogRepositoryProvider).removeByIds(logIds);
        }
        if (eventIds.isNotEmpty) {
          ref.read(traceEventRepositoryProvider).removeByIds(eventIds);
        }
        final removed = {...logIds, ...eventIds};
        if (removed.isNotEmpty) {
          state = state.copyWith(
            seenItemIds: state.seenItemIds
                .where((id) => !removed.contains(id))
                .toSet(),
          );
        }
      case UpsertMockRule(:final rule):
        useCases.mockRules.upsert(rule);
      case ToggleMockRule(:final id):
        useCases.mockRules.toggle(id);
      case RemoveMockRule(:final id):
        useCases.mockRules.remove(id);
      case ClearDbTable(:final name):
        useCases.localDb.clearTableRows(name);
      case UpdateSettingsIntent(:final transform):
        useCases.updateSettings(transform);
    }
  }
}
