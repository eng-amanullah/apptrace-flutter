import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../apptrace.dart';
import '../../../core/di/apptrace_providers.dart';
import '../../../domain/entities/inspector_settings.dart';
import '../../../domain/entities/network_log.dart';
import '../../../domain/entities/trace_event.dart';
import '../../../shared/theme/apptrace_theme.dart';
import '../../../shared/widgets/apptrace_components.dart';
import '../screens/action_detail_screen.dart';
import '../screens/inspector_hub_screen.dart';

/// Wraps your app root to display a draggable floating [AppTrace] launcher bubble.
///
/// Tapping the bubble opens a compact **in-place floating mini-inspector**
/// right on top of the current screen so you can inspect traffic without
/// navigating away, with one-tap **Expand** to the full [AppTraceInspectorHub].
class AppTraceOverlay extends StatelessWidget {
  final Widget child;
  final String title;
  final String? subtitle;
  final bool enabled;
  final GlobalKey<NavigatorState>? navigatorKey;

  const AppTraceOverlay({
    super.key,
    required this.child,
    this.title = 'AppTrace',
    this.subtitle,
    this.enabled = true,
    this.navigatorKey,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return ProviderScope(
      child: _OverlayBody(
        title: title,
        subtitle: subtitle,
        navigatorKey: navigatorKey,
        child: child,
      ),
    );
  }
}

class _OverlayBody extends ConsumerStatefulWidget {
  final Widget child;
  final String title;
  final String? subtitle;
  final GlobalKey<NavigatorState>? navigatorKey;

  const _OverlayBody({
    required this.child,
    required this.title,
    this.subtitle,
    this.navigatorKey,
  });

  @override
  ConsumerState<_OverlayBody> createState() => _OverlayBodyState();
}

class _OverlayBodyState extends ConsumerState<_OverlayBody> {
  Offset? _customOffset;
  final ValueNotifier<Rect?> _cardRect = ValueNotifier<Rect?>(null);
  bool _expanded = false;
  bool _hubOpen = false;

  @override
  void dispose() {
    _cardRect.dispose();
    super.dispose();
  }

  void _openFullHub() {
    if (_hubOpen) return;
    final navigator =
        widget.navigatorKey?.currentState ?? Navigator.maybeOf(context);
    if (navigator == null) {
      debugPrint(
        'AppTraceOverlay: No Navigator found. Pass `navigatorKey` to both '
        'MaterialApp and AppTraceOverlay when used inside MaterialApp.builder.',
      );
      return;
    }

    setState(() {
      _expanded = false;
      _hubOpen = true;
    });
    navigator
        .push<void>(
          MaterialPageRoute<void>(
            builder: (_) => AppTraceInspectorHub(
              title: widget.title,
              subtitle: widget.subtitle,
            ),
          ),
        )
        .whenComplete(() {
          if (mounted) {
            setState(() => _hubOpen = false);
          } else {
            _hubOpen = false;
          }
        });
  }

