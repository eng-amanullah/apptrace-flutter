import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/trace_share_formatter.dart';
import '../../domain/entities/network_log.dart';
import '../../domain/entities/trace_event.dart';
import '../theme/apptrace_theme.dart';

/// Opens a modal bottom sheet with copy and OS share options (cURL, text,
/// `.json` file, and `.txt` file).
Future<void> showAppTraceShareSheet(
  BuildContext context, {
  required AppTracePalette palette,
  NetworkLog? networkLog,
  TraceEvent? traceEvent,
  Set<String> redactedHeaders = const {},
}) {
  assert(networkLog != null || traceEvent != null);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _ShareOptionsSheet(
      palette: palette,
      networkLog: networkLog,
      traceEvent: traceEvent,
      redactedHeaders: redactedHeaders,
    ),
  );
}

class _ShareOptionsSheet extends StatelessWidget {
  final AppTracePalette palette;
  final NetworkLog? networkLog;
  final TraceEvent? traceEvent;
  final Set<String> redactedHeaders;

  const _ShareOptionsSheet({
    required this.palette,
    required this.redactedHeaders,
    this.networkLog,
    this.traceEvent,
  });

  String _plainText() {
    if (networkLog != null) {
      return TraceShareFormatter.networkToText(networkLog!);
    }
    return TraceShareFormatter.eventToText(traceEvent!);
  }

  String _jsonText() {
    if (networkLog != null) {
      return TraceShareFormatter.networkToJson(networkLog!);
    }
    return TraceShareFormatter.eventToJson(traceEvent!);
  }

  String _fileName(String ext) {
    if (networkLog != null) {
      return TraceShareFormatter.fileNameForNetwork(networkLog!, ext);
    }
    return TraceShareFormatter.fileNameForEvent(traceEvent!, ext);
  }

  String _subject() {
    if (networkLog != null) {
      return '${networkLog!.method} ${networkLog!.path}';
    }
    return '[${traceEvent!.badgeLabel}] ${traceEvent!.title}';
  }

  Future<void> _copy(BuildContext context, String label, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label copied to clipboard'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _shareText(BuildContext context, String text) async {
    final subject = _subject();
    Navigator.of(context).pop();
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  Future<void> _shareFile(
    BuildContext context, {
    required String content,
    required String fileName,
    required String mimeType,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    final file = XFile.fromData(bytes, name: fileName, mimeType: mimeType);
    final subject = _subject();
    Navigator.of(context).pop();
    await SharePlus.instance.share(
      ShareParams(files: [file], subject: subject),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final log = networkLog;
    final curl = log?.toCurl(redactedHeaders: redactedHeaders);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.all(AppTraceTokens.gutterLg),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusXl),
              border: Border.all(color: p.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.share_outlined, size: 19, color: p.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Share & Export',
                        style: AppTraceTokens.titleLg(p.onSurface),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close,
                        size: 20,
                        color: p.onSurfaceVariant,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const SizedBox(height: AppTraceTokens.gutterSm),
                if (curl != null) ...[
                  _optionTile(
                    p,
                    icon: Icons.terminal,
                    title: 'Copy cURL',
                    subtitle: 'Paste directly into terminal or Postman',
                    onTap: () => _copy(context, 'cURL command', curl),
                  ),
                  _optionTile(
                    p,
                    icon: Icons.send_outlined,
                    title: 'Share cURL',
                    subtitle: 'Send cURL to Slack, email, or another app',
                    onTap: () => _shareText(context, curl),
                  ),
                ],
                _optionTile(
                  p,
                  icon: Icons.copy_all_outlined,
                  title: 'Copy as Text',
                  subtitle: 'Full formatted report to clipboard',
                  onTap: () => _copy(context, 'Report', _plainText()),
                ),
                _optionTile(
                  p,
                  icon: Icons.text_snippet_outlined,
                  title: 'Share as Text',
                  subtitle: 'Share readable summary with other apps',
                  onTap: () => _shareText(context, _plainText()),
                ),
                _optionTile(
                  p,
                  icon: Icons.data_object,
                  title: 'Share as JSON File',
                  subtitle: _fileName('json'),
                  onTap: () => _shareFile(
                    context,
                    content: _jsonText(),
                    fileName: _fileName('json'),
                    mimeType: 'application/json',
                  ),
                ),
                _optionTile(
                  p,
                  icon: Icons.description_outlined,
                  title: 'Share as Text File',
                  subtitle: _fileName('txt'),
                  onTap: () => _shareFile(
                    context,
                    content: _plainText(),
                    fileName: _fileName('txt'),
                    mimeType: 'text/plain',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionTile(
    AppTracePalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: p.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
              border: Border.all(
                color: p.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: p.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTraceTokens.labelMd(p.onSurface)),
                      Text(
                        subtitle,
                        style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: p.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
