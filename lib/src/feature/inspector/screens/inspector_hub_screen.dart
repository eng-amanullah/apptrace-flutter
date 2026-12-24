import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mvi/inspector_intent.dart';
import '../mvi/inspector_notifier.dart';

import 'package:apptrace_flutter/src/data/apptrace_data.dart';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

import 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';

import 'package:apptrace_flutter/src/feature/db/apptrace_feature_db.dart';
import 'package:apptrace_flutter/src/feature/mock/apptrace_feature_mock.dart';
import 'package:apptrace_flutter/src/feature/settings/apptrace_feature_settings.dart';
import 'package:apptrace_flutter/src/feature/feed/apptrace_feature_feed.dart';

/// Full-featured 3-tab swipeable Inspector Hub (Feed, Mocks, Settings)
/// powered by Riverpod and organized by Clean Architecture feature modules.
///
/// Works seamlessly inside a host app's [ProviderScope] or standalone without
/// requiring any setup in the host app.
class AppTraceInspectorHub extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int initialTab;

  const AppTraceInspectorHub({
    super.key,
    this.title = 'AppTrace',
    this.subtitle,
    this.initialTab = 0,
  });

  /// Convenience helper to push [AppTraceInspectorHub] onto the nearest [Navigator].
  static Future<void> open(
    BuildContext context, {
    String title = 'AppTrace',
    String? subtitle,
    int initialTab = 0,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AppTraceInspectorHub(
          title: title,
          subtitle: subtitle,
          initialTab: initialTab,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: _InspectorHubBody(
        title: title,
        subtitle: subtitle,
        initialTab: initialTab,
      ),
    );
  }
}

class _InspectorHubBody extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final int initialTab;

  const _InspectorHubBody({
    required this.title,
    this.subtitle,
    required this.initialTab,
  });

  @override
  ConsumerState<_InspectorHubBody> createState() => _InspectorHubBodyState();
}

