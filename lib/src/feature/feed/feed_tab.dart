import 'package:flutter/material.dart';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

import 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';

import 'package:apptrace_flutter/src/feature/detail/apptrace_feature_detail.dart';

enum _FeedFilter { all, http, crash, anr, event }

class _FeedPageSpec {
  final _FeedFilter filter;
  final String method;

  const _FeedPageSpec(this.filter, [this.method = 'ALL']);
}

class _UnifiedFeedItem {
  final NetworkLog? log;
  final TraceEvent? event;

  const _UnifiedFeedItem.network(NetworkLog this.log) : event = null;
  const _UnifiedFeedItem.event(TraceEvent this.event) : log = null;

  DateTime get sortTime => log?.requestTime ?? event!.timestamp;
}

/// Tab 0: Unified Live Activity Feed showing HTTP calls, crashes, ANRs, and events.
class AppTraceFeedTab extends StatefulWidget {
  final AppTracePalette palette;
  final AppTraceSettings settings;
  final List<NetworkLog> logs;
  final List<TraceEvent> events;
  final VoidCallback onOpenSettings;
  final void Function(Set<String> logIds, Set<String> eventIds)? onDeleteItems;
  final EdgeInsetsGeometry? padding;

  const AppTraceFeedTab({
    super.key,
    required this.palette,
    required this.settings,
    required this.logs,
    required this.events,
    required this.onOpenSettings,
    this.onDeleteItems,
    this.padding,
  });

  @override
  State<AppTraceFeedTab> createState() => _AppTraceFeedTabState();
}

class _AppTraceFeedTabState extends State<AppTraceFeedTab> {
  static const List<String> _httpMethods = [
    'ALL',
    'GET',
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
  ];

  static const List<_FeedPageSpec> _pages = [
    _FeedPageSpec(_FeedFilter.all),
    _FeedPageSpec(_FeedFilter.http, 'ALL'),
    _FeedPageSpec(_FeedFilter.http, 'GET'),
    _FeedPageSpec(_FeedFilter.http, 'POST'),
    _FeedPageSpec(_FeedFilter.http, 'PUT'),
    _FeedPageSpec(_FeedFilter.http, 'PATCH'),
    _FeedPageSpec(_FeedFilter.http, 'DELETE'),
    _FeedPageSpec(_FeedFilter.crash),
    _FeedPageSpec(_FeedFilter.anr),
    _FeedPageSpec(_FeedFilter.event),
  ];

  final TextEditingController _searchController = TextEditingController();
  final PageController _filterPageController = PageController();
  final List<ScrollController> _scrollControllers = List.generate(
    _pages.length,
    (_) => ScrollController(),
  );
  final Map<_FeedFilter, GlobalKey> _chipKeys = {
    for (final f in _FeedFilter.values) f: GlobalKey(),
  };
  final Map<String, GlobalKey> _methodChipKeys = {
    for (final m in _httpMethods) m: GlobalKey(),
  };

  int _activePageIndex = 0;
  String _searchQuery = '';
  bool _atBottom = false;
  bool _canScroll = false;
  Set<String> _selectedKeys = {};

  bool get _inSelectionMode => _selectedKeys.isNotEmpty;

  String _keyForLog(NetworkLog log) => 'log_${log.id}';
  String _keyForEvent(TraceEvent event) => 'ev_${event.id}';

  void _toggleSelection(String key) {
    setState(() {
      final next = Set<String>.from(_selectedKeys);
      if (!next.add(key)) next.remove(key);
      _selectedKeys = next;
    });
  }

