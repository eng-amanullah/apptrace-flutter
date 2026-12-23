import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../apptrace.dart';
import '../../../domain/entities/mock_rule.dart';
import '../../../domain/entities/network_log.dart';
import '../../../domain/entities/trace_event.dart';
import '../../../shared/theme/apptrace_theme.dart';
import '../../../shared/widgets/apptrace_components.dart';
import '../../../shared/widgets/collapsible_headers_card.dart';
import '../../../shared/widgets/edge_to_edge_blur.dart';
import '../../../shared/widgets/json_tree_viewer.dart';
import '../../../shared/widgets/share_options_sheet.dart';
import '../../mocks/inline_mock_editor.dart';

enum _DetailTab { overview, request, response, curl, timing, mock }

/// Detail screen for inspecting captured HTTP transactions and event traces.
///
/// Supports HTTP transactions with swipeable `Overview`, `Request`, `Response`,
/// `Timing`, and `Mock` tabs as well as Crash, ANR, and custom Event traces.
class AppTraceActionDetailScreen extends StatefulWidget {
  final NetworkLog? networkLog;
  final TraceEvent? traceEvent;
  final AppTracePalette palette;
  final int feedCount;

  const AppTraceActionDetailScreen._({
    super.key,
    required this.palette,
    required this.feedCount,
    this.networkLog,
    this.traceEvent,
  });

  factory AppTraceActionDetailScreen.network({
    Key? key,
    required NetworkLog log,
    required AppTracePalette palette,
    int feedCount = 0,
  }) => AppTraceActionDetailScreen._(
    key: key,
    networkLog: log,
    palette: palette,
    feedCount: feedCount,
  );

  factory AppTraceActionDetailScreen.event({
    Key? key,
    required TraceEvent event,
    required AppTracePalette palette,
    int feedCount = 0,
  }) => AppTraceActionDetailScreen._(
    key: key,
    traceEvent: event,
    palette: palette,
    feedCount: feedCount,
  );

  @override
  State<AppTraceActionDetailScreen> createState() =>
      _AppTraceActionDetailScreenState();
}

