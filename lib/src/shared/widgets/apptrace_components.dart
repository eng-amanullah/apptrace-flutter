import 'package:flutter/material.dart';

import '../theme/apptrace_theme.dart';

/// Pill/rounded badge displaying a status code or event tag in a semantic tone.
class AppTraceToneBadge extends StatelessWidget {
  final String label;
  final AppTraceTone tone;
  final AppTracePalette palette;
  final bool pill;

  const AppTraceToneBadge({
    super.key,
    required this.label,
    required this.tone,
    required this.palette,
    this.pill = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: pill ? 8 : 7,
        vertical: pill ? 3 : 3,
      ),
      decoration: BoxDecoration(
        color: palette.toneBg(tone),
        borderRadius: BorderRadius.circular(
          pill ? 999 : AppTraceTokens.radiusSm,
        ),
      ),
      child: Text(
        label,
        style: AppTraceTokens.labelSm(palette.toneFg(tone))
            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}

/// Bordered, color-coded badge highlighting HTTP methods (`GET`, `POST`, etc.)
/// using familiar API-tool colors (Postman / Swagger convention).
class AppTraceMethodBadge extends StatelessWidget {
  final String method;
  final AppTracePalette palette;

  const AppTraceMethodBadge({
    super.key,
    required this.method,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final upper = method.toUpperCase();
    final Color fg;
    final Color bg;
    switch (upper) {
      case 'GET':
        fg = palette.info;
        bg = palette.infoSoft;
      case 'POST':
        fg = palette.success;
        bg = palette.successSoft;
      case 'PUT':
      case 'PATCH':
        fg = palette.warning;
        bg = palette.warningSoft;
      case 'DELETE':
        fg = palette.error;
        bg = palette.errorSoft;
      default:
        fg = palette.primary;
        bg = palette.primarySoft;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
        border: Border.all(
          color: fg.withValues(alpha: palette.isDark ? 0.55 : 0.45),
        ),
      ),
      child: Text(
        upper,
        style: AppTraceTokens.monoSm(fg)
            .copyWith(fontSize: 10, fontWeight: FontWeight.w700, height: 1.2),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Outlined square icon button used in the Inspector Hub sticky app bar.
class AppTraceHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final AppTracePalette palette;
  final bool active;

  const AppTraceHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.palette,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? palette.primarySoft : palette.surface,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
          onTap: onPressed,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
              border: Border.all(
                color: active ? palette.primary : palette.outlineVariant,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? palette.primary : palette.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill toggle switch matching the HTML prototype.
class AppTraceSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final AppTracePalette palette;

  const AppTraceSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppTraceTokens.stateChange,
          curve: Curves.easeOut,
          width: 40,
          height: 22,
          padding: const EdgeInsets.all(2),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? palette.primary : palette.outlineVariant,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: value ? palette.onPrimary : palette.surface,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Formatting helpers for timestamps, durations, and byte sizes.
abstract final class AppTraceFormat {
  static String time(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    final ms = dt.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  static String bytes(int? size) {
    if (size == null) return '—';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String duration(int? ms) {
    if (ms == null) return 'pending';
    if (ms < 1000) return '$ms ms';
    return '${(ms / 1000).toStringAsFixed(2)} s';
  }

  static String retentionLabel(Duration d) {
    if (d.inDays >= 7) return '7 Days';
    if (d.inHours >= 24) return '24 Hours';
    return '${d.inHours} Hour${d.inHours == 1 ? '' : 's'}';
  }
}