  Future<void> _confirmDeleteSelected(AppTracePalette p) async {
    final count = _selectedKeys.length;
    if (count == 0) return;
    final confirmed = await showDeleteConfirmBottomSheet(
      context,
      title: 'Delete $count ${count == 1 ? 'item' : 'items'}?',
      message:
          'This will permanently remove the selected activity ${count == 1 ? 'entry' : 'entries'}.',
      palette: p,
    );
    if (confirmed == true && mounted) {
      final logIds = _selectedKeys
          .where((k) => k.startsWith('log_'))
          .map((k) => k.substring(4))
          .toSet();
      final eventIds = _selectedKeys
          .where((k) => k.startsWith('ev_'))
          .map((k) => k.substring(3))
          .toSet();
      widget.onDeleteItems?.call(logIds, eventIds);
      setState(() => _selectedKeys = {});
    }
  }

  _FeedFilter get _activeFilter => _pages[_activePageIndex].filter;
  String get _activeHttpMethod => _pages[_activePageIndex].method;

  @override
  void initState() {
    super.initState();
    for (final c in _scrollControllers) {
      c.addListener(_updateScrollState);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollState());
  }

  @override
  void didUpdateWidget(covariant AppTraceFeedTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedKeys.isNotEmpty) {
      final validKeys = <String>{
        for (final log in widget.logs) _keyForLog(log),
        for (final event in widget.events) _keyForEvent(event),
      };
      final pruned = _selectedKeys.intersection(validKeys);
      if (pruned.length != _selectedKeys.length) {
        _selectedKeys = pruned;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollState());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _filterPageController.dispose();
    for (final c in _scrollControllers) {
      c.removeListener(_updateScrollState);
      c.dispose();
    }
    super.dispose();
  }

  void _updateScrollState() {
    if (!mounted) return;
    final controller = _scrollControllers[_activePageIndex];
    if (!controller.hasClients) {
      if (_canScroll || _atBottom) {
        setState(() {
          _canScroll = false;
          _atBottom = false;
        });
      }
      return;
    }
    final pos = controller.position;
    final canScroll = pos.maxScrollExtent > 4;
    final atBottom = canScroll && pos.pixels >= pos.maxScrollExtent - 16;
    if (canScroll != _canScroll || atBottom != _atBottom) {
      setState(() {
        _canScroll = canScroll;
        _atBottom = atBottom;
      });
    }
  }

  void _jumpScroll() {
    final controller = _scrollControllers[_activePageIndex];
    if (!controller.hasClients || !_canScroll) return;
    final target = _atBottom ? 0.0 : controller.position.maxScrollExtent;
    controller.animateTo(
      target,
      duration: AppTraceTokens.surfaceEnter,
      curve: Curves.easeOutCubic,
    );
  }

