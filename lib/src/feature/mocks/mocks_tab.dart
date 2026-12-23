import 'package:flutter/material.dart';

import '../../apptrace.dart';
import '../../core/l10n/apptrace_strings.dart';
import '../../domain/entities/mock_rule.dart';
import '../../shared/theme/apptrace_theme.dart';
import '../../shared/widgets/apptrace_components.dart';
import 'add_mock_rule_sheet.dart';

/// Tab 1: API Mock Engine matching `code copy 3.html` (`AppTrace - API Mocks (Minimal)`)
/// — clean flat surface list with hairline dividers and a 3-column row layout:
/// `[44px status | method + path + delay/size | enable switch]`.
class AppTraceMocksTab extends StatelessWidget {
  final AppTracePalette palette;
  final List<MockRule> rules;
  final EdgeInsetsGeometry? padding;
  final AppTraceStrings strings;

  const AppTraceMocksTab({
    super.key,
    required this.palette,
    required this.rules,
    this.padding,
    this.strings = AppTraceStrings.english,
  });

  Future<void> _openMockSheet(
    BuildContext context, {
    MockRule? existing,
  }) async {
    final rule = await showAddMockRuleSheet(
      context,
      palette: palette,
      initial: existing,
    );
    if (rule != null) {
      AppTrace.instance.mockStore.upsert(rule);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final activeCount = rules.where((r) => r.enabled).length;
    final dividerColor = p.outlineVariant.withValues(alpha: 0.6);

    return ColoredBox(
      color: p.surface,
      child: ListView(
        padding: padding ?? const EdgeInsets.only(bottom: 24),
        children: [
          // Minimal header bar matching code copy 3.html
          Container(
            color: p.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTraceTokens.gutterLg,
              vertical: AppTraceTokens.gutterMd,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.mockEngineTitle,
                        style: AppTraceTokens.titleMd(p.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$activeCount of ${rules.length} ${s.activeSuffix}',
                        style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openMockSheet(context),
                  icon: const Icon(Icons.add, size: 17),
                  label: Text(s.newRule),
                  style: FilledButton.styleFrom(
                    backgroundColor: p.primary,
                    foregroundColor: p.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: AppTraceTokens.labelSm(p.onPrimary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTraceTokens.radiusSm,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: dividerColor),
          if (rules.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppTraceTokens.gutterXl),
              child: Column(
                children: [
                  Icon(Icons.data_object, size: 32, color: p.onSurfaceVariant),
                  const SizedBox(height: 8),
                  Text(
                    s.noMockRules,
                    style: AppTraceTokens.titleMd(p.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.noMockRulesHint,
                    style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < rules.length; i++) ...[
              if (i > 0) Divider(height: 1, color: dividerColor),
              _buildMockRow(context, p, rules[i]),
            ],
        ],
      ),
    );
  }

  Widget _buildMockRow(
    BuildContext context,
    AppTracePalette p,
    MockRule rule,
  ) {
    final statusColor = rule.statusCode >= 500
        ? p.error
        : rule.statusCode >= 400
        ? p.warning
        : p.success;

    return InkWell(
      onTap: () => _openMockSheet(context, existing: rule),
      onLongPress: () => AppTrace.removeMockRule(rule.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTraceTokens.gutterLg,
          vertical: AppTraceTokens.gutterMd,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 44,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${rule.statusCode}',
                  style: AppTraceTokens.titleLg(statusColor),
                ),
              ),
            ),
            const SizedBox(width: AppTraceTokens.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${rule.method.toUpperCase()} ${rule.pathPattern}',
                    style: AppTraceTokens.titleMd(p.onSurface),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Delay ${rule.delayMs} ms • ${AppTraceFormat.bytes(rule.responseBody.length)}',
                    style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTraceTokens.gutterSm),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: AppTraceSwitch(
                value: rule.enabled,
                palette: p,
                onChanged: (_) => AppTrace.toggleMockRule(rule.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
