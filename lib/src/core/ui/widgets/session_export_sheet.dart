import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

import '../theme/apptrace_theme.dart';

/// Opens a bottom sheet to export the entire captured session for QA, backend,
/// and developer debugging (HAR 1.2, JSON bundle, or QA summary report).
Future<void> showAppTraceSessionExportSheet(
  BuildContext context, {
  required AppTracePalette palette,
  required List<NetworkLog> logs,
  required List<TraceEvent> events,
  String appName = 'AppTraceCore',
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _SessionExportSheet(
      palette: palette,
      logs: logs,
      events: events,
      appName: appName,
    ),
  );
}

class _SessionExportSheet extends StatelessWidget {
  final AppTracePalette palette;
  final List<NetworkLog> logs;
  final List<TraceEvent> events;
  final String appName;

  const _SessionExportSheet({
    required this.palette,
    required this.logs,
    required this.events,
    required this.appName,
  });

  String _timestampSlug() {
    final now = DateTime.now().toUtc();
    String p2(int n) => n.toString().padLeft(2, '0');
    return '${now.year}${p2(now.month)}${p2(now.day)}_${p2(now.hour)}${p2(now.minute)}';
  }

  Future<void> _shareFile(
    BuildContext context, {
    required String content,
    required String fileName,
    required String mimeType,
    required String subject,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    final file = XFile.fromData(bytes, name: fileName, mimeType: mimeType);
    Navigator.of(context).pop();
    await SharePlus.instance.share(
      ShareParams(files: [file], subject: subject),
    );
  }

  Future<void> _copySummary(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('QA bug report summary copied to clipboard'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final stamp = _timestampSlug();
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
                    Icon(
                      Icons.file_upload_outlined,
                      size: 19,
                      color: p.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Export Session',
                            style: AppTraceTokens.titleLg(p.onSurface),
                          ),
                          Text(
                            '${logs.length} API calls · ${events.length} events/crashes/ANRs',
                            style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                          ),
                        ],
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
                _option(
                  p,
                  icon: Icons.public,
                  title: 'Export HAR 1.2 (.har)',
                  subtitle: 'Open in Chrome DevTools, Charles, Postman',
                  onTap: () => _shareFile(
                    context,
                    content: HarFormatter.toHar(logs, creatorName: appName),
                    fileName: 'apptrace_session_$stamp.har',
                    mimeType: 'application/json',
                    subject: '$appName HAR Export',
                  ),
                ),
                _option(
                  p,
                  icon: Icons.data_object,
                  title: 'Export Full Session (.json)',
                  subtitle: 'All HTTP logs + crashes + ANRs + events',
                  onTap: () => _shareFile(
                    context,
                    content: HarFormatter.toSessionJson(
                      logs: logs,
                      events: events,
                      appName: appName,
                    ),
                    fileName: 'apptrace_session_$stamp.json',
                    mimeType: 'application/json',
                    subject: '$appName Session JSON',
                  ),
                ),
                _option(
                  p,
                  icon: Icons.bug_report_outlined,
                  title: 'Share QA Bug Summary',
                  subtitle: 'Compact report for Slack, Jira, or email',
                  onTap: () => _shareFile(
                    context,
                    content: HarFormatter.toQaSummary(
                      logs: logs,
                      events: events,
                      appName: appName,
                    ),
                    fileName: 'apptrace_qa_report_$stamp.txt',
                    mimeType: 'text/plain',
                    subject: '$appName QA Bug Report',
                  ),
                ),
                _option(
                  p,
                  icon: Icons.copy_all_outlined,
                  title: 'Copy QA Summary',
                  subtitle: 'Copy text report directly to clipboard',
                  onTap: () => _copySummary(
                    context,
                    HarFormatter.toQaSummary(
                      logs: logs,
                      events: events,
                      appName: appName,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _option(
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
