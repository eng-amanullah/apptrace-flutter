import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/apptrace_theme.dart';

/// Interactive collapsible JSON tree card matching `apptrace-android`'s
/// `PayloadBodyCard` + `JsonTreeNode`.
///
/// Automatically falls back to highlighted monospace text when [rawBody] is not
/// valid JSON.
class AppTracePayloadBodyCard extends StatefulWidget {
  final String title;
  final String? rawBody;
  final String searchQuery;
  final AppTracePalette palette;

  const AppTracePayloadBodyCard({
    super.key,
    required this.title,
    required this.rawBody,
    required this.palette,
    this.searchQuery = '',
  });

  @override
  State<AppTracePayloadBodyCard> createState() =>
      _AppTracePayloadBodyCardState();
}

class _AppTracePayloadBodyCardState extends State<AppTracePayloadBodyCard> {
  final Set<String> _collapsedPaths = <String>{};
  Object? _parsedJson;
  String? _prettyJson;
  List<String> _containerPaths = const [];

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(covariant AppTracePayloadBodyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rawBody != widget.rawBody) {
      _collapsedPaths.clear();
      _parse();
    }
  }

  void _parse() {
    final raw = widget.rawBody?.trim();
    if (raw == null || raw.isEmpty) {
      _parsedJson = null;
      _prettyJson = null;
      _containerPaths = const [];
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map || decoded is List) {
        _parsedJson = decoded;
        _prettyJson = const JsonEncoder.withIndent('  ').convert(decoded);
        final paths = <String>[];
        _collectPaths(decoded, r'$', paths);
        _containerPaths = paths;
      } else {
        _parsedJson = null;
        _prettyJson = null;
        _containerPaths = const [];
      }
    } catch (_) {
      _parsedJson = null;
      _prettyJson = null;
      _containerPaths = const [];
    }
  }

  void _collectPaths(Object? node, String path, List<String> out) {
    if (node is Map) {
      out.add(path);
      node.forEach((k, v) => _collectPaths(v, '$path.$k', out));
    } else if (node is List) {
      out.add(path);
      for (var i = 0; i < node.length; i++) {
        _collectPaths(node[i], '$path[$i]', out);
      }
    }
  }

  int _countMatches(String text, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return 0;
    final hay = text.toLowerCase();
    var count = 0;
    var index = 0;
    while ((index = hay.indexOf(q, index)) != -1) {
      count++;
      index += q.length;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final raw = widget.rawBody;
    final displayText = (raw == null || raw.trim().isEmpty)
        ? '[No body]'
        : (_prettyJson ?? raw);
    final query = widget.searchQuery.trim();
    final matchCount = _countMatches(displayText, query);
    final cardTitle = query.isNotEmpty
        ? '${widget.title} · $matchCount match${matchCount == 1 ? '' : 'es'}'
        : widget.title;
    final hasCollapsible = _parsedJson != null && _containerPaths.length > 1;
    final anyCollapsed = _collapsedPaths.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        border: Border.all(color: p.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    cardTitle,
                    style: AppTraceTokens.labelMd(p.primary),
                  ),
                ),
                if (hasCollapsible)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    tooltip: anyCollapsed ? 'Expand all' : 'Collapse all',
                    icon: Icon(
                      anyCollapsed
                          ? Icons.unfold_more_rounded
                          : Icons.unfold_less_rounded,
                      color: p.onSurfaceVariant,
                    ),
                    onPressed: () {
                      setState(() {
                        if (anyCollapsed) {
                          _collapsedPaths.clear();
                        } else {
                          for (final path in _containerPaths) {
                            if (path != r'$') _collapsedPaths.add(path);
                          }
                        }
                      });
                    },
                  ),
                if (raw != null && raw.trim().isNotEmpty)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    iconSize: 17,
                    tooltip: 'Copy body',
                    icon: Icon(Icons.copy, color: p.primary),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: displayText));
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('${widget.title} copied'),
                            duration: const Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
                border: Border.all(
                  color: p.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: _parsedJson != null
                  ? SelectionArea(
                      child: _buildNode(
                        p: p,
                        keyName: null,
                        value: _parsedJson,
                        path: r'$',
                        depth: 0,
                        isLast: true,
                      ),
                    )
                  : SelectableText.rich(
                      _highlightedSpan(
                        displayText,
                        p.onSurface,
                        query,
                        p,
                      ),
                      style: AppTraceTokens.monoSm(p.onSurface),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNode({
    required AppTracePalette p,
    required String? keyName,
    required Object? value,
    required String path,
    required int depth,
    required bool isLast,
  }) {
    final indent = depth * 14.0;
    final comma = isLast ? '' : ',';
    final query = widget.searchQuery.trim();

    if (value is Map) {
      final isEmpty = value.isEmpty;
      final isCollapsed = _collapsedPaths.contains(path);
      final count = value.length;
      final summary = count == 1 ? '1 key' : '$count keys';
      final entries = value.entries.toList(growable: false);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: isEmpty
                ? null
                : () => setState(() {
                    if (isCollapsed) {
                      _collapsedPaths.remove(path);
                    } else {
                      _collapsedPaths.add(path);
                    }
                  }),
            child: Padding(
              padding: EdgeInsets.only(left: indent, top: 1, bottom: 1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isEmpty)
                    Icon(
                      isCollapsed
                          ? Icons.keyboard_arrow_right_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: p.onSurfaceVariant,
                    )
                  else
                    const SizedBox(width: 16),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: AppTraceTokens.monoSm(p.onSurfaceVariant),
                        children: [
                          if (keyName != null) ...[
                            _highlightedSpan(
                              '"$keyName"',
                              p.primary,
                              query,
                              p,
                              bold: true,
                            ),
                            const TextSpan(text: ': '),
                          ],
                          TextSpan(
                            text: isEmpty
                                ? '{}$comma'
                                : isCollapsed
                                ? '{ … $summary }$comma'
                                : '{',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!isEmpty && !isCollapsed) ...[
            for (var i = 0; i < entries.length; i++)
              _buildNode(
                p: p,
                keyName: entries[i].key.toString(),
                value: entries[i].value,
                path: '$path.${entries[i].key}',
                depth: depth + 1,
                isLast: i == entries.length - 1,
              ),
            Padding(
              padding: EdgeInsets.only(left: indent + 16),
              child: Text(
                '}$comma',
                style: AppTraceTokens.monoSm(p.onSurfaceVariant),
              ),
            ),
          ],
        ],
      );
    }

    if (value is List) {
      final isEmpty = value.isEmpty;
      final isCollapsed = _collapsedPaths.contains(path);
      final count = value.length;
      final summary = count == 1 ? '1 item' : '$count items';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: isEmpty
                ? null
                : () => setState(() {
                    if (isCollapsed) {
                      _collapsedPaths.remove(path);
                    } else {
                      _collapsedPaths.add(path);
                    }
                  }),
            child: Padding(
              padding: EdgeInsets.only(left: indent, top: 1, bottom: 1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isEmpty)
                    Icon(
                      isCollapsed
                          ? Icons.keyboard_arrow_right_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: p.onSurfaceVariant,
                    )
                  else
                    const SizedBox(width: 16),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: AppTraceTokens.monoSm(p.onSurfaceVariant),
                        children: [
                          if (keyName != null) ...[
                            _highlightedSpan(
                              '"$keyName"',
                              p.primary,
                              query,
                              p,
                              bold: true,
                            ),
                            const TextSpan(text: ': '),
                          ],
                          TextSpan(
                            text: isEmpty
                                ? '[]$comma'
                                : isCollapsed
                                ? '[ … $summary ]$comma'
                                : '[',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!isEmpty && !isCollapsed) ...[
            for (var i = 0; i < value.length; i++)
              _buildNode(
                p: p,
                keyName: null,
                value: value[i],
                path: '$path[$i]',
                depth: depth + 1,
                isLast: i == value.length - 1,
              ),
            Padding(
              padding: EdgeInsets.only(left: indent + 16),
              child: Text(
                ']$comma',
                style: AppTraceTokens.monoSm(p.onSurfaceVariant),
              ),
            ),
          ],
        ],
      );
    }

    final (formatted, color) = switch (value) {
      null => ('null', p.onSurfaceVariant),
      bool _ => (value.toString(), p.warning),
      num _ => (value.toString(), p.info),
      String _ => ('"$value"', p.success),
      _ => (value.toString(), p.onSurface),
    };

    return Padding(
      padding: EdgeInsets.only(left: indent + 16, top: 1, bottom: 1),
      child: Text.rich(
        TextSpan(
          style: AppTraceTokens.monoSm(p.onSurfaceVariant),
          children: [
            if (keyName != null) ...[
              _highlightedSpan(
                '"$keyName"',
                p.primary,
                query,
                p,
                bold: true,
              ),
              const TextSpan(text: ': '),
            ],
            _highlightedSpan('$formatted$comma', color, query, p),
          ],
        ),
      ),
    );
  }

  TextSpan _highlightedSpan(
    String text,
    Color baseColor,
    String query,
    AppTracePalette p, {
    bool bold = false,
  }) {
    final baseStyle = TextStyle(
      color: baseColor,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
    );
    if (query.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }
    final lower = text.toLowerCase();
    final qLower = query.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final idx = lower.indexOf(qLower, start);
      if (idx == -1) {
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start), style: baseStyle));
        }
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx), style: baseStyle));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + query.length),
          style: baseStyle.copyWith(
            backgroundColor: p.warningSoft,
            color: p.warning,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = idx + query.length;
    }
    return TextSpan(children: spans);
  }
}
