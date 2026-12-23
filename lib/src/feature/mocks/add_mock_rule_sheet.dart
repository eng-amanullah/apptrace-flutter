import 'package:flutter/material.dart';

import '../../apptrace.dart';
import '../../domain/entities/mock_rule.dart';
import '../../shared/theme/apptrace_theme.dart';

/// Opens the modal bottom sheet to add a new API [MockRule].
Future<MockRule?> showAddMockRuleSheet(
  BuildContext context, {
  required AppTracePalette palette,
  MockRule? initial,
}) {
  return showModalBottomSheet<MockRule>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddMockRuleSheet(palette: palette, initial: initial),
  );
}

class _AddMockRuleSheet extends StatefulWidget {
  final AppTracePalette palette;
  final MockRule? initial;

  const _AddMockRuleSheet({required this.palette, this.initial});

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
  late final TextEditingController _statusController;
  late final TextEditingController _delayController;
  late final TextEditingController _pathController;
  late final TextEditingController _bodyController;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _method = init?.method.toUpperCase() ?? 'POST';
    if (!_methods.contains(_method)) _method = 'GET';
    _statusController = TextEditingController(
      text: '${init?.statusCode ?? 200}',
    );
    _delayController = TextEditingController(text: '${init?.delayMs ?? 350}');
    _pathController = TextEditingController(
      text: init?.pathPattern ?? '/v2/profile/preferences',
    );
    _bodyController = TextEditingController(
      text: init?.responseBody ?? '{\n  "mocked": true,\n  "theme": "dark",\n  "notifications": true\n}',
    );
  }

  @override
  void dispose() {
    _statusController.dispose();
    _delayController.dispose();
    _pathController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _save() {
    final status = int.tryParse(_statusController.text.trim()) ?? 200;
    final delay = int.tryParse(_delayController.text.trim()) ?? 0;
    final path = _pathController.text.trim();
    final body = _bodyController.text.trim();

    final rule = MockRule(
      id: widget.initial?.id ?? 'mock_${AppTrace.instance.nextId()}',
      enabled: widget.initial?.enabled ?? true,
      method: _method,
      pathPattern: path.isEmpty ? '/v2/mock' : path,
      statusCode: status.clamp(100, 599),
      delayMs: delay < 0 ? 0 : delay,
      responseBody: body.isEmpty ? '{"ok":true}' : body,
    );
    Navigator.of(context).pop(rule);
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
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        borderSide: BorderSide(color: p.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        borderSide: BorderSide(color: p.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        borderSide: BorderSide(color: p.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.initial == null
                            ? 'Add API Mock Rule'
                            : 'Edit API Mock Rule',
                        style: AppTraceTokens.titleLg(p.onSurface),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close,
                        size: 20,
                        color: p.onSurfaceVariant,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const SizedBox(height: AppTraceTokens.gutterMd),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: p.background,
                          borderRadius: BorderRadius.circular(
                            AppTraceTokens.radiusMd,
                          ),
                          border: Border.all(color: p.outlineVariant),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _method,
                            isExpanded: true,
                            isDense: true,
                            dropdownColor: p.surface,
                            style: AppTraceTokens.monoSm(p.onSurface),
                            items: _methods
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(m),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _method = val);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTraceTokens.gutterSm),
                    Expanded(
                      child: TextField(
                        controller: _statusController,
                        keyboardType: TextInputType.number,
                        style: AppTraceTokens.monoSm(p.onSurface),
                        decoration: _inputDecoration('Status'),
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
                  decoration: _inputDecoration('/v2/endpoint'),
                ),
                const SizedBox(height: AppTraceTokens.gutterSm),
                TextField(
                  controller: _bodyController,
                  maxLines: 5,
                  style: AppTraceTokens.monoSm(p.onSurface),
                  decoration: _inputDecoration('{"mocked": true}'),
                ),
                const SizedBox(height: AppTraceTokens.gutterLg),
                FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.primary,
                    foregroundColor: p.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTraceTokens.radiusMd,
                      ),
                    ),
                  ),
                  child: Text(
                    'Save Mock Rule',
                    style: AppTraceTokens.labelMd(p.onPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