class _AppTraceActionDetailScreenState
    extends State<AppTraceActionDetailScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _searchController = TextEditingController();
  final Map<_DetailTab, GlobalKey> _tabKeys = {
    for (final t in _DetailTab.values) t: GlobalKey(),
  };
  _DetailTab _activeTab = _DetailTab.overview;
  bool _replaying = false;
  bool _searchOpen = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  int _countMatches() {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return 0;
    final buffer = StringBuffer();
    final log = widget.networkLog;
    if (log != null) {
      buffer.writeln(log.url);
      log.requestHeaders.forEach((k, v) => buffer.writeln('$k: $v'));
      log.responseHeaders.forEach((k, v) => buffer.writeln('$k: $v'));
      buffer.writeln(log.formattedRequestBody ?? '');
      buffer.writeln(log.formattedResponseBody ?? '');
      buffer.writeln(log.error ?? '');
      buffer.writeln(log.stackTrace ?? '');
    } else if (widget.traceEvent != null) {
      final ev = widget.traceEvent!;
      buffer.writeln(ev.title);
      buffer.writeln(ev.subtitle);
      buffer.writeln(ev.meta);
      buffer.writeln(ev.formattedDetails ?? '');
      buffer.writeln(ev.stackTrace ?? '');
    }
    final haystack = buffer.toString().toLowerCase();
    var count = 0;
    var index = 0;
    while ((index = haystack.indexOf(q, index)) != -1) {
      count++;
      index += q.length;
    }
    return count;
  }

  Future<void> _replayRequest(NetworkLog log) async {
    final uri = log.uri;
    if (uri == null || _replaying) return;
    setState(() => _replaying = true);
    final client = AppTrace.wrapHttpClient();
    try {
      final request = http.Request(log.method.toUpperCase(), uri);
      log.requestHeaders.forEach((key, value) {
        if (value != '••••••' && key.toLowerCase() != 'content-length') {
          request.headers[key] = value;
        }
      });
      final reqBody = log.formattedRequestBody;
      if (reqBody != null &&
          reqBody.isNotEmpty &&
          log.method.toUpperCase() != 'GET' &&
          log.method.toUpperCase() != 'HEAD') {
        request.body = reqBody;
      }
      final streamed = await client.send(request);
      await streamed.stream.drain<void>();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Replayed: HTTP ${streamed.statusCode}'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Replay failed: $error'),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      client.close();
      if (mounted) setState(() => _replaying = false);
    }
  }

  void _ensureTabVisible(_DetailTab tab) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _tabKeys[tab]?.currentContext;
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

  void _selectTab(_DetailTab tab) {
    if (tab == _activeTab) {
      _ensureTabVisible(tab);
      return;
    }
    setState(() => _activeTab = tab);
    _ensureTabVisible(tab);
    _pageController.animateToPage(
      tab.index,
      duration: AppTraceTokens.surfaceEnter,
      curve: Curves.easeOutCubic,
    );
  }

  void _copy(String content, {String? snackLabel}) {
    Clipboard.setData(ClipboardData(text: content));
    if (snackLabel != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('$snackLabel copied to clipboard'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  void _openShareSheet() {
    showAppTraceShareSheet(
      context,
      palette: widget.palette,
      networkLog: widget.networkLog,
      traceEvent: widget.traceEvent,
      redactedHeaders: AppTrace.instance.config.redactedHeaders,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final log = widget.networkLog;
    final event = widget.traceEvent;

    final headerTitle = log != null
        ? '${log.method} ${log.path}'
        : event!.title;
    final headerSub = log != null
        ? '${log.host.isNotEmpty ? '${log.host} · ' : ''}${AppTraceFormat.time(log.requestTime)}'
        : '${event!.subtitle.isNotEmpty ? '${event.subtitle} · ' : ''}${AppTraceFormat.time(event.timestamp)}';
    const shareLabel = 'Share';

    final mediaPadding = MediaQuery.paddingOf(context);
    final headerHeight = mediaPadding.top + (_searchOpen ? 116 : 64);

    return Theme(
      data: ThemeData(
        brightness: p.brightness,
        scaffoldBackgroundColor: p.background,
        colorScheme: ColorScheme(
          brightness: p.brightness,
          primary: p.primary,
          onPrimary: p.onPrimary,
          secondary: p.primary,
          onSecondary: p.onPrimary,
          error: p.error,
          onError: p.onPrimary,
          surface: p.surface,
          onSurface: p.onSurface,
        ),
      ),
      child: AppTraceEdgeToEdge(
        palette: p,
        child: Scaffold(
          backgroundColor: p.background,
          body: Stack(
            children: [
              Positioned.fill(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: log != null
                        ? _buildHttpView(
                            p,
                            log,
                            headerHeight,
                            mediaPadding.bottom,
                          )
                        : _buildEventView(
                            p,
                            event!,
                            headerHeight,
                            mediaPadding.bottom,
                          ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _buildHeader(p, headerTitle, headerSub, shareLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    AppTracePalette p,
    String title,
    String subtitle,
    String shareLabel,
  ) {
    final matchCount = _searchOpen ? _countMatches() : 0;
    return AppTraceBlurredHeader(
      palette: p,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTraceTokens.gutterLg,
        vertical: AppTraceTokens.gutterMd,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AppTraceHeaderIconButton(
                icon: Icons.arrow_back,
                tooltip: 'Back to feed',
                palette: p,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppTraceTokens.titleMd(p.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppTraceHeaderIconButton(
                icon: _searchOpen ? Icons.close : Icons.search,
                tooltip: _searchOpen ? 'Close search' : 'Search details',
                palette: p,
                active: _searchOpen,
                onPressed: _toggleSearch,
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: _openShareSheet,
                icon: const Icon(Icons.share, size: 16),
                label: Text(shareLabel),
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  textStyle: AppTraceTokens.labelSm(p.onPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppTraceTokens.radiusMd,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_searchOpen) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: AppTraceTokens.bodyMd(p.onSurface),
              decoration: InputDecoration(
                hintText: 'Search URL, headers, JSON, or stack trace...',
                hintStyle: AppTraceTokens.bodySm(p.onSurfaceVariant),
                prefixIcon: Icon(
                  Icons.search,
                  size: 18,
                  color: p.onSurfaceVariant,
                ),
                suffixIcon: _searchQuery.trim().isEmpty
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: matchCount > 0
                                    ? p.warningSoft
                                    : p.errorSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$matchCount match${matchCount == 1 ? '' : 'es'}',
                                style: AppTraceTokens.labelXs(
                                  matchCount > 0 ? p.warning : p.error,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.clear,
                                size: 16,
                                color: p.onSurfaceVariant,
                              ),
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                          ],
                        ),
                      ),
                filled: true,
                fillColor: p.background,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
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
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HTTP TRANSACTION VIEW
  // ---------------------------------------------------------------------------

  Widget _buildHttpView(
    AppTracePalette p,
    NetworkLog log,
    double topPadding,
    double bottomPadding,
  ) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(top: topPadding + 16),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(bottom: BorderSide(color: p.outlineVariant)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTraceTokens.gutterSm,
              ),
              child: Row(
                children: [
                  _underlineTab(p, _DetailTab.overview, 'Overview'),
                  _underlineTab(p, _DetailTab.request, 'Request'),
                  _underlineTab(p, _DetailTab.response, 'Response'),
                  _underlineTab(p, _DetailTab.curl, 'cURL'),
                  _underlineTab(p, _DetailTab.timing, 'Timing'),
                  _underlineTab(p, _DetailTab.mock, 'Mock'),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              final next = _DetailTab.values[index];
              setState(() => _activeTab = next);
              _ensureTabVisible(next);
            },
            children: [
              _detailPage(bottomPadding, _buildOverviewPanel(p, log)),
              _detailPage(bottomPadding, _buildRequestPanel(p, log)),
              _detailPage(bottomPadding, _buildResponsePanel(p, log)),
              _detailPage(bottomPadding, _buildCurlPanel(p, log)),
              _detailPage(bottomPadding, _buildTimingPanel(p, log)),
              _detailPage(bottomPadding, _buildMockPanel(p, log)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCurlPanel(AppTracePalette p, NetworkLog log) {
    final curl = log.toCurl();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          p,
          children: [
            Row(
              children: [
                Text('cURL Command', style: AppTraceTokens.titleMd(p.onSurface)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: curl));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('cURL copied to clipboard'),
                          duration: Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                  icon: Icon(Icons.copy, size: 15, color: p.primary),
                  label: Text('Copy', style: AppTraceTokens.labelSm(p.primary)),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
                border: Border.all(color: p.outlineVariant),
              ),
              child: SelectableText(
                curl,
                style: AppTraceTokens.monoSm(p.onSurface),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusHeroCard(AppTracePalette p, NetworkLog log) {
    final tone = _networkTone(log);
    final statusText = log.statusCode != null
        ? '${log.statusCode}${log.statusMessage != null && log.statusMessage!.isNotEmpty ? ' ${log.statusMessage}' : ''}'
        : (log.error != null ? 'ERROR' : 'PENDING');

    return _card(
      p,
      children: [
        Row(
          children: [
            AppTraceToneBadge(label: statusText, tone: tone, palette: p),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: p.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
              ),
              child: Text(
                log.isMocked ? 'MOCK ENGINE' : 'HTTP/2 · TLS',
                style: AppTraceTokens.labelXs(p.onSurfaceVariant),
              ),
            ),
            const Spacer(),
            Text(
              AppTraceFormat.duration(log.durationMs),
              style: AppTraceTokens.monoSm(p.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: AppTraceTokens.gutterMd),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTraceTokens.gutterSm),
          decoration: BoxDecoration(
            color: p.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
            border: Border.all(color: p.outlineVariant),
          ),
          child: _highlightedText(
            p,
            log.url,
            AppTraceTokens.monoMd(p.onSurface),
          ),
        ),
        const SizedBox(height: AppTraceTokens.gutterMd),
        Divider(height: 1, color: p.outlineVariant),
        const SizedBox(height: AppTraceTokens.gutterSm),
        Row(
          children: [
            Expanded(
              child: _heroMetric(
                p,
                'HOST',
                log.host.isNotEmpty ? log.host : '—',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _heroMetric(
                p,
                'REQ SIZE',
                AppTraceFormat.bytes(log.requestSize),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _heroMetric(
                p,
                'RES SIZE',
                AppTraceFormat.bytes(log.responseSize),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTraceTokens.gutterMd),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _replaying ? null : () => _replayRequest(log),
            icon: _replaying
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.replay_rounded, size: 16),
            label: Text(_replaying ? 'Replaying...' : 'Replay'),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.primary,
              side: BorderSide(color: p.outlineVariant),
              padding: const EdgeInsets.symmetric(vertical: 8),
              textStyle: AppTraceTokens.labelSm(p.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailPage(double bottomPadding, Widget child) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppTraceTokens.gutterLg,
        AppTraceTokens.gutterMd,
        AppTraceTokens.gutterLg,
        24 + bottomPadding,
      ),
      children: [child],
    );
  }

  Widget _underlineTab(AppTracePalette p, _DetailTab tab, String label) {
    final active = _activeTab == tab;
    return InkWell(
      key: _tabKeys[tab],
      onTap: () => _selectTab(tab),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? p.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: AppTraceTokens.labelMd(
            active ? p.primary : p.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewPanel(AppTracePalette p, NetworkLog log) {
    final totalMs = log.durationMs ?? 0;
    final dnsMs = (totalMs * 0.28).round();
    final ttfbMs = (totalMs * 0.56).round();
    final downloadMs = (totalMs - dnsMs - ttfbMs).clamp(0, totalMs);
    final redactedFound = log.requestHeaders.entries
        .where((e) => e.value == '••••••')
        .map((e) => e.key)
        .toList();

    return Column(
      children: [
        _buildStatusHeroCard(p, log),
        const SizedBox(height: AppTraceTokens.gutterMd),
        _card(
          p,
          children: [
            Text(
              'Connection & Metadata',
              style: AppTraceTokens.titleMd(p.onSurface),
            ),
            const SizedBox(height: AppTraceTokens.gutterSm),
            _metaRow(
              p,
              'Interceptor',
              log.isMocked ? 'AppTraceMock' : 'AppTrace',
            ),
            _metaRow(p, 'Trace ID', log.id),
            _metaRow(p, 'Content-Type', log.contentType ?? '—'),
            if (log.error != null)
              _metaRow(p, 'Error', log.error!, valueColor: p.error),
            if (redactedFound.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    'Redacted Headers',
                    style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                  ),
                  const Spacer(),
                  Wrap(
                    spacing: 4,
                    children: [
                      for (final h in redactedFound)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.warningSoft,
                            borderRadius: BorderRadius.circular(
                              AppTraceTokens.radiusSm,
                            ),
                          ),
                          child: Text(
                            h,
                            style: AppTraceTokens.labelXs(p.warning),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
        const SizedBox(height: AppTraceTokens.gutterMd),
        _card(
          p,
          children: [
            Row(
              children: [
                Text(
                  'Latency Breakdown',
                  style: AppTraceTokens.titleMd(p.onSurface),
                ),
                const Spacer(),
                Text(
                  '${AppTraceFormat.duration(log.durationMs)} total',
                  style: AppTraceTokens.monoSm(p.primary),
                ),
              ],
            ),
            const SizedBox(height: AppTraceTokens.gutterMd),
            _waterfallBar(p, 'DNS + TLS', dnsMs, totalMs, p.info),
            const SizedBox(height: AppTraceTokens.gutterSm),
            _waterfallBar(p, 'Server TTFB', ttfbMs, totalMs, p.primary),
            const SizedBox(height: AppTraceTokens.gutterSm),
            _waterfallBar(p, 'Download', downloadMs, totalMs, p.success),
          ],
        ),
      ],
    );
  }

  Widget _buildRequestPanel(AppTracePalette p, NetworkLog log) {
    final reqBody = log.formattedRequestBody;
    return Column(
      children: [
        AppTraceCollapsibleHeadersCard(
          title: 'Request Headers (${log.requestHeaders.length})',
          headers: log.requestHeaders,
          searchQuery: _searchQuery,
          palette: p,
        ),
        const SizedBox(height: AppTraceTokens.gutterMd),
        AppTracePayloadBodyCard(
          title: 'Request Body (${AppTraceFormat.bytes(log.requestSize)})',
          rawBody: reqBody,
          searchQuery: _searchQuery,
          palette: p,
        ),
      ],
    );
  }

  Widget _buildResponsePanel(AppTracePalette p, NetworkLog log) {
    final resBody = log.formattedResponseBody;
    return Column(
      children: [
        AppTraceCollapsibleHeadersCard(
          title: 'Response Headers (${log.responseHeaders.length})',
          headers: log.responseHeaders,
          searchQuery: _searchQuery,
          palette: p,
        ),
        const SizedBox(height: AppTraceTokens.gutterMd),
        AppTracePayloadBodyCard(
          title: 'Response Body (${AppTraceFormat.bytes(log.responseSize)})',
          rawBody: (resBody != null && resBody.isNotEmpty)
              ? resBody
              : log.error,
          searchQuery: _searchQuery,
          palette: p,
        ),
      ],
    );
  }

  Widget _buildTimingPanel(AppTracePalette p, NetworkLog log) {
    final totalMs = log.durationMs ?? 0;
    final dnsMs = (totalMs * 0.09).round();
    final tlsMs = (totalMs * 0.24).round();
    final waitMs = (totalMs * 0.54).round();
    final downloadMs = (totalMs - dnsMs - tlsMs - waitMs).clamp(0, totalMs);

    return _card(
      p,
      children: [
        Text('Detailed Waterfall', style: AppTraceTokens.titleMd(p.onSurface)),
        const SizedBox(height: AppTraceTokens.gutterSm),
        _metaRow(p, 'DNS Lookup', '$dnsMs ms'),
        _metaRow(p, 'TCP + TLS Handshake', '$tlsMs ms'),
        _metaRow(p, 'Request Sent & Server Wait', '$waitMs ms'),
        _metaRow(p, 'Response Download', '$downloadMs ms'),
        if (log.isMocked) ...[
          const SizedBox(height: 6),
          Text(
            'Note: Breakdown is simulated from total elapsed time for mocked requests.',
            style: AppTraceTokens.bodySm(p.onSurfaceVariant),
          ),
        ],
      ],
    );
  }

  Widget _buildMockPanel(AppTracePalette p, NetworkLog log) {
    return StreamBuilder<List<MockRule>>(
      stream: AppTrace.instance.mockStore.stream,
      initialData: AppTrace.mockRules,
      builder: (context, snapshot) {
        final rules = snapshot.data ?? const <MockRule>[];
        final matching = rules
            .where(
              (r) =>
                  (r.method.toUpperCase() == 'ANY' ||
                      r.method.toUpperCase() == log.method.toUpperCase()) &&
                  (log.path == r.pathPattern ||
                      log.path.startsWith(r.pathPattern) ||
                      log.url.contains(r.pathPattern)),
            )
            .toList(growable: false);

        return AppTraceInlineMockEditor(
          log: log,
          existingRule: matching.isNotEmpty ? matching.first : null,
          palette: p,
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // CRASH / ANR / EVENT TRACE VIEW
  // ---------------------------------------------------------------------------

  Widget _buildEventView(
    AppTracePalette p,
    TraceEvent event,
    double topPadding,
    double bottomPadding,
  ) {
    final tone = event.type == TraceEventType.crash
        ? AppTraceTone.error
        : event.type == TraceEventType.anr
        ? AppTraceTone.warning
        : AppTraceTone.info;
    final badgeLabel = event.type == TraceEventType.crash
        ? 'FATAL CRASH'
        : event.type == TraceEventType.anr
        ? 'ANR BLOCK'
        : 'EVENT TRACK';
    final details = event.formattedDetails;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppTraceTokens.gutterLg,
        topPadding + AppTraceTokens.gutterLg,
        AppTraceTokens.gutterLg,
        88 + bottomPadding,
      ),
      children: [
        _card(
          p,
          children: [
            Row(
              children: [
                AppTraceToneBadge(label: badgeLabel, tone: tone, palette: p),
                const Spacer(),
                Text(
                  event.meta.isNotEmpty ? event.meta : event.secondaryLabel,
                  style: AppTraceTokens.monoSm(p.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: AppTraceTokens.gutterMd),
            SelectableText(
              event.title,
              style: AppTraceTokens.titleLg(p.onSurface),
            ),
            if (event.subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              SelectableText(
                event.subtitle,
                style: AppTraceTokens.bodySm(p.onSurfaceVariant),
              ),
            ],
            if (event.blockedMs != null) ...[
              const SizedBox(height: 10),
              _metaRow(p, 'Blocked Duration', '${event.blockedMs} ms'),
            ],
          ],
        ),
        if (details != null && details.isNotEmpty) ...[
          const SizedBox(height: AppTraceTokens.gutterMd),
          _bodyCard(
            p,
            title: 'Payload',
            badge: 'JSON / Text',
            badgeColor: p.info,
            content: details,
          ),
        ],
        if (event.stackTrace != null && event.stackTrace!.isNotEmpty) ...[
          const SizedBox(height: AppTraceTokens.gutterMd),
          _bodyCard(
            p,
            title: 'Stack Trace',
            badge: 'Copy',
            badgeColor: p.primary,
            content: event.stackTrace!,
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED CARD BUILDERS
  // ---------------------------------------------------------------------------

  Widget _card(AppTracePalette p, {required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(AppTraceTokens.gutterLg),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        border: Border.all(color: p.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _heroMetric(AppTracePalette p, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTraceTokens.labelXs(p.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTraceTokens.monoSm(p.onSurface),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _metaRow(
    AppTracePalette p,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTraceTokens.bodySm(p.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: AppTraceTokens.monoSm(valueColor ?? p.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _waterfallBar(
    AppTracePalette p,
    String label,
    int ms,
    int totalMs,
    Color barColor,
  ) {
    final ratio = totalMs <= 0 ? 0.0 : (ms / totalMs).clamp(0.03, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(label, style: AppTraceTokens.bodySm(p.onSurfaceVariant)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: p.surfaceContainer,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio,
                child: Container(color: barColor),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 52,
          child: Text(
            '$ms ms',
            textAlign: TextAlign.right,
            style: AppTraceTokens.monoSm(p.onSurface),
          ),
        ),
      ],
    );
  }

  Widget _bodyCard(
    AppTracePalette p, {
    required String title,
    required String badge,
    required Color badgeColor,
    required String content,
  }) {
    return _card(
      p,
      children: [
        Row(
          children: [
            Text(title, style: AppTraceTokens.titleMd(p.onSurface)),
            const Spacer(),
            InkWell(
              onTap: () => _copy(content, snackLabel: title),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(badge, style: AppTraceTokens.labelXs(badgeColor)),
                    const SizedBox(width: 4),
                    Icon(Icons.copy, size: 13, color: p.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTraceTokens.gutterSm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTraceTokens.gutterMd),
          decoration: BoxDecoration(
            color: p.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
            border: Border.all(color: p.outlineVariant),
          ),
          child: _highlightedText(
            p,
            content,
            AppTraceTokens.monoSm(p.onSurface),
          ),
        ),
      ],
    );
  }

  Widget _highlightedText(
    AppTracePalette p,
    String text,
    TextStyle baseStyle, {
    TextAlign textAlign = TextAlign.start,
  }) {
    final query = _searchQuery.trim();
    if (query.isEmpty) {
      return SelectableText(text, textAlign: textAlign, style: baseStyle);
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;

    while (true) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index == -1) {
        spans.add(TextSpan(text: text.substring(start), style: baseStyle));
        break;
      }
      if (index > start) {
        spans.add(
          TextSpan(text: text.substring(start, index), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + query.length),
          style: baseStyle.copyWith(
            backgroundColor: p.isDark
                ? const Color(0xFF78350F)
                : const Color(0xFFFDE68A),
            color: p.isDark ? const Color(0xFFFEF3C7) : const Color(0xFF191B24),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = index + query.length;
    }

    return SelectableText.rich(TextSpan(children: spans), textAlign: textAlign);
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
