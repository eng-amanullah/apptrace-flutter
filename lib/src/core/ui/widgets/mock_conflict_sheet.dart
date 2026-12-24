import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';
import 'package:flutter/material.dart';

import '../theme/apptrace_theme.dart';
import 'common_status_bottom_sheet.dart';

/// Warning bottom sheet displayed when enabling a mock rule that conflicts with
/// another currently active mock rule on the same normalized endpoint path.
Future<bool?> showMockConflictBottomSheet(
  BuildContext context, {
  required MockRule targetRule,
  required List<MockRule> conflictingRules,
  required AppTracePalette palette,
}) {
  return showCommonWarningBottomSheet(
    context,
    title: 'Only one mock can be active',
    subtitle: 'Only one mocked response can be sent per endpoint at a time.',
    message:
        'Enabling this mock will disable the currently active mock for the same endpoint:',
    palette: palette,
    primaryLabel: 'Switch mock',
    secondaryLabel: 'Cancel',
    extraContent: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final active in conflictingRules) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: palette.warning.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CURRENTLY ACTIVE • HTTP ${active.statusCode}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.warning,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${active.method.toUpperCase()} ${active.pathPattern}',
                  style: AppTraceTokens.monoSm(palette.onSurface),
                ),
              ],
            ),
          ),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: palette.primary.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'REPLACE WITH • HTTP ${targetRule.statusCode}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: palette.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${targetRule.method.toUpperCase()} ${targetRule.pathPattern}',
                style: AppTraceTokens.monoSm(palette.onSurface),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
