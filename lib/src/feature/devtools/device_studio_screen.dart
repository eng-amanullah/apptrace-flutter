import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../apptrace.dart';
import '../../domain/entities/network_log.dart';
import '../../domain/entities/trace_event.dart';
import '../../shared/theme/apptrace_theme.dart';
import '../../shared/widgets/apptrace_components.dart';

/// On-device **Device Studio** screen matching AppTrace Android's optional
/// `Logcat`, `Profiler`, and `Memory Leaks` studio tools in pure Flutter.
class AppTraceDeviceStudioScreen extends StatefulWidget {
  final AppTracePalette palette;

  const AppTraceDeviceStudioScreen({super.key, required this.palette});

  /// Convenience helper to open Device Studio onto the nearest [Navigator].
  static Future<void> open(BuildContext context, AppTracePalette palette) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AppTraceDeviceStudioScreen(palette: palette),
      ),
    );
  }

  @override
  State<AppTraceDeviceStudioScreen> createState() =>
      _AppTraceDeviceStudioScreenState();
}

class _AppTraceDeviceStudioScreenState
    extends State<AppTraceDeviceStudioScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _searchController = TextEditingController();
  int _activeTab = 0;
  String _query = '';
  String _levelFilter = 'ALL';

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _activeTab = index);
    _pageController.animateToPage(
      index,
      duration: AppTraceTokens.surfaceEnter,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final logs = AppTrace.logs;
    final events = AppTrace.events;
    const tabs = ['Logs', 'Profiler', 'Leaks'];

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.onSurface,
        elevation: 0,
        title: Text(
          'Device Studio',
          style: AppTraceTokens.titleLg(p.onSurface),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => _selectTab(i),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _activeTab == i
                                ? p.primary
                                : p.outlineVariant.withValues(alpha: 0.4),
                            width: _activeTab == i ? 2.5 : 1,
                          ),
                        ),
                      ),
                      child: Text(
                        tabs[i],
                        style: AppTraceTokens.labelMd(
                          _activeTab == i ? p.primary : p.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _activeTab = index),
        children: [
          _buildLogsTab(p, logs, events),
          _buildProfilerTab(p, logs, events),
          _buildLeaksTab(p, events),
        ],
      ),
    );
  }

  Widget _buildLogsTab(
    AppTracePalette p,
    List<NetworkLog> logs,
    List<TraceEvent> events,
  ) {
    final entries = <({DateTime time, String level, String text})>[
      for (final l in logs)
        (
          time: l.requestTime,
          level: l.isError ? 'E' : 'I',
          text:
              '[${l.statusCode ?? (l.error != null ? 'ERR' : '...')}] '
              '${l.method} ${l.url} (${AppTraceFormat.duration(l.durationMs)})',
        ),
      for (final e in events)
        (
          time: e.timestamp,
          level: e.type == TraceEventType.crash
              ? 'E'
              : e.type == TraceEventType.anr
              ? 'W'
              : 'D',
          text: '[${e.badgeLabel}] ${e.title}'
              '${e.subtitle.isNotEmpty ? ' — ${e.subtitle}' : ''}',
        ),
    ]..sort((a, b) => b.time.compareTo(a.time));

    final q = _query.trim().toLowerCase();
    final filtered = entries
        .where((e) {
          if (_levelFilter != 'ALL' && e.level != _levelFilter) return false;
          if (q.isEmpty) return true;
          return e.text.toLowerCase().contains(q);
        })
        .toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  for (final lvl in const ['ALL', 'D', 'I', 'W', 'E']) ...[
                    if (lvl != 'ALL') const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _levelFilter = lvl),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _levelFilter == lvl ? p.primary : p.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: _levelFilter == lvl
                              ? null
                              : Border.all(color: p.outlineVariant),
                        ),
                        child: Text(
                          lvl,
                          style: AppTraceTokens.labelXs(
                            _levelFilter == lvl
                                ? p.onPrimary
                                : p.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.copy, size: 18, color: p.primary),
                    onPressed: filtered.isEmpty
                        ? null
                        : () {
                            final text = filtered
                                .map(
                                  (e) =>
                                      '${AppTraceFormat.time(e.time)} ${e.level}/AppTrace: ${e.text}',
                                )
                                .join('\n');
                            Clipboard.setData(ClipboardData(text: text));
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Logs copied to clipboard'),
                                  duration: Duration(seconds: 2),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                          },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                style: AppTraceTokens.bodyMd(p.onSurface),
                decoration: InputDecoration(
                  hintText: 'Filter console / logcat...',
                  hintStyle: AppTraceTokens.bodyMd(p.onSurfaceVariant),
                  prefixIcon: Icon(
                    Icons.search,
                    size: 18,
                    color: p.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: p.surface,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppTraceTokens.radiusMd,
                    ),
                    borderSide: BorderSide(color: p.outlineVariant),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No log entries match current filter.',
                    style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final e = filtered[index];
                    final tone = e.level == 'E'
                        ? AppTraceTone.error
                        : e.level == 'W'
                        ? AppTraceTone.warning
                        : e.level == 'I'
                        ? AppTraceTone.info
                        : AppTraceTone.success;
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.toneBg(tone),
                        borderRadius: BorderRadius.circular(
                          AppTraceTokens.radiusSm,
                        ),
                        border: Border.all(
                          color: p.toneFg(tone).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppTraceToneBadge(
                            label: e.level,
                            tone: tone,
                            palette: p,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.text,
                                  style: AppTraceTokens.monoSm(p.onSurface),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppTraceFormat.time(e.time),
                                  style: AppTraceTokens.labelXs(
                                    p.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildProfilerTab(
    AppTracePalette p,
    List<NetworkLog> logs,
    List<TraceEvent> events,
  ) {
    final completed = logs.where((l) => l.durationMs != null).toList();
    final avgMs = completed.isEmpty
        ? 0
        : (completed.map((l) => l.durationMs!).reduce((a, b) => a + b) /
                  completed.length)
              .round();
    final totalBytes = logs.fold<int>(
      0,
      (sum, l) => sum + (l.requestSize ?? 0) + (l.responseSize ?? 0),
    );
    final errorCount = logs.where((l) => l.isError).length;
    final crashCount = events
        .where((e) => e.type == TraceEventType.crash)
        .length;
    final anrCount = events.where((e) => e.type == TraceEventType.anr).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _metricGrid(p, [
          ('API Calls', '${logs.length}', AppTraceTone.info),
          ('Avg Latency', '$avgMs ms', AppTraceTone.success),
          ('Traffic', AppTraceFormat.bytes(totalBytes), AppTraceTone.info),
          (
            'Errors',
            '$errorCount',
            errorCount > 0 ? AppTraceTone.error : AppTraceTone.success,
          ),
          (
            'Crashes',
            '$crashCount',
            crashCount > 0 ? AppTraceTone.error : AppTraceTone.success,
          ),
          (
            'ANR Stalls',
            '$anrCount',
            anrCount > 0 ? AppTraceTone.warning : AppTraceTone.success,
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
            border: Border.all(color: p.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Session Buffer Limits',
                style: AppTraceTokens.titleMd(p.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                'Max logs: ${AppTrace.instance.config.maxLogs} · '
                'Max body: ${AppTraceFormat.bytes(AppTrace.instance.config.maxBodyLength)} · '
                'ANR threshold: ${AppTrace.instance.settingsRepository.current.anrThresholdMs} ms',
                style: AppTraceTokens.bodySm(p.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLeaksTab(AppTracePalette p, List<TraceEvent> events) {
    final alerts = events
        .where(
          (e) =>
              e.type == TraceEventType.crash ||
              e.type == TraceEventType.anr ||
              e.meta.toLowerCase().contains('leak'),
        )
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
            border: Border.all(color: p.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(
                alerts.isEmpty
                    ? Icons.verified_outlined
                    : Icons.warning_amber_rounded,
                color: alerts.isEmpty ? p.success : p.warning,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alerts.isEmpty
                          ? 'No memory leaks or stalls detected'
                          : '${alerts.length} alert(s) to investigate',
                      style: AppTraceTokens.titleMd(p.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Report custom leak events with AppTrace.logEvent(..., meta: "Leak").',
                      style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final ev in alerts) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.toneBg(
                ev.type == TraceEventType.crash
                    ? AppTraceTone.error
                    : AppTraceTone.warning,
              ),
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
              border: Border.all(color: p.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ev.title, style: AppTraceTokens.monoMd(p.onSurface)),
                if (ev.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    ev.subtitle,
                    style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _metricGrid(
    AppTracePalette p,
    List<(String, String, AppTraceTone)> items,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, value, tone) in items)
          SizedBox(
            width: 110,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.toneBg(tone),
                borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
                border: Border.all(
                  color: p.toneFg(tone).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTraceTokens.labelXs(p.toneFg(tone))),
                  const SizedBox(height: 4),
                  Text(value, style: AppTraceTokens.headlineMd(p.onSurface)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
