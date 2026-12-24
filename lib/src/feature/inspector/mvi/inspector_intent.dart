import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// User intents matching `apptrace-android`'s `InspectorIntent`.
sealed class InspectorIntent implements MviIntent {
  const InspectorIntent();
}

final class SelectHubTab extends InspectorIntent {
  final int index;
  const SelectHubTab(this.index);
}

final class SelectFeedPage extends InspectorIntent {
  final int pageIndex;
  const SelectFeedPage(this.pageIndex);
}

final class SelectDbTab extends InspectorIntent {
  final int index;
  const SelectDbTab(this.index);
}

final class SelectNetworkDetailTab extends InspectorIntent {
  final String logId;
  final int tabIndex;
  const SelectNetworkDetailTab(this.logId, this.tabIndex);
}

final class SelectEventDetailTab extends InspectorIntent {
  final String eventId;
  final int tabIndex;
  const SelectEventDetailTab(this.eventId, this.tabIndex);
}

final class SelectHttpMethod extends InspectorIntent {
  final String method;
  const SelectHttpMethod(this.method);
}

final class ToggleFeedSearch extends InspectorIntent {
  const ToggleFeedSearch();
}

final class UpdateFeedSearch extends InspectorIntent {
  final String query;
  const UpdateFeedSearch(this.query);
}

final class UpdateDbSearch extends InspectorIntent {
  final String query;
  const UpdateDbSearch(this.query);
}

final class ToggleDbReveal extends InspectorIntent {
  final String tableName;
  const ToggleDbReveal(this.tableName);
}

final class MarkItemSeen extends InspectorIntent {
  final String id;
  const MarkItemSeen(this.id);
}

final class TogglePause extends InspectorIntent {
  final bool? paused;
  const TogglePause([this.paused]);
}

final class ClearFeed extends InspectorIntent {
  const ClearFeed();
}

final class DeleteFeedItems extends InspectorIntent {
  final Set<String> logIds;
  final Set<String> eventIds;
  const DeleteFeedItems({required this.logIds, required this.eventIds});
}

final class UpsertMockRule extends InspectorIntent {
  final MockRule rule;
  const UpsertMockRule(this.rule);
}

final class ToggleMockRule extends InspectorIntent {
  final String id;
  const ToggleMockRule(this.id);
}

final class RemoveMockRule extends InspectorIntent {
  final String id;
  const RemoveMockRule(this.id);
}

final class ClearDbTable extends InspectorIntent {
  final String name;
  const ClearDbTable(this.name);
}

final class UpdateSettingsIntent extends InspectorIntent {
  final AppTraceSettings Function(AppTraceSettings current) transform;
  const UpdateSettingsIntent(this.transform);
}
