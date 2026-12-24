import 'package:flutter/material.dart';

import '../theme/apptrace_theme.dart';

/// Shared empty state used across Feed, Mocks, DB/Prefs, Details, and DevTools.
class CommonEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final AppTracePalette palette;
  final EdgeInsetsGeometry padding;

  const CommonEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.palette,
    this.subtitle,
    this.padding = const EdgeInsets.all(AppTraceTokens.gutterXl),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              shape: BoxShape.circle,
              border: Border.all(
                color: palette.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Icon(icon, size: 24, color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTraceTokens.titleMd(palette.onSurface),
            textAlign: TextAlign.center,
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: AppTraceTokens.bodySm(palette.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