class _InspectorHubBodyState extends ConsumerState<_InspectorHubBody> {
  late int _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 3);
  }

  void _switchTab(int index) {
    if (index == _activeTab) return;
    setState(() => _activeTab = index);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appTraceSettingsProvider);
    final isPaused = ref.watch(appTracePausedProvider);
    final logs =
        ref.watch(networkLogsProvider).valueOrNull ??
        ref.watch(networkLogRepositoryProvider).logs;
    final events =
        ref.watch(traceEventsProvider).valueOrNull ??
        ref.watch(traceEventRepositoryProvider).events;
    final mocks =
        ref.watch(mockRulesProvider).valueOrNull ??
        ref.watch(mockRuleRepositoryProvider).rules;
    final dbTables =
        ref.watch(localDbTablesProvider).valueOrNull ??
        ref.watch(localDbRepositoryProvider).tables;

    final palette = AppTracePalette.of(
      context,
      overrideMode: settings.themeMode,
    );
    final s = AppTraceStrings.of(settings.language);

    final mediaPadding = MediaQuery.paddingOf(context);
    final headerHeight = mediaPadding.top + 64;
    final bottomNavHeight = mediaPadding.bottom + 64;
    final tabPadding = EdgeInsets.fromLTRB(
      AppTraceTokens.gutterLg,
      headerHeight + AppTraceTokens.gutterLg,
      AppTraceTokens.gutterLg,
      bottomNavHeight + AppTraceTokens.gutterLg,
    );

    return Theme(
      data: ThemeData(
        brightness: palette.brightness,
        scaffoldBackgroundColor: palette.background,
        colorScheme: ColorScheme(
          brightness: palette.brightness,
          primary: palette.primary,
          onPrimary: palette.onPrimary,
          secondary: palette.primary,
          onSecondary: palette.onPrimary,
          error: palette.error,
          onError: palette.onPrimary,
          surface: palette.surface,
          onSurface: palette.onSurface,
        ),
      ),
      child: AppTraceEdgeToEdge(
        palette: palette,
        child: Scaffold(
          backgroundColor: palette.background,
          extendBody: true,
          extendBodyBehindAppBar: true,
          body: Stack(
            children: [
              IndexedStack(
                index: _activeTab,
                children: [
                  AppTraceFeedTab(
                    palette: palette,
                    settings: settings,
                    logs: logs,
                    events: events,
                    padding: tabPadding,
                    onOpenSettings: () => _switchTab(3),
                    onDeleteItems: (logIds, eventIds) {
                      ref.read(inspectorNotifierProvider.notifier).dispatch(
                        DeleteFeedItems(logIds: logIds, eventIds: eventIds),
                      );
                    },
                  ),
                  AppTraceMocksTab(
                    palette: palette,
                    rules: mocks,
                    padding: tabPadding,
                    strings: s,
                  ),
                  AppTraceDatabaseTab(
                    palette: palette,
                    tables: dbTables,
                    padding: tabPadding,
                    strings: s,
                    initialTabIndex: ref.read(inspectorNotifierProvider).activeDbTab,
                    onTabChanged: (index) {
                      ref
                          .read(inspectorNotifierProvider.notifier)
                          .dispatch(SelectDbTab(index));
                    },
                  ),
                  AppTraceSettingsTab(
                    palette: palette,
                    settings: settings,
                    padding: tabPadding,
                  ),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _buildAppBar(palette, isPaused, logs, events, s),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildBottomNav(palette, mediaPadding.bottom, s),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(
    AppTracePalette p,
    bool isPaused,
    List<NetworkLog> logs,
    List<TraceEvent> events,
    AppTraceStrings s,
  ) {
    final isLive = ref.watch(appTraceProvider).config.enabled && !isPaused;
    final detectedDomain = logs
        .map((l) => l.host)
        .firstWhere((h) => h.isNotEmpty, orElse: () => '');
    final configuredDomains = ref.watch(appTraceProvider).config.appDomains;
    final domainText = (widget.subtitle != null && widget.subtitle!.isNotEmpty)
        ? widget.subtitle!
        : configuredDomains.isNotEmpty
        ? configuredDomains.join(', ')
        : detectedDomain;

    // Match `code copy 10.html` Chucker-style solid primary bar in Light mode
    // and dark surface bar in Dark mode.
    final barBg = p.isDark ? p.surface : p.primary;
    final barFg = p.isDark ? p.onSurface : p.onPrimary;
    final barSubFg = p.isDark
        ? p.onSurfaceVariant
        : p.onPrimary.withValues(alpha: 0.85);
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppTraceTokens.gutterLg,
        topInset + AppTraceTokens.gutterMd,
        AppTraceTokens.gutterSm,
        AppTraceTokens.gutterMd,
      ),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(
          bottom: BorderSide(
            color: p.isDark ? p.outlineVariant : Colors.transparent,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A6EFF), Color(0xFF004CCD)],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: p.isDark
                    ? p.outlineVariant
                    : Colors.white.withValues(alpha: 0.35),
              ),
            ),
            child: const Icon(
              Icons.monitor_heart_outlined,
              size: 19,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.title,
                        style: AppTraceTokens.titleLg(barFg).copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.isDark
                            ? (isLive ? p.successSoft : p.warningSoft)
                            : Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: p.isDark
                                  ? (isLive ? p.success : p.warning)
                                  : (isLive
                                        ? const Color(0xFF6EE7B7)
                                        : const Color(0xFFFCD34D)),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isLive ? s.live : s.paused,
                            style: AppTraceTokens.labelXs(
                              p.isDark
                                  ? (isLive ? p.success : p.warning)
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (domainText.isNotEmpty)
                  Text(
                    domainText,
                    style: AppTraceTokens.bodySm(barSubFg),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (_activeTab == 0) ...[
            IconButton(
              tooltip: s.exportSession,
              icon: Icon(
                Icons.share_rounded,
                color: barFg.withValues(
                  alpha: (logs.isNotEmpty || events.isNotEmpty) ? 1.0 : 0.4,
                ),
                size: 20,
              ),
              onPressed: (logs.isNotEmpty || events.isNotEmpty)
                  ? () => showAppTraceSessionExportSheet(
                      context,
                      palette: p,
                      logs: logs,
                      events: events,
                      appName: widget.title,
                    )
                  : null,
            ),
            IconButton(
              tooltip: isPaused ? s.resumeCapture : s.pauseCapture,
              icon: Icon(
                isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                color: isPaused && !p.isDark ? const Color(0xFFFCD34D) : barFg,
                size: 20,
              ),
              onPressed: () =>
                  ref.read(appTracePausedProvider.notifier).toggle(),
            ),
            IconButton(
              tooltip: s.clearFeed,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: barFg.withValues(
                  alpha: (logs.isNotEmpty || events.isNotEmpty) ? 1.0 : 0.4,
                ),
                size: 20,
              ),
              onPressed: (logs.isNotEmpty || events.isNotEmpty)
                  ? () async {
                      final confirmed = await showClearFeedConfirmSheet(
                        context,
                        palette: p,
                        logCount: logs.length,
                        eventCount: events.length,
                      );
                      if (confirmed == true) {
                        ref.read(clearInspectorDataUseCaseProvider)();
                      }
                    }
                  : null,
            ),
          ] else if (_activeTab == 2) ...[
            IconButton(
              tooltip: s.exportSession,
              icon: Icon(
                Icons.share_rounded,
                color: barFg.withValues(
                  alpha: (logs.isNotEmpty || events.isNotEmpty) ? 1.0 : 0.4,
                ),
                size: 20,
              ),
              onPressed: (logs.isNotEmpty || events.isNotEmpty)
                  ? () => showAppTraceSessionExportSheet(
                      context,
                      palette: p,
                      logs: logs,
                      events: events,
                      appName: widget.title,
                    )
                  : null,
            ),
          ] else if (_activeTab == 3) ...[
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                'v1.0.0',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: barFg,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomNav(
    AppTracePalette p,
    double bottomInset,
    AppTraceStrings s,
  ) {
    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.outlineVariant, width: 1)),
      ),
      child: Row(
        children: [
          _navItem(
            p,
            index: 0,
            icon: Icons.swap_vert_rounded,
            label: s.tabFeed,
          ),
          _navItem(
            p,
            index: 1,
            icon: Icons.science_rounded,
            label: s.tabMocks,
          ),
          _navItem(
            p,
            index: 2,
            icon: Icons.storage_rounded,
            label: s.tabDb,
          ),
          _navItem(
            p,
            index: 3,
            icon: Icons.tune_rounded,
            label: s.tabSettings,
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    AppTracePalette p, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final active = _activeTab == index;
    final fg = active ? p.primary : p.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: () => _switchTab(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 2,
              width: double.infinity,
              color: active ? p.primary : Colors.transparent,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
