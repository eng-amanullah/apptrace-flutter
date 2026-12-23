import 'package:flutter/material.dart';

import '../../apptrace.dart';
import '../../domain/entities/mock_rule.dart';
import '../../domain/entities/network_log.dart';
import '../../shared/theme/apptrace_theme.dart';
import '../../shared/widgets/apptrace_components.dart';

/// Compact inline endpoint Mock editor tab matching `code copy 4.html`
/// (`AppTrace - Request Mock Tab (Minimal)`).
class AppTraceInlineMockEditor extends StatefulWidget {
  final NetworkLog log;
  final MockRule? existingRule;
  final AppTracePalette palette;

  const AppTraceInlineMockEditor({
    super.key,
    required this.log,
    required this.palette,
    this.existingRule,
  });

  @override
  State<AppTraceInlineMockEditor> createState() =>
      _AppTraceInlineMockEditorState();
}

class _AppTraceInlineMockEditorState extends State<AppTraceInlineMockEditor> {
  static const List<(int, String)> _statusPresets = [
    (200, '200 OK'),
    (201, '201 Created'),
    (400, '400 Bad Request'),
    (401, '401 Unauthorized'),
    (403, '403 Forbidden'),
    (404, '404 Not Found'),
    (406, '406 Not Acceptable'),
    (500, '500 Server Error'),
    (503, '503 Unavailable'),
  ];

  late String _ruleId;
  late bool _enabled;
  late int _statusCode;
  late TextEditingController _pathController;
  late TextEditingController _delayController;
  late TextEditingController _bodyController;
  late List<(TextEditingController, TextEditingController)> _headerRows;

  @override
  void initState() {
    super.initState();
    _initFromWidget();
  }

