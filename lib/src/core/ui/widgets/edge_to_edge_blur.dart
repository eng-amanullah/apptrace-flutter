import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/apptrace_theme.dart';

/// Applies edge-to-edge system bar styling and renders a frosted blur strip
/// behind the status bar so scrolling content does not clash with system icons.
class AppTraceEdgeToEdge extends StatelessWidget {
  final AppTracePalette palette;
  final Widget child;
  final double blurSigma;

  const AppTraceEdgeToEdge({
    super.key,
    required this.palette,
    required this.child,
    this.blurSigma = 16,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final iconBrightness = palette.isDark ? Brightness.light : Brightness.dark;
    final iosBrightness = palette.isDark ? Brightness.dark : Brightness.light;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: iosBrightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: iconBrightness,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Stack(
        children: [
          child,
          if (topInset > 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset,
              child: IgnorePointer(
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: blurSigma,
                      sigmaY: blurSigma,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            palette.surface.withValues(alpha: 0.88),
                            palette.surface.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Frosted glass container used for sticky headers so content scrolling behind
/// them blurs smoothly edge-to-edge.
class AppTraceBlurredHeader extends StatelessWidget {
  final AppTracePalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double blurSigma;

  const AppTraceBlurredHeader({
    super.key,
    required this.palette,
    required this.child,
    required this.padding,
    this.blurSigma = 16,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: EdgeInsets.only(top: topInset).add(padding),
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: 0.84),
            border: Border(bottom: BorderSide(color: palette.outlineVariant)),
          ),
          child: child,
        ),
      ),
    );
  }
}
