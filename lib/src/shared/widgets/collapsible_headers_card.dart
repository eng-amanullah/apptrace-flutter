import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/apptrace_theme.dart';

/// Collapsible two-column HTTP headers card matching `apptrace-android`'s
/// `CollapsibleHeadersCard`:
/// - Expand/collapse entire card
/// - Copy all headers
/// - Tap a row to expand/collapse long keys or values
/// - Long-press a row to copy that single header
class AppTraceCollapsibleHeadersCard extends StatefulWidget {
  final String title;
  final Map<String, String> headers;
  final String searchQuery;
  final AppTracePalette palette;

  const AppTraceCollapsibleHeadersCard({
    super.key,
    required this.title,
    required this.headers,
    required this.palette,
    this.searchQuery = '',
  });

  @override
  State<AppTraceCollapsibleHeadersCard> createState() =>
      _AppTraceCollapsibleHeadersCardState();
}

class _AppTraceCollapsibleHeadersCardState
    extends State<AppTraceCollapsibleHeadersCard> {
  bool _expanded = true;
  final Set<String> _expandedKeys = <String>{};

  void _copy(String label, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label copied'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final q = widget.searchQuery.trim().toLowerCase();
    final filtered = widget.headers.entries
        .where((e) {
          if (q.isEmpty) return true;
          return e.key.toLowerCase().contains(q) ||
              e.value.toLowerCase().contains(q);
        })
        .toList(growable: false);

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
                    widget.title,
                    style: AppTraceTokens.labelMd(p.primary),
                  ),
                ),
                if (widget.headers.isNotEmpty)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    iconSize: 17,
                    tooltip: 'Copy headers',
                    icon: Icon(Icons.copy, color: p.primary),
                    onPressed: () {
                      final all = widget.headers.entries
                          .map((e) => '${e.key}: ${e.value}')
                          .join('\n');
                      _copy('Headers', all);
                    },
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  tooltip: _expanded ? 'Collapse headers' : 'Expand headers',
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: p.onSurfaceVariant,
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
          ),
          if (_expanded)
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Text(
                  widget.headers.isEmpty
                      ? '[No headers]'
                      : '[No matching headers]',
                  style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          color: p.outlineVariant.withValues(alpha: 0.45),
                        ),
                      _headerRow(p, filtered[i].key, filtered[i].value),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _headerRow(AppTracePalette p, String key, String value) {
    final isExpanded = _expandedKeys.contains(key);
    return InkWell(
      onTap: () => setState(() {
        if (isExpanded) {
          _expandedKeys.remove(key);
        } else {
          _expandedKeys.add(key);
        }
      }),
      onLongPress: () => _copy(key, '$key: $value'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          crossAxisAlignment: isExpanded
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 36,
              child: Text(
                key,
                style: AppTraceTokens.monoSm(
                  p.primary,
                ).copyWith(fontWeight: FontWeight.w600),
                maxLines: isExpanded ? null : 1,
                overflow: isExpanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 64,
              child: Text(
                value,
                style: AppTraceTokens.monoSm(p.onSurface),
                maxLines: isExpanded ? null : 1,
                overflow: isExpanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
