import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';
import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

import 'add_mock_rule_sheet.dart';

/// API Mocks tab matching `apptrace-android` 1:1:
/// - Endpoint-grouped collapsible cards (collapsed by default; expanded when active)
/// - Strictly one active mock per endpoint path regardless of HTTP method
/// - Long-press multi-select with single `All`/`Clear` toggle (group-scoped),
///   `Delete` confirmation warning bottom sheet, and back-press to exit selection mode.
class AppTraceMocksTab extends ConsumerStatefulWidget {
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

  @override
  ConsumerState<AppTraceMocksTab> createState() => _AppTraceMocksTabState();
}

class _AppTraceMocksTabState extends ConsumerState<AppTraceMocksTab> {
  final Map<String, bool> _expandedOverrides = {};
  Set<String> _selectedIds = {};

  bool get _inSelectionMode => _selectedIds.isNotEmpty;

  @override
  void didUpdateWidget(covariant AppTraceMocksTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIds.isNotEmpty) {
      final validIds = widget.rules.map((r) => r.id).toSet();
      final pruned = _selectedIds.intersection(validIds);
      if (pruned.length != _selectedIds.length) {
        _selectedIds = pruned;
      }
    }
  }

  List<List<MockRule>> _groupByEndpoint(List<MockRule> rules) {
    final map = <String, List<MockRule>>{};
    for (final rule in rules) {
      final key = rule.pathPattern.trim().toLowerCase();
      map.putIfAbsent(key, () => []).add(rule);
    }
    return map.values.toList(growable: false);
  }

  Future<void> _openMockSheet({MockRule? existing}) async {
    final rule = await showAddMockRuleSheet(
      context,
      palette: widget.palette,
      initial: existing,
      allRules: widget.rules,
    );
    if (rule != null && mounted) {
      final controller = ref.read(mockRulesControllerProvider);
      if (rule.enabled) {
        final conflicts = MockRule.findConflictingActive(rule, widget.rules);
        for (final active in conflicts) {
          controller.toggle(active.id);
        }
      }
      controller.upsert(rule);
    }
  }

  Future<void> _handleToggleRule(MockRule rule, bool wantEnabled) async {
    final controller = ref.read(mockRulesControllerProvider);
    if (!wantEnabled) {
      controller.toggle(rule.id);
      return;
    }
    final conflicts = MockRule.findConflictingActive(rule, widget.rules);
    if (conflicts.isEmpty) {
      controller.toggle(rule.id);
      return;
    }
    final confirmed = await showMockConflictBottomSheet(
      context,
      targetRule: rule,
      conflictingRules: conflicts,
      palette: widget.palette,
    );
    if (confirmed == true && mounted) {
      for (final active in conflicts) {
        controller.toggle(active.id);
      }
      controller.toggle(rule.id);
    }
  }

  Future<void> _confirmDeleteSelected() async {
    final count = _selectedIds.length;
    if (count == 0) return;
    final confirmed = await showDeleteConfirmBottomSheet(
      context,
      title: 'Delete $count mock ${count == 1 ? 'rule' : 'rules'}?',
      message:
          'This will permanently remove the selected mock ${count == 1 ? 'rule' : 'rules'}.',
      palette: widget.palette,
    );
    if (confirmed == true && mounted) {
      final controller = ref.read(mockRulesControllerProvider);
      for (final id in _selectedIds) {
        controller.remove(id);
      }
      setState(() => _selectedIds = {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final s = widget.strings;
    final rules = widget.rules;
    final groups = _groupByEndpoint(rules);
    final activeCount = rules.where((r) => r.enabled).length;
    final dividerColor = p.outlineVariant.withValues(alpha: 0.6);

    final activeGroupIds = groups
        .where((g) => g.any((r) => _selectedIds.contains(r.id)))
        .expand((g) => g.map((r) => r.id))
        .toSet();
    final allInGroupSelected =
        activeGroupIds.isNotEmpty && _selectedIds.containsAll(activeGroupIds);

    return PopScope(
      canPop: !_inSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _inSelectionMode) {
          setState(() => _selectedIds = {});
        }
      },
      child: ColoredBox(
        color: p.surface,
        child: ListView(
          padding: widget.padding ?? const EdgeInsets.only(bottom: 24),
          children: [
            // Summary or selection bar
            Container(
              color: p.surfaceContainerLow,
              padding: EdgeInsets.symmetric(
                horizontal: AppTraceTokens.gutterLg,
                vertical: _inSelectionMode ? 6 : 10,
              ),
              child: _inSelectionMode
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_selectedIds.length} selected',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.primary,
                          ),
                        ),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _selectedIds = allInGroupSelected
                                      ? {}
                                      : activeGroupIds;
                                });
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                allInGroupSelected ? 'Clear' : 'All',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: allInGroupSelected
                                      ? p.onSurfaceVariant
                                      : p.primary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _confirmDeleteSelected,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Delete',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$activeCount active • ${rules.length} rules',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: p.onSurfaceVariant,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _openMockSheet(),
                          icon: Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: p.primary,
                          ),
                          label: Text(
                            s.newRule,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.primary,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
            ),
            Divider(height: 1, color: dividerColor),
            if (groups.isEmpty)
              CommonEmptyState(
                icon: Icons.science_rounded,
                title: s.noMockRules,
                subtitle: s.noMockRulesHint,
                palette: p,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 48,
                ),
              )
            else
              for (final group in groups) _buildEndpointCard(p, group),
          ],
        ),
      ),
    );
  }

  Widget _buildEndpointCard(AppTracePalette p, List<MockRule> group) {
    final groupKey = group.first.pathPattern.trim().toLowerCase();
    final endpointPath = group.first.pathPattern.trim();
    final groupActiveCount = group.where((r) => r.enabled).length;
    final hasActiveRule = groupActiveCount > 0;
    final isExpanded = _expandedOverrides[groupKey] ?? hasActiveRule;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasActiveRule
              ? p.primary.withValues(alpha: 0.45)
              : p.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() => _expandedOverrides[groupKey] = !isExpanded);
            },
            child: Container(
              color: p.surfaceContainerLow,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      endpointPath,
                      style: AppTraceTokens.monoMd(
                        p.onSurface,
                      ).copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hasActiveRule
                        ? '$groupActiveCount active • ${group.length}'
                        : '${group.length} ${group.length == 1 ? 'rule' : 'rules'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: hasActiveRule ? p.primary : p.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: p.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: p.outlineVariant.withValues(alpha: 0.6)),
            for (var i = 0; i < group.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  color: p.outlineVariant.withValues(alpha: 0.5),
                ),
              _buildMockRow(p, group[i]),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildMockRow(AppTracePalette p, MockRule rule) {
    final isSelected = _selectedIds.contains(rule.id);
    final statusColor = !rule.enabled
        ? p.onSurfaceVariant
        : rule.statusCode >= 500
        ? p.error
        : rule.statusCode >= 400
        ? p.warning
        : p.success;
    final bgColor = isSelected
        ? p.primary.withValues(alpha: p.isDark ? 0.22 : 0.10)
        : rule.enabled
        ? p.surface
        : p.surface.withValues(alpha: 0.6);

    void toggleSelection() {
      setState(() {
        final next = Set<String>.from(_selectedIds);
        if (!next.add(rule.id)) next.remove(rule.id);
        _selectedIds = next;
      });
    }

    return ColoredBox(
      color: bgColor,
      child: InkWell(
        onTap: () {
          if (_inSelectionMode) {
            toggleSelection();
          } else {
            _openMockSheet(existing: rule);
          }
        },
        onLongPress: toggleSelection,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  '${rule.statusCode}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.method.toUpperCase(),
                      style: AppTraceTokens.monoMd(
                        rule.enabled && rule.statusCode >= 400
                            ? statusColor
                            : p.onSurface,
                      ).copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Delay ${rule.delayMs} ms • ${AppTraceFormat.bytes(rule.responseBody.length)} • ${rule.enabled ? 'Active' : 'Paused'}',
                      style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppTraceSwitch(
                value: rule.enabled,
                palette: p,
                onChanged: (next) => _handleToggleRule(rule, next),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
