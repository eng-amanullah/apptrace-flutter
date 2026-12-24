import 'package:flutter/material.dart';

import '../theme/apptrace_theme.dart';

/// Confirmation bottom sheet shown before clearing captured network logs and
/// trace events, matching `apptrace-android`'s `ClearFeedConfirmSheet`.
Future<bool?> showClearFeedConfirmSheet(
  BuildContext context, {
  required AppTracePalette palette,
  int logCount = 0,
  int eventCount = 0,
}) {
  final p = palette;
  final total = logCount + eventCount;

  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: p.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTraceTokens.radiusLg),
      ),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.delete_sweep_outlined, color: p.error, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Clear Inspector Feed?',
                  style: AppTraceTokens.titleMd(p.onSurface),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              total > 0
                  ? 'This will remove $total captured item(s) ($logCount HTTP, $eventCount events). Mock rules and database snapshots will not be affected.'
                  : 'Remove all captured network logs and trace events. Mock rules and database snapshots will not be affected.',
              style: AppTraceTokens.bodySm(p.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.onSurface,
                      side: BorderSide(color: p.outlineVariant),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTraceTokens.radiusSm,
                        ),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTraceTokens.radiusSm,
                        ),
                      ),
                    ),
                    child: const Text('Clear All'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
