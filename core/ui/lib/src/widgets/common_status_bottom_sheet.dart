import 'package:flutter/material.dart';

import '../theme/apptrace_theme.dart';

/// Reusable floating status bottom sheet matching `apptrace-android`'s
/// `CommonStatusBottomSheet` suite (`Success`, `Failed`, `Error`, `Warning`).
Future<bool?> showCommonStatusBottomSheet(
  BuildContext context, {
  required String title,
  required AppTraceTone tone,
  required IconData icon,
  required AppTracePalette palette,
  String? subtitle,
  String? message,
  String primaryLabel = 'OK',
  String? secondaryLabel,
  bool useErrorButtonColor = false,
  Widget? extraContent,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CommonStatusBottomSheet(
      title: title,
      subtitle: subtitle,
      message: message,
      tone: tone,
      icon: icon,
      palette: palette,
      primaryLabel: primaryLabel,
      secondaryLabel: secondaryLabel,
      useErrorButtonColor: useErrorButtonColor,
      extraContent: extraContent,
    ),
  );
}

Future<bool?> showCommonSuccessBottomSheet(
  BuildContext context, {
  required String title,
  required AppTracePalette palette,
  String? subtitle,
  String? message,
  String primaryLabel = 'Done',
  Widget? extraContent,
}) => showCommonStatusBottomSheet(
  context,
  title: title,
  subtitle: subtitle,
  message: message,
  tone: AppTraceTone.success,
  icon: Icons.check_circle_rounded,
  palette: palette,
  primaryLabel: primaryLabel,
  extraContent: extraContent,
);

Future<bool?> showCommonFailedBottomSheet(
  BuildContext context, {
  required String title,
  required AppTracePalette palette,
  String? subtitle,
  String? message,
  String primaryLabel = 'Retry',
  String? secondaryLabel = 'Close',
  Widget? extraContent,
}) => showCommonStatusBottomSheet(
  context,
  title: title,
  subtitle: subtitle,
  message: message,
  tone: AppTraceTone.error,
  icon: Icons.cancel_rounded,
  palette: palette,
  primaryLabel: primaryLabel,
  secondaryLabel: secondaryLabel,
  useErrorButtonColor: true,
  extraContent: extraContent,
);

Future<bool?> showCommonErrorBottomSheet(
  BuildContext context, {
  required String title,
  required AppTracePalette palette,
  String? subtitle,
  String? message,
  String primaryLabel = 'OK',
  String? secondaryLabel,
  Widget? extraContent,
}) => showCommonStatusBottomSheet(
  context,
  title: title,
  subtitle: subtitle,
  message: message,
  tone: AppTraceTone.error,
  icon: Icons.error_rounded,
  palette: palette,
  primaryLabel: primaryLabel,
  secondaryLabel: secondaryLabel,
  useErrorButtonColor: true,
  extraContent: extraContent,
);

Future<bool?> showCommonWarningBottomSheet(
  BuildContext context, {
  required String title,
  required AppTracePalette palette,
  String? subtitle,
  String? message,
  String primaryLabel = 'Continue',
  String? secondaryLabel = 'Cancel',
  bool useErrorButtonColor = false,
  Widget? extraContent,
}) => showCommonStatusBottomSheet(
  context,
  title: title,
  subtitle: subtitle,
  message: message,
  tone: AppTraceTone.warning,
  icon: Icons.warning_amber_rounded,
  palette: palette,
  primaryLabel: primaryLabel,
  secondaryLabel: secondaryLabel,
  useErrorButtonColor: useErrorButtonColor,
  extraContent: extraContent,
);

Future<bool?> showDeleteConfirmBottomSheet(
  BuildContext context, {
  required String title,
  required String message,
  required AppTracePalette palette,
  String confirmLabel = 'Delete',
}) => showCommonWarningBottomSheet(
  context,
  title: title,
  message: message,
  palette: palette,
  primaryLabel: confirmLabel,
  secondaryLabel: 'Cancel',
  useErrorButtonColor: true,
);

class _CommonStatusBottomSheet extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? message;
  final AppTraceTone tone;
  final IconData icon;
  final AppTracePalette palette;
  final String primaryLabel;
  final String? secondaryLabel;
  final bool useErrorButtonColor;
  final Widget? extraContent;

  const _CommonStatusBottomSheet({
    required this.title,
    required this.tone,
    required this.icon,
    required this.palette,
    required this.primaryLabel,
    this.subtitle,
    this.message,
    this.secondaryLabel,
    this.useErrorButtonColor = false,
    this.extraContent,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final accent = p.toneFg(tone);
    final accentBg = p.toneBg(tone);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.outlineVariant.withValues(alpha: 0.5)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x28000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: p.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppTraceTokens.titleLg(p.onSurface)),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: p.onSurfaceVariant,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Divider(
                height: 18,
                color: p.outlineVariant.withValues(alpha: 0.6),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accentBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 22, color: accent),
                  ),
                  if (message != null && message!.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message!,
                        style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                      ),
                    ),
                  ],
                ],
              ),
              if (extraContent != null) ...[
                const SizedBox(height: 12),
                extraContent!,
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (secondaryLabel != null && secondaryLabel!.isNotEmpty) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          side: BorderSide(color: p.outlineVariant),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          secondaryLabel!,
                          style: AppTraceTokens.labelMd(p.onSurface),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: useErrorButtonColor ? p.error : accent,
                        foregroundColor: p.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        primaryLabel,
                        style: AppTraceTokens.labelMd(p.onPrimary),
                      ),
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
}