  void _openDetail(
    AppTracePalette palette, {
    NetworkLog? log,
    TraceEvent? event,
  }) {
    final navigator =
        widget.navigatorKey?.currentState ?? Navigator.maybeOf(context);
    if (navigator == null) return;
    setState(() {
      _expanded = false;
      _hubOpen = true;
    });

    final hubFuture = navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AppTraceInspectorHub(
          title: widget.title,
          subtitle: widget.subtitle,
        ),
      ),
    );
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => log != null
            ? AppTraceActionDetailScreen.network(log: log, palette: palette)
            : AppTraceActionDetailScreen.event(event: event!, palette: palette),
      ),
    );

    hubFuture.whenComplete(() {
      if (mounted) {
        setState(() => _hubOpen = false);
      } else {
        _hubOpen = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appTraceSettingsProvider);
    if (!settings.floatingBubbleEnabled || _hubOpen) return widget.child;

    final alerts = ref.watch(appTraceAlertCountProvider);
    final isPaused = ref.watch(appTracePausedProvider);
    final logs =
        ref.watch(networkLogsProvider).valueOrNull ??
        ref.watch(networkLogRepositoryProvider).logs;
    final events =
        ref.watch(traceEventsProvider).valueOrNull ??
        ref.watch(traceEventRepositoryProvider).events;
    final palette = AppTracePalette.of(
      context,
      overrideMode: settings.themeMode,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = MediaQuery.paddingOf(context);
        final defaultOffset = _defaultOffsetFor(
          settings.bubbleDockPosition,
          constraints.maxWidth,
          constraints.maxHeight,
          padding,
        );
        final offset = _customOffset ?? defaultOffset;

        final maxCardWidth = (constraints.maxWidth - 16).clamp(240.0, 640.0);
        final maxCardHeight =
            (constraints.maxHeight - padding.top - padding.bottom - 24).clamp(
              220.0,
              constraints.maxHeight,
            );
        final defaultCardWidth = (constraints.maxWidth - 24).clamp(
          240.0,
          maxCardWidth,
        );
        final defaultCardHeight = (constraints.maxHeight * 0.48).clamp(
          240.0,
          420.0,
        );
        final defaultCardRect = Rect.fromLTWH(
          (constraints.maxWidth - defaultCardWidth) / 2,
          (constraints.maxHeight - padding.bottom - 20 - defaultCardHeight)
              .clamp(
                padding.top + 8,
                (constraints.maxHeight - defaultCardHeight - padding.bottom - 8)
                    .clamp(padding.top + 8, double.infinity),
              ),
          defaultCardWidth,
          defaultCardHeight,
        );

        Rect clampRect(Rect rect) {
          final w = rect.width.clamp(240.0, maxCardWidth);
          final h = rect.height.clamp(200.0, maxCardHeight);
          final maxLeft = (constraints.maxWidth - w - 8).clamp(
            8.0,
            double.infinity,
          );
          final maxTop = (constraints.maxHeight - h - padding.bottom - 8).clamp(
            padding.top + 8,
            double.infinity,
          );
          return Rect.fromLTWH(
            rect.left.clamp(8.0, maxLeft),
            rect.top.clamp(padding.top + 8, maxTop),
            w,
            h,
          );
        }

        return Stack(
          children: [
            widget.child,
            if (_expanded)
              ValueListenableBuilder<Rect?>(
                valueListenable: _cardRect,
                builder: (context, stored, _) {
                  final rect = clampRect(stored ?? defaultCardRect);
                  return Positioned(
                    left: rect.left,
                    top: rect.top,
                    width: rect.width,
                    height: rect.height,
                    child: _MiniInspectorCard(
                      title: widget.title,
                      palette: palette,
                      isPaused: isPaused,
                      logs: logs,
                      events: events,
                      maxHeight: rect.height,
                      onDrag: (delta) {
                        final cur = clampRect(
                          _cardRect.value ?? defaultCardRect,
                        );
                        _cardRect.value = clampRect(cur.shift(delta));
                      },
                      onResize: (delta) {
                        final cur = clampRect(
                          _cardRect.value ?? defaultCardRect,
                        );
                        final nextW = (cur.width + delta.dx).clamp(
                          240.0,
                          maxCardWidth,
                        );
                        final nextH = (cur.height + delta.dy).clamp(
                          200.0,
                          maxCardHeight,
                        );
                        _cardRect.value = clampRect(
                          Rect.fromLTWH(cur.left, cur.top, nextW, nextH),
                        );
                      },
                      onClose: () => setState(() => _expanded = false),
                      onExpand: _openFullHub,
                      onTogglePause: () =>
                          ref.read(appTracePausedProvider.notifier).toggle(),
                      onClear: AppTrace.clearAll,
                      onTapLog: (log) => _openDetail(palette, log: log),
                      onTapEvent: (ev) => _openDetail(palette, event: ev),
                    ),
                  );
                },
              )
            else
              Positioned(
                left: offset.dx.clamp(
                  8.0,
                  (constraints.maxWidth - 110).clamp(8.0, double.infinity),
                ),
                top: offset.dy.clamp(
                  40.0,
                  (constraints.maxHeight - 60).clamp(40.0, double.infinity),
                ),
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      final base = _customOffset ?? defaultOffset;
                      _customOffset = base + details.delta;
                    });
                  },
                  onTap: () => setState(() => _expanded = true),
                  child: _BubblePill(
                    palette: palette,
                    alerts: alerts,
                    hasActiveMocks: (ref.watch(mockRulesProvider).valueOrNull ??
                            ref.watch(mockRuleRepositoryProvider).rules)
                        .any((r) => r.enabled),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Offset _defaultOffsetFor(
    BubbleDockPosition position,
    double width,
    double height,
    EdgeInsets padding,
  ) {
    switch (position) {
      case BubbleDockPosition.bottomLeft:
        return Offset(16, height - padding.bottom - 96);
      case BubbleDockPosition.rightEdge:
        return Offset(width - 122, height * 0.52);
      case BubbleDockPosition.bottomRight:
        return Offset(width - 122, height - padding.bottom - 96);
    }
  }
}

class _BubblePill extends StatelessWidget {
  final AppTracePalette palette;
  final int alerts;
  final bool hasActiveMocks;

  const _BubblePill({
    required this.palette,
    required this.alerts,
    this.hasActiveMocks = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = alerts == 1 ? '1 alert' : '$alerts alerts';
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        decoration: BoxDecoration(
          color: palette.primary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.onPrimary.withValues(alpha: 0.2)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bug_report, size: 17, color: palette.onPrimary),
            const SizedBox(width: 6),
            Text(
              alerts > 0 ? label : 'Inspect',
              style: AppTraceTokens.labelSm(palette.onPrimary),
            ),
            if (hasActiveMocks) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.warningSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'MOCK',
                  style: AppTraceTokens.labelXs(palette.warning),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniInspectorCard extends StatefulWidget {
  final String title;
  final AppTracePalette palette;
  final bool isPaused;
  final List<NetworkLog> logs;
  final List<TraceEvent> events;
  final double maxHeight;
  final ValueChanged<Offset> onDrag;
  final ValueChanged<Offset> onResize;
  final VoidCallback onClose;
  final VoidCallback onExpand;
  final VoidCallback onTogglePause;
  final VoidCallback onClear;
  final ValueChanged<NetworkLog> onTapLog;
  final ValueChanged<TraceEvent> onTapEvent;

  const _MiniInspectorCard({
    required this.title,
    required this.palette,
    required this.isPaused,
    required this.logs,
    required this.events,
    required this.maxHeight,
    required this.onDrag,
    required this.onResize,
    required this.onClose,
    required this.onExpand,
    required this.onTogglePause,
    required this.onClear,
    required this.onTapLog,
    required this.onTapEvent,
  });

  @override
  State<_MiniInspectorCard> createState() => _MiniInspectorCardState();
}

class _MiniInspectorCardState extends State<_MiniInspectorCard> {
  final ScrollController _scrollController = ScrollController();
  bool _atBottom = false;
  bool _canScroll = false;
  String? _expandedItemId;
  bool _showResponse = true;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollState);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollState());
  }

  @override
  void didUpdateWidget(covariant _MiniInspectorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollState());
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _scrollController.removeListener(_updateScrollState);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateScrollState() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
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
    if (!_scrollController.hasClients || !_canScroll) return;
    final target = _atBottom ? 0.0 : _scrollController.position.maxScrollExtent;
    _scrollController.animateTo(
      target,
      duration: AppTraceTokens.surfaceEnter,
      curve: Curves.easeOutCubic,
    );
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final items = <_MiniItem>[
      ...widget.logs.map(_MiniItem.log),
      ...widget.events.map(_MiniItem.event),
    ]..sort((a, b) => b.time.compareTo(a.time));

    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(AppTraceTokens.radiusXl),
      elevation: 12,
      shadowColor: const Color(0x40000000),
      child: Container(
        height: widget.maxHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusXl),
          border: Border.all(color: p.outlineVariant),
        ),
        child: Stack(
          children: [
            Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (details) => widget.onDrag(details.delta),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: p.outlineVariant)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.drag_indicator_rounded,
                          size: 16,
                          color: p.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 2),
                        Icon(Icons.troubleshoot, size: 18, color: p.primary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.title,
                            style: AppTraceTokens.titleMd(p.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isPaused
                                ? p.warningSoft
                                : p.successSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            widget.isPaused ? 'Paused' : 'Live',
                            style: AppTraceTokens.labelXs(
                              widget.isPaused ? p.warning : p.success,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (items.isNotEmpty)
                          _miniIconButton(
                            icon: _atBottom
                                ? Icons.keyboard_double_arrow_up_rounded
                                : Icons.keyboard_double_arrow_down_rounded,
                            color: _canScroll
                                ? p.onSurfaceVariant
                                : p.outlineVariant,
                            size: 18,
                            onTap: _canScroll ? _jumpScroll : null,
                          ),
                        _miniIconButton(
                          icon: widget.isPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          color: p.onSurfaceVariant,
                          size: 19,
                          onTap: widget.onTogglePause,
                        ),
                        _miniIconButton(
                          icon: Icons.delete_sweep_outlined,
                          color: p.onSurfaceVariant,
                          size: 18,
                          onTap: widget.onClear,
                        ),
                        _miniIconButton(
                          icon: Icons.open_in_full_rounded,
                          color: p.primary,
                          size: 17,
                          onTap: widget.onExpand,
                        ),
                        _miniIconButton(
                          icon: Icons.close_rounded,
                          color: p.onSurfaceVariant,
                          size: 19,
                          onTap: widget.onClose,
                        ),
                      ],
                    ),
                  ),
                ),
            if (items.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No traffic or events captured yet.',
                      style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _updateScrollState(),
                    );
                    return false;
                  },
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(10),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final id = item.id;
                      final isExpanded = _expandedItemId == id;

                      if (item.log != null) {
                        final log = item.log!;
                        final tone = _logTone(log);
                        final badge =
                            log.statusCode?.toString() ??
                            (log.error != null ? 'ERR' : '...');
                        final reqBody = log.formattedRequestBody;
                        final resBody = log.formattedResponseBody ?? log.error;

                        return _MiniRow(
                          palette: p,
                          itemNumber: index + 1,
                          tone: tone,
                        badge: badge,
                        title: '${log.method} ${log.path}',
                        trailing: AppTraceFormat.duration(log.durationMs),
                        expanded: isExpanded,
                        details: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Segmented Request / Response mini tab switcher
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: p.surface.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(
                                  AppTraceTokens.radiusSm,
                                ),
                                border: Border.all(color: p.outlineVariant),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _miniSegmentTab(
                                      p,
                                      label: 'Request',
                                      active: !_showResponse,
                                      onTap: () =>
                                          setState(() => _showResponse = false),
                                    ),
                                  ),
                                  Expanded(
                                    child: _miniSegmentTab(
                                      p,
                                      label: 'Response',
                                      active: _showResponse,
                                      onTap: () =>
                                          setState(() => _showResponse = true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (!_showResponse) ...[
                              Text(
                                log.url,
                                style: AppTraceTokens.monoSm(
                                  p.onSurfaceVariant,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Headers: ${log.requestHeaders.length} · Size: ${AppTraceFormat.bytes(log.requestSize)}',
                                style: AppTraceTokens.labelXs(
                                  p.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _miniCodeBox(
                                p,
                                (reqBody != null && reqBody.isNotEmpty)
                                    ? reqBody
                                    : '[No request body]',
                              ),
                            ] else ...[
                              Text(
                                'Status: ${log.statusCode ?? (log.error != null ? 'ERR' : 'PENDING')}'
                                ' · Size: ${AppTraceFormat.bytes(log.responseSize)}'
                                '${log.isMocked ? ' · MOCKED' : ''}',
                                style: AppTraceTokens.labelXs(
                                  p.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _miniCodeBox(
                                p,
                                (resBody != null && resBody.isNotEmpty)
                                    ? resBody
                                    : '[No response body]',
                              ),
                            ],
                          ],
                        ),
                        onToggle: () {
                          setState(() {
                            if (isExpanded) {
                              _expandedItemId = null;
                            } else {
                              _expandedItemId = id;
                              _showResponse = true;
                            }
                          });
                        },
                        onOpenDetails: () => widget.onTapLog(log),
                        onCopy: () {
                          final text = _showResponse
                              ? (resBody ?? '')
                              : (reqBody ?? log.url);
                          _copy(text);
                        },
                        copied: _copied,
                      );
                    }

                    final ev = item.event!;
                    final tone = ev.type == TraceEventType.crash
                        ? AppTraceTone.error
                        : ev.type == TraceEventType.anr
                        ? AppTraceTone.warning
                        : AppTraceTone.info;
                    final preview = ev.stackTrace ?? ev.formattedDetails;

                    return _MiniRow(
                      palette: p,
                      itemNumber: index + 1,
                      tone: tone,
                      badge: ev.badgeLabel,
                      title: ev.title,
                      trailing: AppTraceFormat.time(ev.timestamp),
                      expanded: isExpanded,
                      details: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (ev.subtitle.isNotEmpty)
                            Text(
                              ev.subtitle,
                              style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (ev.blockedMs != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Blocked: ${ev.blockedMs} ms',
                              style: AppTraceTokens.labelXs(p.warning),
                            ),
                          ],
                          if (preview != null && preview.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: p.surface.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(
                                  AppTraceTokens.radiusSm,
                                ),
                                border: Border.all(color: p.outlineVariant),
                              ),
                              child: Text(
                                preview,
                                style: AppTraceTokens.monoSm(p.onSurface),
                                maxLines: 5,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      onToggle: () {
                        setState(() {
                          _expandedItemId = isExpanded ? null : id;
                        });
                      },
                      onOpenDetails: () => widget.onTapEvent(ev),
                      onCopy: () => _copy(preview ?? ev.title),
                      copied: _copied,
                    );
                  },
                ),
                ),
              ),
              ],
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (details) => widget.onResize(details.delta),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.south_east_rounded,
                        size: 16,
                        color: p.onSurfaceVariant.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniSegmentTab(
    AppTracePalette p, {
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm - 2),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? p.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm - 2),
        ),
        child: Text(
          label,
          style: AppTraceTokens.labelXs(
            active ? p.onPrimary : p.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _miniCodeBox(AppTracePalette p, String content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
        border: Border.all(color: p.outlineVariant),
      ),
      child: Text(
        content,
        style: AppTraceTokens.monoSm(p.onSurface),
        maxLines: 5,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _miniIconButton({
    required IconData icon,
    required Color color,
    required double size,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Icon(icon, size: size, color: color),
      ),
    );
  }

  AppTraceTone _logTone(NetworkLog log) {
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

class _MiniItem {
  final NetworkLog? log;
  final TraceEvent? event;

  const _MiniItem.log(NetworkLog this.log) : event = null;
  const _MiniItem.event(TraceEvent this.event) : log = null;

  String get id => log != null ? 'log_${log!.id}' : 'ev_${event!.id}';
  DateTime get time => log?.requestTime ?? event!.timestamp;
}

class _MiniRow extends StatelessWidget {
  final AppTracePalette palette;
  final int itemNumber;
  final AppTraceTone tone;
  final String badge;
  final String title;
  final String trailing;
  final bool expanded;
  final Widget details;
  final VoidCallback onToggle;
  final VoidCallback onOpenDetails;
  final VoidCallback? onCopy;
  final bool copied;

  const _MiniRow({
    required this.palette,
    required this.itemNumber,
    required this.tone,
    required this.badge,
    required this.title,
    required this.trailing,
    required this.expanded,
    required this.details,
    required this.onToggle,
    required this.onOpenDetails,
    this.onCopy,
    this.copied = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tintBorder = p.toneFg(tone).withValues(alpha: p.isDark ? 0.4 : 0.28);

    return Material(
      color: p.toneBg(tone),
      borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
            border: Border.all(
              color: expanded
                  ? p.toneFg(tone).withValues(alpha: 0.6)
                  : tintBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 22,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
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
                  const SizedBox(width: 6),
                  AppTraceToneBadge(label: badge, tone: tone, palette: p),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTraceTokens.monoSm(p.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    trailing,
                    style: AppTraceTokens.labelXs(p.onSurfaceVariant),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: p.onSurfaceVariant,
                  ),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 8),
                Divider(height: 1, color: tintBorder),
                const SizedBox(height: 8),
                details,
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onCopy != null) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(
                          AppTraceTokens.radiusSm,
                        ),
                        onTap: onCopy,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.surface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(
                              AppTraceTokens.radiusSm,
                            ),
                            border: Border.all(
                              color: copied ? p.success : p.outlineVariant,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                copied ? Icons.check : Icons.copy,
                                size: 13,
                                color: copied ? p.success : p.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                copied ? 'Copied!' : 'Copy',
                                style: AppTraceTokens.labelXs(
                                  copied ? p.success : p.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    InkWell(
                      borderRadius: BorderRadius.circular(
                        AppTraceTokens.radiusSm,
                      ),
                      onTap: onOpenDetails,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.primary,
                          borderRadius: BorderRadius.circular(
                            AppTraceTokens.radiusSm,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Full Details',
                              style: AppTraceTokens.labelXs(p.onPrimary),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: p.onPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
