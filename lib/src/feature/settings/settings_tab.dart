import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';
import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';
import 'package:apptrace_flutter/src/feature/devtools/apptrace_feature_devtools.dart';

/// Tab 3: Flat minimal preference list matching `apptrace-android`'s
/// `SettingsContent.kt` — uppercase section headers, hairline dividers, and
/// `palette.surface` background.
class AppTraceSettingsTab extends ConsumerWidget {
  final AppTracePalette palette;
  final AppTraceSettings settings;
  final EdgeInsetsGeometry? padding;

  const AppTraceSettingsTab({
    super.key,
    required this.palette,
    required this.settings,
    this.padding,
  });

  int _nearestBodyLimit(int current) {
    if (current >= 1024 * 1024) return 1024 * 1024;
    if (current >= 250 * 1024) return 250 * 1024;
    return 100 * 1024;
  }

  String _formatRetention(Duration d) {
    if (d.inDays >= 1) return '${d.inDays}d';
    if (d.inHours >= 1) return '${d.inHours}h';
    return '${d.inMinutes}m';
  }

  String _formatGrace(int seconds) {
    if (seconds <= 0) return '0s';
    if (seconds < 60) return '${seconds}s';
    return '${(seconds / 60).round()}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette;
    final config = ref.watch(appTraceConfigProvider);
    final settingsController = ref.read(appTraceSettingsProvider.notifier);
    final configController = ref.read(appTraceConfigProvider.notifier);
    final s = AppTraceStrings.of(settings.language);
    final dividerColor = p.outlineVariant.withValues(alpha: 0.6);

    return ColoredBox(
      color: p.surface,
      child: ListView(
        padding: padding ?? const EdgeInsets.only(bottom: 24),
        children: [
          // THEME & APPEARANCE
          _sectionHeader(p, s.themeTitle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: _segmentPill(
                    p,
                    label: s.themeLight,
                    icon: Icons.light_mode_outlined,
                    selected: settings.themeMode == ThemeMode.light,
                    onTap: () => settingsController.update(
                      (c) => c.copyWith(themeMode: ThemeMode.light),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _segmentPill(
                    p,
                    label: s.themeDark,
                    icon: Icons.dark_mode_outlined,
                    selected: settings.themeMode == ThemeMode.dark,
                    onTap: () => settingsController.update(
                      (c) => c.copyWith(themeMode: ThemeMode.dark),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _segmentPill(
                    p,
                    label: s.themeSystem,
                    icon: Icons.smartphone_outlined,
                    selected: settings.themeMode == ThemeMode.system,
                    onTap: () => settingsController.update(
                      (c) => c.copyWith(themeMode: ThemeMode.system),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _divider(dividerColor),
          _switchRow(
            p,
            title: s.compactDensityTitle,
            subtitle: s.compactDensitySubtitle,
            value: settings.compactDensity,
            onChanged: (v) =>
                settingsController.update((c) => c.copyWith(compactDensity: v)),
          ),
          _divider(dividerColor),

          // LANGUAGE
          _sectionHeader(p, s.languageTitle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < AppTraceLanguage.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _segmentPill(
                      p,
                      label: AppTraceLanguage.values[i].label,
                      icon: Icons.translate,
                      selected:
                          settings.language == AppTraceLanguage.values[i],
                      onTap: () => settingsController.update(
                        (c) => c.copyWith(language: AppTraceLanguage.values[i]),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _divider(dividerColor),

          // LAUNCHER & NOTIFICATION
          _sectionHeader(p, s.launcherTitle),
          _switchRow(
            p,
            title: s.floatingBubbleTitle,
            subtitle: s.floatingBubbleSubtitle,
            value: settings.floatingBubbleEnabled,
            onChanged: (v) => settingsController.update(
              (c) => c.copyWith(floatingBubbleEnabled: v),
            ),
          ),
          _divider(dividerColor),
          _switchRow(
            p,
            title: s.persistentNotifTitle,
            subtitle: s.persistentNotifSubtitle,
            value: settings.persistentNotificationEnabled,
            onChanged: (v) => settingsController.update(
              (c) => c.copyWith(persistentNotificationEnabled: v),
            ),
          ),
          _divider(dividerColor),
          _switchRow(
            p,
            title: s.vibrateOnAlertTitle,
            subtitle: s.vibrateOnAlertSubtitle,
            value: settings.vibrateOnAlert,
            onChanged: (v) =>
                settingsController.update((c) => c.copyWith(vibrateOnAlert: v)),
          ),
          _divider(dividerColor),
          _dropdownRow<BubbleDockPosition>(
            p,
            label: s.bubbleDockPosition,
            value: settings.bubbleDockPosition,
            items: BubbleDockPosition.values,
            itemLabel: (pos) => pos.label,
            onChanged: (pos) {
              if (pos != null) {
                settingsController.update(
                  (c) => c.copyWith(bubbleDockPosition: pos),
                );
              }
            },
          ),
          _divider(dividerColor),

          // CAPTURE & PRIVACY
          _sectionHeader(p, s.capturePrivacyTitle),
          _dropdownRow<Duration>(
            p,
            label: s.retentionPeriod,
            value: settings.retentionPeriod,
            items: const [
              Duration(minutes: 5),
              Duration(minutes: 15),
              Duration(minutes: 30),
              Duration(hours: 1),
              Duration(hours: 24),
              Duration(days: 7),
            ],
            itemLabel: _formatRetention,
            onChanged: (d) {
              if (d != null) {
                settingsController.update((c) => c.copyWith(retentionPeriod: d));
              }
            },
          ),
          _divider(dividerColor),
          _actionRow(
            p,
            title: s.pruneExpired,
            subtitle: 'Remove logs and events older than retention window',
            trailingLabel: s.clearFeed,
            trailingColor: p.primary,
            onTap: () {
              final removed = settingsController.pruneExpiredLogs();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      removed == 0
                          ? 'No expired items to prune.'
                          : 'Pruned $removed expired item(s).',
                    ),
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            },
          ),
          _divider(dividerColor),
          _dropdownRow<int>(
            p,
            label: s.maxBodyLength,
            value: _nearestBodyLimit(config.maxBodyLength),
            items: const [100 * 1024, 250 * 1024, 1024 * 1024],
            itemLabel: (val) =>
                val >= 1024 * 1024 ? '1 MB' : '${(val / 1024).round()} KB',
            onChanged: (val) {
              if (val != null) {
                configController.update((c) => c.copyWith(maxBodyLength: val));
              }
            },
          ),
          _divider(dividerColor),
          _dropdownRow<int>(
            p,
            label: s.anrWatchdog,
            value: settings.anrThresholdMs,
            items: const [1000, 2000, 3000, 5000, 10000],
            itemLabel: (ms) => '${(ms / 1000).round()}s',
            onChanged: (ms) {
              if (ms != null) {
                settingsController.update((c) => c.copyWith(anrThresholdMs: ms));
              }
            },
          ),
          _divider(dividerColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.redactedHeaders,
                  style: AppTraceTokens.labelMd(p.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  config.redactedHeaders.join(', '),
                  style: AppTraceTokens.monoSm(p.warning),
                ),
              ],
            ),
          ),
          _divider(dividerColor),

          // SECURITY (BIOMETRIC LOCK)
          _sectionHeader(p, s.biometricLockTitle),
          _switchRow(
            p,
            title: s.biometricLockTitle,
            subtitle: s.biometricLockSubtitle,
            value: settings.biometricLockEnabled,
            onChanged: (v) => settingsController.update(
              (c) => c.copyWith(biometricLockEnabled: v),
            ),
          ),
          if (settings.biometricLockEnabled) ...[
            _divider(dividerColor),
            _dropdownRow<int>(
              p,
              label: s.gracePeriod,
              value: settings.biometricGraceSeconds,
              items: const [0, 30, 60, 120, 300, 900],
              itemLabel: _formatGrace,
              onChanged: (sec) {
                if (sec != null) {
                  settingsController.update(
                    (c) => c.copyWith(biometricGraceSeconds: sec),
                  );
                }
              },
            ),
          ],
          _divider(dividerColor),

          // DEVICE STUDIO
          _sectionHeader(p, s.deviceStudio),
          _actionRow(
            p,
            title: s.deviceStudio,
            subtitle: 'Logs (Logcat), Live Profiler & Memory Leaks tracker',
            trailingLabel: 'Open',
            trailingColor: p.primary,
            onTap: () => AppTraceDeviceStudioScreen.open(context, p),
          ),
          _divider(dividerColor),
        ],
      ),
    );
  }

  Widget _sectionHeader(AppTracePalette p, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        title.toUpperCase(),
        style: AppTraceTokens.labelXs(p.primary).copyWith(letterSpacing: 0.8),
      ),
    );
  }

  Widget _divider(Color color) => Divider(height: 1, thickness: 1, color: color);

  Widget _segmentPill(
    AppTracePalette p, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? p.primarySoft : p.background,
      borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
            border: Border.all(color: selected ? p.primary : p.outlineVariant),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? p.primary : p.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTraceTokens.labelSm(
                  selected ? p.primary : p.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchRow(
    AppTracePalette p, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTraceTokens.labelMd(p.onSurface)),
                const SizedBox(height: 1),
                Text(subtitle, style: AppTraceTokens.bodySm(p.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppTraceSwitch(value: value, onChanged: onChanged, palette: p),
        ],
      ),
    );
  }

  Widget _dropdownRow<T>(
    AppTracePalette p, {
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    final safeValue = items.contains(value) ? value : items.first;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: AppTraceTokens.labelMd(p.onSurface)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: p.background,
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
              border: Border.all(color: p.outlineVariant),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: safeValue,
                isDense: true,
                dropdownColor: p.surface,
                style: AppTraceTokens.labelSm(p.onSurface),
                items: items
                    .map(
                      (e) => DropdownMenuItem<T>(
                        value: e,
                        child: Text(itemLabel(e)),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow(
    AppTracePalette p, {
    required String title,
    required String subtitle,
    required String trailingLabel,
    required Color trailingColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTraceTokens.labelMd(p.onSurface)),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailingLabel,
              style: AppTraceTokens.labelSm(trailingColor),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 18, color: p.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