  void _ensureChipVisible(_FeedFilter filter) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chipKeys[filter]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: AppTraceTokens.surfaceEnter,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _ensureMethodChipVisible(String method) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _methodChipKeys[method]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: AppTraceTokens.surfaceEnter,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  int _pageIndexFor(_FeedFilter filter, [String method = 'ALL']) {
    final idx = _pages.indexWhere(
      (p) =>
          p.filter == filter &&
          (filter != _FeedFilter.http || p.method == method),
    );
    return idx >= 0 ? idx : 0;
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _pages.length) return;
    final spec = _pages[index];
    if (index == _activePageIndex) {
      _ensureChipVisible(spec.filter);
      if (spec.filter == _FeedFilter.http) {
        _ensureMethodChipVisible(spec.method);
      }
      return;
    }
    setState(() => _activePageIndex = index);
    _ensureChipVisible(spec.filter);
    if (spec.filter == _FeedFilter.http) {
      _ensureMethodChipVisible(spec.method);
    }
    _filterPageController.animateToPage(
      index,
      duration: AppTraceTokens.surfaceEnter,
      curve: Curves.easeOutCubic,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollState());
  }

  void _selectFilter(_FeedFilter filter) {
    _goToPage(_pageIndexFor(filter));
  }

  List<_UnifiedFeedItem> _filterItems(
    List<_UnifiedFeedItem> unified,
    _FeedPageSpec spec,
    String query,
  ) {
    return unified
        .where((item) {
          if (item.log != null) {
            final log = item.log!;
            if (spec.filter != _FeedFilter.all &&
                spec.filter != _FeedFilter.http) {
              return false;
            }
            if (spec.filter == _FeedFilter.http &&
                spec.method != 'ALL' &&
                log.method.toUpperCase() != spec.method) {
              return false;
            }
            if (query.isEmpty) return true;
            return log.url.toLowerCase().contains(query) ||
                log.method.toLowerCase().contains(query) ||
                (log.statusCode?.toString().contains(query) ?? false) ||
                (log.error?.toLowerCase().contains(query) ?? false);
          } else {
            final ev = item.event!;
            final typeMatches =
                spec.filter == _FeedFilter.all ||
                (spec.filter == _FeedFilter.crash &&
                    ev.type == TraceEventType.crash) ||
                (spec.filter == _FeedFilter.anr &&
                    ev.type == TraceEventType.anr) ||
                (spec.filter == _FeedFilter.event &&
                    ev.type == TraceEventType.event);
            if (!typeMatches) return false;
            if (query.isEmpty) return true;
            return ev.title.toLowerCase().contains(query) ||
                ev.subtitle.toLowerCase().contains(query) ||
                ev.badgeLabel.toLowerCase().contains(query);
          }
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final settings = widget.settings;
    final s = AppTraceStrings.of(settings.language);
    final logs = widget.logs;
    final events = widget.events;

    final crashCount = events
        .where((e) => e.type == TraceEventType.crash)
        .length;
    final anrCount = events.where((e) => e.type == TraceEventType.anr).length;
    final eventCount = events
        .where((e) => e.type == TraceEventType.event)
        .length;
    final totalCount = logs.length + events.length;

    final unified = <_UnifiedFeedItem>[
      ...logs.map(_UnifiedFeedItem.network),
      ...events.map(_UnifiedFeedItem.event),
    ]..sort((a, b) => b.sortTime.compareTo(a.sortTime));

    final query = _searchQuery.trim().toLowerCase();
    final resolvedPadding =
        (widget.padding ?? const EdgeInsets.all(AppTraceTokens.gutterLg))
            .resolve(Directionality.of(context));
    // Start NestedScrollView below the blurred top app bar so the pinned
    // filter chip header stops right underneath the app bar instead of behind it.
    final topBarHeight = (resolvedPadding.top - AppTraceTokens.gutterLg).clamp(
      0.0,
      double.infinity,
    );

    return PopScope(
      canPop: !_inSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _inSelectionMode) {
          setState(() => _selectedKeys = {});
        }
      },
      child: Padding(
        padding: EdgeInsets.only(top: topBarHeight),
        child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          // Sticky pinned filter chips + optional HTTP method bar + search bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyFilterHeaderDelegate(
              height: _activeFilter == _FeedFilter.http ? 166 : 126,
              backgroundColor: p.background,
              borderColor: innerBoxIsScrolled
                  ? p.outlineVariant
                  : Colors.transparent,
              padding: EdgeInsets.fromLTRB(
                resolvedPadding.left,
                10,
                resolvedPadding.right,
                12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip(
                          p,
                          _FeedFilter.all,
                          '${s.filterAll} ($totalCount)',
                        ),
                        const SizedBox(width: 10),
                        _filterChip(
                          p,
                          _FeedFilter.http,
                          '${s.filterHttp} (${logs.length})',
                        ),
                        const SizedBox(width: 10),
                        _filterChip(
                          p,
                          _FeedFilter.crash,
                          '${s.filterCrashes} ($crashCount)',
                        ),
                        const SizedBox(width: 10),
                        _filterChip(
                          p,
                          _FeedFilter.anr,
                          '${s.filterAnr} ($anrCount)',
                        ),
                        const SizedBox(width: 10),
                        _filterChip(
                          p,
                          _FeedFilter.event,
                          '${s.filterEvents} ($eventCount)',
                        ),
                      ],
                    ),
                  ),
                  if (_activeFilter == _FeedFilter.http) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < _httpMethods.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            _methodFilterChip(p, _httpMethods[i], logs),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _buildSearchField(p, s)),
                      const SizedBox(width: 8),
                      _jumpButton(
                        p,
                        icon: _atBottom
                            ? Icons.keyboard_double_arrow_up_rounded
                            : Icons.keyboard_double_arrow_down_rounded,
                        tooltip: _atBottom ? 'First item' : 'Last item',
                        onTap: _canScroll ? _jumpScroll : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        body: PageView.builder(
          controller: _filterPageController,
          itemCount: _pages.length,
          onPageChanged: (index) {
            final spec = _pages[index];
            setState(() => _activePageIndex = index);
            _ensureChipVisible(spec.filter);
            if (spec.filter == _FeedFilter.http) {
              _ensureMethodChipVisible(spec.method);
            }
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _updateScrollState(),
            );
          },
          itemBuilder: (context, index) => _buildFilterPage(
            p,
            s,
            settings,
            index,
            _filterItems(unified, _pages[index], query),
            totalCount,
            resolvedPadding,
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildSearchField(AppTracePalette p, AppTraceStrings s) {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _searchQuery = v),
      style: AppTraceTokens.bodyMd(p.onSurface),
      decoration: InputDecoration(
        hintText: s.searchFeedHint,
        hintStyle: AppTraceTokens.bodyMd(p.onSurfaceVariant),
        prefixIcon: Icon(Icons.search, size: 20, color: p.onSurfaceVariant),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                icon: Icon(Icons.close, size: 18, color: p.onSurfaceVariant),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
        filled: true,
        fillColor: p.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
          borderSide: BorderSide(color: p.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
          borderSide: BorderSide(color: p.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
          borderSide: BorderSide(color: p.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _jumpButton(
    AppTracePalette p, {
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? p.surface : p.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
              border: Border.all(
                color: enabled
                    ? p.outlineVariant
                    : p.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Icon(
              icon,
              size: 19,
              color: enabled
                  ? p.onSurfaceVariant
                  : p.onSurfaceVariant.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPage(
    AppTracePalette p,
    AppTraceStrings s,
    AppTraceSettings settings,
    int pageIndex,
    List<_UnifiedFeedItem> filtered,
    int totalCount,
    EdgeInsets resolvedPadding,
  ) {
    final gap = settings.compactDensity
        ? AppTraceTokens.gutterXs + 2
        : AppTraceTokens.gutterSm;

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _updateScrollState(),
        );
        return false;
      },
      child: ListView.builder(
        controller: _scrollControllers[pageIndex],
        primary: false,
        padding: EdgeInsets.fromLTRB(
          resolvedPadding.left,
          AppTraceTokens.gutterSm,
          resolvedPadding.right,
          resolvedPadding.bottom,
        ),
        itemCount: filtered.isEmpty ? 1 : filtered.length,
        itemBuilder: (context, index) {
          if (filtered.isEmpty) {
            return CommonEmptyState(
              icon: Icons.swap_vert_rounded,
              title: s.noMatchingActions,
              subtitle: _searchQuery.isNotEmpty
                  ? 'Try clearing your search or switching tabs.'
                  : 'Trigger an API call, event, crash, or ANR to see it here.',
              palette: p,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            );
          }
          final item = filtered[index];
          final selectionBar = (index == 0 && _inSelectionMode)
              ? _buildSelectionBar(p, filtered)
              : null;
          final card = item.log != null
              ? _buildNetworkCard(
                  p,
                  item.log!,
                  index + 1,
                  settings.compactDensity,
                  totalCount,
                )
              : _buildEventCard(
                  p,
                  item.event!,
                  index + 1,
                  settings.compactDensity,
                  totalCount,
                );
          return Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: selectionBar == null
                ? card
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [selectionBar, const SizedBox(height: 8), card],
                  ),
          );
        },
      ),
    );
  }

  Widget _methodFilterChip(
    AppTracePalette p,
    String method,
    List<NetworkLog> logs,
  ) {
    final active = _activeHttpMethod == method;
    final count = method == 'ALL'
        ? logs.length
        : logs.where((l) => l.method.toUpperCase() == method).length;
    final label = method == 'ALL' ? 'All ($count)' : '$method ($count)';
    final color = _methodChipColor(p, method);

    return Material(
      key: _methodChipKeys[method],
      color: active
          ? color.withValues(alpha: p.isDark ? 0.25 : 0.14)
          : p.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _goToPage(_pageIndexFor(_FeedFilter.http, method)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? color : p.outlineVariant,
              width: active ? 1.3 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: AppTraceTokens.labelXs(
              active ? color : p.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Color _methodChipColor(AppTracePalette p, String method) {
    switch (method) {
      case 'GET':
        return p.info;
      case 'POST':
        return p.success;
      case 'PUT':
      case 'PATCH':
        return p.warning;
      case 'DELETE':
        return p.error;
      default:
        return p.primary;
    }
  }

  Widget _filterChip(AppTracePalette p, _FeedFilter filter, String label) {
    final active = _activeFilter == filter;
    return Material(
      key: _chipKeys[filter],
      color: active ? p.primary : p.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _selectFilter(filter),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: active ? null : Border.all(color: p.outlineVariant),
          ),
          child: Text(
            label,
            style: AppTraceTokens.labelSm(
              active ? p.onPrimary : p.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionBar(AppTracePalette p, List<_UnifiedFeedItem> items) {
    final allKeys = <String>{
      for (final item in items)
        if (item.log != null) _keyForLog(item.log!) else _keyForEvent(item.event!),
    };
    final allSelected =
        allKeys.isNotEmpty && _selectedKeys.containsAll(allKeys);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: p.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_selectedKeys.length} selected',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.primary,
            ),
          ),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  setState(() => _selectedKeys = allSelected ? {} : allKeys);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  allSelected ? 'Clear' : 'All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: allSelected ? p.onSurfaceVariant : p.primary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _confirmDeleteSelected(p),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Delete',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkCard(
    AppTracePalette p,
    NetworkLog log,
    int itemNumber,
    bool compact,
    int feedCount,
  ) {
    final tone = _networkTone(log);
    final itemKey = _keyForLog(log);
    final isSelected = _selectedKeys.contains(itemKey);
    final badge =
        log.statusCode?.toString() ?? (log.error != null ? 'ERR' : '...');
    final subtitleParts = <String>[
      if (log.host.isNotEmpty) log.host,
      if (log.isMocked) 'Mocked',
      if (log.error != null)
        log.error!
      else if (log.statusMessage != null && log.statusMessage!.isNotEmpty)
        log.statusMessage!,
    ];
    final meta =
        '${AppTraceFormat.duration(log.durationMs)} · ${AppTraceFormat.bytes(log.responseSize ?? log.requestSize)}';

    return _TimelineCard(
      palette: p,
      itemNumber: itemNumber,
      compact: compact,
      badge: badge,
      tone: tone,
      secondaryLabel: log.method,
      title:
          log.path + ((log.uri?.hasQuery ?? false) ? '?${log.uri!.query}' : ''),
      subtitle: subtitleParts.join(' · '),
      meta: meta,
      timestamp: AppTraceFormat.time(log.requestTime),
      isSelected: isSelected,
      onLongPress: () => _toggleSelection(itemKey),
      onTap: () {
        if (_inSelectionMode) {
          _toggleSelection(itemKey);
        } else {
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => AppTraceActionDetailScreen.network(
                log: log,
                palette: p,
                feedCount: feedCount,
              ),
            ),
          );
        }
      },
    );
  }

  Widget _buildEventCard(
    AppTracePalette p,
    TraceEvent event,
    int itemNumber,
    bool compact,
    int feedCount,
  ) {
    final tone = event.type == TraceEventType.crash
        ? AppTraceTone.error
        : event.type == TraceEventType.anr
        ? AppTraceTone.warning
        : AppTraceTone.info;
    final itemKey = _keyForEvent(event);
    final isSelected = _selectedKeys.contains(itemKey);

    return _TimelineCard(
      palette: p,
      itemNumber: itemNumber,
      compact: compact,
      badge: event.badgeLabel,
      tone: tone,
      secondaryLabel: event.secondaryLabel,
      title: event.title,
      subtitle: event.subtitle,
      isSelected: isSelected,
      onLongPress: () => _toggleSelection(itemKey),
      meta: event.meta,
      timestamp: AppTraceFormat.time(event.timestamp),
      onTap: () {
        if (_inSelectionMode) {
          _toggleSelection(itemKey);
        } else {
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => AppTraceActionDetailScreen.event(
                event: event,
                palette: p,
                feedCount: feedCount,
              ),
            ),
          );
        }
      },
    );
  }

  AppTraceTone _networkTone(NetworkLog log) {
    if (log.error != null ||
        (log.statusCode != null && log.statusCode! >= 500)) {
      return AppTraceTone.error;
    }
    if (log.statusCode != null && log.statusCode! >= 400) {
      return AppTraceTone.warning;
    }
    if (log.statusCode != null &&
        log.statusCode! >= 200 &&
        log.statusCode! < 300) {
      return AppTraceTone.success;
    }
    return AppTraceTone.info;
  }
}

class _TimelineCard extends StatelessWidget {
  final AppTracePalette palette;
  final int itemNumber;
  final bool compact;
  final String badge;
  final AppTraceTone tone;
  final String secondaryLabel;
  final String title;
  final String subtitle;
  final String meta;
  final String timestamp;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _TimelineCard({
    required this.palette,
    required this.itemNumber,
    required this.compact,
    required this.badge,
    required this.tone,
    required this.secondaryLabel,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.timestamp,
    required this.onTap,
    this.isSelected = false,
    this.onLongPress,
  });

  static bool _isHttpMethod(String value) {
    switch (value.toUpperCase()) {
      case 'GET':
      case 'POST':
      case 'PUT':
      case 'PATCH':
      case 'DELETE':
      case 'HEAD':
      case 'OPTIONS':
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tintBg = isSelected
        ? p.primary.withValues(alpha: p.isDark ? 0.24 : 0.12)
        : p.toneBg(tone);
    final tintBorder = isSelected
        ? p.primary
        : p.toneFg(tone).withValues(alpha: p.isDark ? 0.35 : 0.25);

    return Material(
      color: tintBg,
      borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        child: Container(
          padding: EdgeInsets.all(compact ? 9 : AppTraceTokens.gutterMd),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
            border: Border.all(color: tintBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 8),
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.toneFg(tone).withValues(alpha: p.isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: p.toneFg(tone).withValues(alpha: p.isDark ? 0.55 : 0.4),
                    ),
                  ),
                  child: Text(
                    '$itemNumber',
                    style: AppTraceTokens.labelXs(p.toneFg(tone)),
                  ),
                ),
              ),
              SizedBox(
                width: 60,
                child: Column(
                  children: [
                    AppTraceToneBadge(label: badge, tone: tone, palette: p),
                    const SizedBox(height: 5),
                    if (_isHttpMethod(secondaryLabel))
                      AppTraceMethodBadge(method: secondaryLabel, palette: p)
                    else
                      Text(
                        secondaryLabel,
                        style: AppTraceTokens.monoSm(p.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppTraceTokens.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTraceTokens.monoMd(p.onSurface),
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            meta,
                            style: AppTraceTokens.labelXs(p.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timestamp,
                          style: AppTraceTokens.monoSm(p.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: p.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StickyFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Color backgroundColor;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const _StickyFilterHeaderDelegate({
    required this.height,
    required this.backgroundColor,
    required this.borderColor,
    required this.padding,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: height,
      padding: padding,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyFilterHeaderDelegate oldDelegate) {
    return height != oldDelegate.height ||
        backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        child != oldDelegate.child;
  }
}
