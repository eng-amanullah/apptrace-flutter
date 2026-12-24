import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';
import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';

/// Opens the modal bottom sheet to add or edit an API [MockRule].
Future<MockRule?> showAddMockRuleSheet(
  BuildContext context, {
  required AppTracePalette palette,
  MockRule? initial,
  List<MockRule> allRules = const [],
}) {
  return showModalBottomSheet<MockRule>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddMockRuleSheet(
      palette: palette,
      initial: initial,
      allRules: allRules,
    ),
  );
}

class _AddMockRuleSheet extends StatefulWidget {
  final AppTracePalette palette;
  final MockRule? initial;
  final List<MockRule> allRules;

  const _AddMockRuleSheet({
    required this.palette,
    this.initial,
    this.allRules = const [],
  });

  @override
  State<_AddMockRuleSheet> createState() => _AddMockRuleSheetState();
}

class _AddMockRuleSheetState extends State<_AddMockRuleSheet> {
  static const List<String> _methods = [
    'GET',
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
    'ANY',
  ];

  late String _method;
  late bool _enabled;
  late bool _showTree;
  late final TextEditingController _statusController;
  late final TextEditingController _delayController;
  late final TextEditingController _pathController;
  late final TextEditingController _bodyController;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _method = init?.method.toUpperCase() ?? 'GET';
    if (!_methods.contains(_method)) _method = 'GET';
    _enabled = init?.enabled ?? false;
    _showTree = false;
    _statusController = TextEditingController(
      text: '${init?.statusCode ?? 200}',
    );
    _delayController = TextEditingController(text: '${init?.delayMs ?? 0}');
    _pathController = TextEditingController(text: init?.pathPattern ?? '');
    _bodyController = TextEditingController(
      text: init?.responseBody ?? '{\n  "mocked": true\n}',
    );
    _statusController.addListener(_onChanged);
    _delayController.addListener(_onChanged);
    _pathController.addListener(_onChanged);
    _bodyController.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _statusController.dispose();
    _delayController.dispose();
    _pathController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  bool get _isValid {
    final path = _pathController.text.trim();
    final status = int.tryParse(_statusController.text.trim());
    final rawDelay = _delayController.text.trim();
    final delayOk = rawDelay.isEmpty || ((int.tryParse(rawDelay) ?? -1) >= 0);
    return path.isNotEmpty &&
        status != null &&
        status >= 100 &&
        status <= 599 &&
        delayOk;
  }

  Object? _parseJsonOrNull(String raw) {
    final trimmed = raw.trim();
    if (!(trimmed.startsWith('{') || trimmed.startsWith('['))) return null;
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save() async {
    if (!_isValid) return;
    final status = int.parse(_statusController.text.trim());
    final delay = int.tryParse(_delayController.text.trim()) ?? 0;
    final path = _pathController.text.trim();
    final body = _bodyController.text;

    final rule = MockRule(
      id: widget.initial?.id ?? 'mock_${AppTraceCore.instance.nextId()}',
      enabled: _enabled,
      method: _method,
      pathPattern: path,
      statusCode: status,
      delayMs: delay,
      responseBody: body,
    );

    if (rule.enabled) {
      final conflicts = MockRule.findConflictingActive(rule, widget.allRules);
      if (conflicts.isNotEmpty) {
        final confirmed = await showMockConflictBottomSheet(
          context,
          targetRule: rule,
          conflictingRules: conflicts,
          palette: widget.palette,
        );
        if (confirmed != true || !mounted) return;
      }
    }
    if (mounted) Navigator.of(context).pop(rule);
  }

  InputDecoration _inputDecoration(String hint) {
    final p = widget.palette;
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTraceTokens.monoSm(p.onSurfaceVariant),
      filled: true,
      fillColor: p.background,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusDefault),
        borderSide: BorderSide(color: p.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusDefault),
        borderSide: BorderSide(color: p.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusDefault),
        borderSide: BorderSide(color: p.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final parsedJson = _parseJsonOrNull(_bodyController.text);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(AppTraceTokens.gutterLg),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusXl),
              border: Border.all(color: p.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.initial == null
                              ? 'New Mock Rule'
                              : 'Edit Mock Rule',
                          style: AppTraceTokens.titleLg(p.onSurface),
                        ),
                      ),
                      AppTraceSwitch(
                        value: _enabled,
                        palette: p,
                        onChanged: (v) => setState(() => _enabled = v),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: p.onSurfaceVariant,
                        ),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTraceTokens.gutterMd),
                  // Selectable Method Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final m in _methods)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                m,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _method == m
                                      ? p.onPrimary
                                      : p.onSurfaceVariant,
                                ),
                              ),
                              selected: _method == m,
                              selectedColor: p.primary,
                              backgroundColor: p.surfaceContainer,
                              showCheckmark: false,
                              side: BorderSide.none,
                              onSelected: (_) => setState(() => _method = m),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTraceTokens.gutterSm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _statusController,
                          keyboardType: TextInputType.number,
                          style: AppTraceTokens.monoSm(p.onSurface),
                          decoration: _inputDecoration('Status (100-599)'),
                        ),
                      ),
                      const SizedBox(width: AppTraceTokens.gutterSm),
                      Expanded(
                        child: TextField(
                          controller: _delayController,
                          keyboardType: TextInputType.number,
                          style: AppTraceTokens.monoSm(p.onSurface),
                          decoration: _inputDecoration('Delay ms'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTraceTokens.gutterSm),
                  TextField(
                    controller: _pathController,
                    style: AppTraceTokens.monoSm(p.onSurface),
                    decoration: _inputDecoration('/v2/endpoint (required)'),
                  ),
                  const SizedBox(height: AppTraceTokens.gutterMd),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Response Body',
                        style: AppTraceTokens.labelSm(p.onSurfaceVariant),
                      ),
                      if (parsedJson != null)
                        Row(
                          children: [
                            _modeChip(
                              p,
                              label: 'Tree',
                              selected: _showTree,
                              left: true,
                              onTap: () => setState(() => _showTree = true),
                            ),
                            _modeChip(
                              p,
                              label: 'Raw',
                              selected: !_showTree,
                              left: false,
                              onTap: () => setState(() => _showTree = false),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_showTree && parsedJson != null)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: SingleChildScrollView(
                        child: AppTracePayloadBodyCard(
                          title: 'Response Body',
                          rawBody: _bodyController.text,
                          palette: p,
                        ),
                      ),
                    )
                  else
                    TextField(
                      controller: _bodyController,
                      maxLines: 5,
                      style: AppTraceTokens.monoSm(p.onSurface),
                      decoration: _inputDecoration('{"mocked": true}'),
                    ),
                  const SizedBox(height: AppTraceTokens.gutterLg),
                  FilledButton(
                    onPressed: _isValid ? _save : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.primary,
                      foregroundColor: p.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTraceTokens.radiusDefault,
                        ),
                      ),
                    ),
                    child: Text(
                      widget.initial == null ? 'Save Rule' : 'Update Rule',
                      style: AppTraceTokens.labelMd(
                        _isValid ? p.onPrimary : p.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeChip(
    AppTracePalette p, {
    required String label,
    required bool selected,
    required bool left,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? p.primary : p.surface,
          borderRadius: BorderRadius.horizontal(
            left: left ? const Radius.circular(8) : Radius.zero,
            right: left ? Radius.zero : const Radius.circular(8),
          ),
          border: Border.all(color: selected ? p.primary : p.outlineVariant),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? p.onPrimary : p.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
