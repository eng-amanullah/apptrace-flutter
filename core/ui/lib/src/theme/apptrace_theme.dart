import 'package:flutter/material.dart';

/// Semantic color tones matching the Inspector Hub design tokens.
enum AppTraceTone { success, warning, info, error }

/// Light and dark design tokens translated from the PulseTrace HTML prototype.
class AppTracePalette {
  final Brightness brightness;

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color primarySoft;

  final Color secondaryContainer;
  final Color onSecondaryContainer;

  final Color error;
  final Color errorSoft;

  final Color success;
  final Color successSoft;

  final Color warning;
  final Color warningSoft;

  final Color info;
  final Color infoSoft;

  final Color background;
  final Color surface;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;

  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  const AppTracePalette({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primarySoft,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.error,
    required this.errorSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.info,
    required this.infoSoft,
    required this.background,
    required this.surface,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
  });

  static const AppTracePalette light = AppTracePalette(
    brightness: Brightness.light,
    primary: Color(0xFF004CCD),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF0F62FE),
    onPrimaryContainer: Color(0xFFF3F3FF),
    primarySoft: Color(0xFFEFF4FF),
    secondaryContainer: Color(0xFFDBE1FF),
    onSecondaryContainer: Color(0xFF00174C),
    error: Color(0xFFBA1A1A),
    errorSoft: Color(0xFFFEF2F2),
    success: Color(0xFF047857),
    successSoft: Color(0xFFECFDF5),
    warning: Color(0xFFB45309),
    warningSoft: Color(0xFFFFFBEB),
    info: Color(0xFF0369A1),
    infoSoft: Color(0xFFF0F9FF),
    background: Color(0xFFF7F8FC),
    surface: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF2F3FF),
    surfaceContainer: Color(0xFFECEDFA),
    surfaceContainerHigh: Color(0xFFE1E1EE),
    onSurface: Color(0xFF191B24),
    onSurfaceVariant: Color(0xFF424656),
    outline: Color(0xFF737687),
    outlineVariant: Color(0xFFC3C6D8),
  );

  static const AppTracePalette dark = AppTracePalette(
    brightness: Brightness.dark,
    primary: Color(0xFFB4C5FF),
    onPrimary: Color(0xFF002979),
    primaryContainer: Color(0xFF0F62FE),
    onPrimaryContainer: Color(0xFFF3F3FF),
    primarySoft: Color(0xFF2D458A),
    secondaryContainer: Color(0xFF2D458A),
    onSecondaryContainer: Color(0xFFDBE1FF),
    error: Color(0xFFFFB4AB),
    errorSoft: Color(0xFF2F171A),
    success: Color(0xFF34D399),
    successSoft: Color(0xFF0F2922),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF2D220D),
    info: Color(0xFF38BDF8),
    infoSoft: Color(0xFF0F2433),
    background: Color(0xFF11131C),
    surface: Color(0xFF191B24),
    surfaceContainerLow: Color(0xFF1D1F28),
    surfaceContainer: Color(0xFF272A33),
    surfaceContainerHigh: Color(0xFF32343E),
    onSurface: Color(0xFFE1E1EE),
    onSurfaceVariant: Color(0xFFC3C6D8),
    outline: Color(0xFF8C90A2),
    outlineVariant: Color(0xFF424656),
  );

  Color toneFg(AppTraceTone tone) {
    switch (tone) {
      case AppTraceTone.success:
        return success;
      case AppTraceTone.warning:
        return warning;
      case AppTraceTone.info:
        return info;
      case AppTraceTone.error:
        return error;
    }
  }

  Color toneBg(AppTraceTone tone) {
    switch (tone) {
      case AppTraceTone.success:
        return successSoft;
      case AppTraceTone.warning:
        return warningSoft;
      case AppTraceTone.info:
        return infoSoft;
      case AppTraceTone.error:
        return errorSoft;
    }
  }

  static AppTracePalette of(BuildContext context, {ThemeMode? overrideMode}) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveMode = overrideMode ?? ThemeMode.system;
    final useDark =
        effectiveMode == ThemeMode.dark ||
        (effectiveMode == ThemeMode.system &&
            platformBrightness == Brightness.dark);
    return useDark ? dark : light;
  }

  bool get isDark => brightness == Brightness.dark;
}

/// Spacing & radius constants matching the Tailwind theme.
abstract final class AppTraceTokens {
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 24;

  static const double radiusSm = 6;
  static const double radiusDefault = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;

  static const Duration stateChange = Duration(milliseconds: 100);
  static const Duration surfaceEnter = Duration(milliseconds: 200);

  static const List<String> monoFallback = [
    'SF Mono',
    'Roboto Mono',
    'Menlo',
    'Courier New',
    'monospace',
  ];

  static TextStyle headlineMd(Color color) => TextStyle(
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle titleLg(Color color) => TextStyle(
    fontSize: 16,
    height: 22 / 16,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle titleMd(Color color) => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle bodyMd(Color color) => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle bodySm(Color color) => TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle labelMd(Color color) => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle labelSm(Color color) => TextStyle(
    fontSize: 12,
    height: 14 / 12,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle labelXs(Color color) => TextStyle(
    fontSize: 11,
    height: 12 / 11,
    letterSpacing: 0.3,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle monoMd(Color color) => TextStyle(
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
    color: color,
    fontFamilyFallback: monoFallback,
  );

  static TextStyle monoSm(Color color) => TextStyle(
    fontSize: 11,
    height: 16 / 11,
    fontWeight: FontWeight.w500,
    color: color,
    fontFamilyFallback: monoFallback,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