  @override
  void didUpdateWidget(covariant AppTraceInlineMockEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existingRule?.id != widget.existingRule?.id ||
        oldWidget.log.id != widget.log.id) {
      _disposeControllers();
      _initFromWidget();
    }
  }

  void _initFromWidget() {
    final existing = widget.existingRule;
    final log = widget.log;
    _ruleId = existing?.id ?? 'mock_${AppTrace.instance.nextId()}';
    _enabled = existing?.enabled ?? true;
    _statusCode = existing?.statusCode ?? log.statusCode ?? 200;
    _pathController = TextEditingController(
      text: existing?.pathPattern ?? log.path,
    );
    _delayController = TextEditingController(
      text: (existing?.delayMs ?? 0).toString(),
    );
    _bodyController = TextEditingController(
      text:
          existing?.responseBody ??
          log.formattedResponseBody ??
          '{\n  "mocked": true\n}',
    );
    _headerRows = [
      (
        TextEditingController(text: 'Content-Type'),
        TextEditingController(text: log.contentType ?? 'application/json'),
      ),
      (
        TextEditingController(text: 'X-AppTrace-Mock'),
        TextEditingController(text: 'true'),
      ),
    ];
  }

  void _disposeControllers() {
    _pathController.dispose();
    _delayController.dispose();
    _bodyController.dispose();
    for (final (k, v) in _headerRows) {
      k.dispose();
      v.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _save() {
    final path = _pathController.text.trim();
    final delay = int.tryParse(_delayController.text.trim()) ?? 0;
    final rule = MockRule(
      id: _ruleId,
      enabled: _enabled,
      method: widget.log.method.toUpperCase(),
      pathPattern: path.isEmpty ? '/' : path,
      statusCode: _statusCode,
      delayMs: delay.clamp(0, 60000),
      responseBody: _bodyController.text,
    );
    AppTrace.instance.mockStore.upsert(rule);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Mock rule saved for ${rule.method} ${rule.pathPattern}'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _addHeaderRow() {
    setState(() {
      _headerRows.add((TextEditingController(), TextEditingController()));
    });
  }

  void _removeHeaderRow(int index) {
    setState(() {
      final (k, v) = _headerRows.removeAt(index);
      k.dispose();
      v.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final presetValues = _statusPresets.map((e) => e.$1).toList();
    final safeStatus = presetValues.contains(_statusCode) ? _statusCode : 200;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Mock This Endpoint card
        _card(
          p,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mock This Endpoint',
                      style: AppTraceTokens.titleMd(p.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Override responses for ${widget.log.method.toUpperCase()} requests matching path.',
                      style: AppTraceTokens.bodySm(p.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppTraceSwitch(
                value: _enabled,
                palette: p,
                onChanged: (v) => setState(() => _enabled = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Matched Path, HTTP Status, Delay
        _card(
          p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Matched Path', style: AppTraceTokens.labelSm(p.primary)),
              const SizedBox(height: 6),
              TextField(
                controller: _pathController,
                style: AppTraceTokens.monoSm(p.onSurface),
                decoration: _inputDecoration(p, '/v1/endpoint'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HTTP Status',
                          style: AppTraceTokens.labelSm(p.primary),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: p.background,
                            borderRadius: BorderRadius.circular(
                              AppTraceTokens.radiusSm,
                            ),
                            border: Border.all(color: p.outlineVariant),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: safeStatus,
                              isExpanded: true,
                              dropdownColor: p.surface,
                              style: AppTraceTokens.labelSm(p.onSurface),
                              items: _statusPresets
                                  .map(
                                    (e) => DropdownMenuItem<int>(
                                      value: e.$1,
                                      child: Text(e.$2),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _statusCode = val);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delay (ms)',
                          style: AppTraceTokens.labelSm(p.primary),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _delayController,
                          keyboardType: TextInputType.number,
                          style: AppTraceTokens.monoSm(p.onSurface),
                          decoration: _inputDecoration(p, '0'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Mock Response Headers
        _card(
          p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mock Response Headers',
                      style: AppTraceTokens.labelSm(p.primary),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addHeaderRow,
                    icon: Icon(Icons.add, size: 15, color: p.primary),
                    label: Text(
                      'Add header',
                      style: AppTraceTokens.labelXs(p.primary),
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              for (var i = 0; i < _headerRows.length; i++) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _headerRows[i].$1,
                        style: AppTraceTokens.monoSm(p.onSurface),
                        decoration: _inputDecoration(p, 'Header'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _headerRows[i].$2,
                        style: AppTraceTokens.monoSm(p.onSurface),
                        decoration: _inputDecoration(p, 'Value'),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 16,
                      icon: Icon(Icons.close, color: p.onSurfaceVariant),
                      onPressed: () => _removeHeaderRow(i),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Mock JSON Body
        _card(
          p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mock JSON Body', style: AppTraceTokens.labelSm(p.primary)),
              const SizedBox(height: 6),
              TextField(
                controller: _bodyController,
                maxLines: 8,
                style: AppTraceTokens.monoSm(p.onSurface),
                decoration: _inputDecoration(p, '{"mocked": true}'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Save / Delete actions
        Row(
          children: [
            if (widget.existingRule != null) ...[
              OutlinedButton.icon(
                onPressed: () => AppTrace.removeMockRule(widget.existingRule!.id),
                icon: Icon(Icons.delete_outline, size: 17, color: p.error),
                label: Text('Delete', style: AppTraceTokens.labelSm(p.error)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: p.error.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check, size: 17),
                label: const Text('Save Mock Rule'),
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppTraceTokens.radiusMd,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _card(AppTracePalette p, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
        border: Border.all(color: p.outlineVariant),
      ),
      child: child,
    );
  }

  InputDecoration _inputDecoration(AppTracePalette p, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTraceTokens.monoSm(p.onSurfaceVariant),
      filled: true,
      fillColor: p.background,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
        borderSide: BorderSide(color: p.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
        borderSide: BorderSide(color: p.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTraceTokens.radiusSm),
        borderSide: BorderSide(color: p.primary, width: 1.5),
      ),
    );
  }
}
