import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apptrace_flutter/src/core/common/apptrace_core_common.dart';
import 'package:apptrace_flutter/src/domain/apptrace_domain.dart';
import 'package:apptrace_flutter/src/data/apptrace_data.dart';
import 'package:apptrace_flutter/src/core/ui/apptrace_core_ui.dart';

/// Tab 2: Local DB & Key-Value Storage Inspector covering Android, iOS, and Web
/// stores. Each discovered [DbTable] becomes its own tab so swiping switches
/// directly from table to table.
class AppTraceDatabaseTab extends ConsumerStatefulWidget {
  final AppTracePalette palette;
  final List<DbTable> tables;
  final EdgeInsetsGeometry? padding;
  final AppTraceStrings strings;
  final int initialTabIndex;
  final ValueChanged<int>? onTabChanged;

  const AppTraceDatabaseTab({
    super.key,
    required this.palette,
    required this.tables,
    this.padding,
    this.strings = AppTraceStrings.english,
    this.initialTabIndex = 0,
    this.onTabChanged,
  });

  @override
  ConsumerState<AppTraceDatabaseTab> createState() =>
      _AppTraceDatabaseTabState();
}

class _AppTraceDatabaseTabState extends ConsumerState<AppTraceDatabaseTab> {
  final TextEditingController _searchController = TextEditingController();
  late final PageController _pageController;
  final Map<String, GlobalKey> _chipKeys = <String, GlobalKey>{};

  late int _activeIndex;
  String _query = '';
  final Set<String> _revealed = <String>{};

  @override
  void initState() {
    super.initState();
    final maxIdx = widget.tables.isEmpty ? 0 : widget.tables.length - 1;
    _activeIndex = widget.initialTabIndex.clamp(0, maxIdx);
    _pageController = PageController(initialPage: _activeIndex);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppTraceDatabaseTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tables = widget.tables;
    if (tables.isEmpty) {
      _activeIndex = 0;
      return;
    }
    if (_activeIndex >= tables.length) {
      _activeIndex = tables.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients && mounted) {
          _pageController.jumpToPage(_activeIndex);
        }
      });
    }
  }

  GlobalKey _keyFor(String tableName) {
    return _chipKeys.putIfAbsent(tableName, GlobalKey.new);
  }

  void _ensureChipVisible(String tableName) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chipKeys[tableName]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: AppTraceTokens.surfaceEnter,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _selectTable(int index, List<DbTable> tables) {
    if (index < 0 || index >= tables.length) return;
    if (index == _activeIndex) {
      _ensureChipVisible(tables[index].name);
      return;
    }
    setState(() => _activeIndex = index);
    widget.onTabChanged?.call(index);
    _ensureChipVisible(tables[index].name);
    _pageController.animateToPage(
      index,
      duration: AppTraceTokens.surfaceEnter,
      curve: Curves.easeOutCubic,
    );
  }

  void _copyJson(DbTable table) {
    Clipboard.setData(ClipboardData(text: table.toJson()));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${table.name} JSON copied to clipboard'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  AppTraceTone _toneFor(DbStoreType type) {
    switch (type) {
      case DbStoreType.sqlite:
      case DbStoreType.drift:
      case DbStoreType.room:
      case DbStoreType.coreData:
      case DbStoreType.indexedDb:
      case DbStoreType.custom:
        return AppTraceTone.info;
      case DbStoreType.sharedPrefs:
      case DbStoreType.dataStore:
      case DbStoreType.userDefaults:
      case DbStoreType.localStorage:
      case DbStoreType.sessionStorage:
        return AppTraceTone.success;
      case DbStoreType.hive:
      case DbStoreType.isar:
      case DbStoreType.objectBox:
      case DbStoreType.cookies:
      case DbStoreType.cacheStorage:
        return AppTraceTone.warning;
      case DbStoreType.secureStorage:
      case DbStoreType.keychain:
        return AppTraceTone.error;
    }
  }

  List<Map<String, Object?>> _filteredRows(DbTable table) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return table.rows;
    return table.rows
        .where((row) {
          for (final entry in row.entries) {
            if (entry.key.toLowerCase().contains(q) ||
                (entry.value?.toString().toLowerCase().contains(q) ?? false)) {
              return true;
            }
          }
          return false;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final resolvedPadding =
        (widget.padding ?? const EdgeInsets.all(AppTraceTokens.gutterLg))
            .resolve(Directionality.of(context));
    final topBarHeight = (resolvedPadding.top - AppTraceTokens.gutterLg).clamp(
      0.0,
      double.infinity,
    );
    final tables = widget.tables;

    if (tables.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(
          resolvedPadding.left,
          topBarHeight + AppTraceTokens.gutterLg,
          resolvedPadding.right,
          resolvedPadding.bottom,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(AppTraceTokens.gutterXl),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
              border: Border.all(color: p.outlineVariant),
            ),
            child: CommonEmptyState(
              icon: Icons.storage_outlined,
              title: 'No local DB tables registered yet.',
              subtitle:
                  'Call AppTraceCore.registerDbTable(...) with snapshots from SQLite, Drift, Room, CoreData, Hive, Isar, Prefs, UserDefaults, Keychain, localStorage, sessionStorage, or IndexedDB.',
              palette: p,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      );
    }

    final safeIndex = _activeIndex.clamp(0, tables.length - 1);

    return Padding(
      padding: EdgeInsets.only(top: topBarHeight),
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyDbHeaderDelegate(
              height: 126,
              backgroundColor: p.background,
              borderColor: innerBoxIsScrolled
                  ? p.outlineVariant
                  : Colors.transparent,
              padding: EdgeInsets.fromLTRB(
                resolvedPadding.left,
                10,
                resolvedPadding.right,
                12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < tables.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          _tableChip(p, i, safeIndex, tables),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildSearchField(p),
                ],
              ),
            ),
          ),
        ],
        body: PageView.builder(
          controller: _pageController,
          itemCount: tables.length,
          onPageChanged: (index) {
            setState(() => _activeIndex = index);
            _ensureChipVisible(tables[index].name);
          },
          itemBuilder: (context, index) =>
              _buildTablePage(p, tables[index], resolvedPadding),
        ),
      ),
    );
  }

  Widget _buildSearchField(AppTracePalette p) {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      style: AppTraceTokens.bodyMd(p.onSurface),
      decoration: InputDecoration(
        hintText: 'Search columns, keys, or values...',
        hintStyle: AppTraceTokens.bodyMd(p.onSurfaceVariant),
        prefixIcon: Icon(Icons.search, size: 20, color: p.onSurfaceVariant),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: Icon(Icons.close, size: 18, color: p.onSurfaceVariant),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
        filled: true,
        fillColor: p.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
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
      ),
    );
  }

  Widget _tableChip(
    AppTracePalette p,
    int index,
    int safeActiveIndex,
    List<DbTable> tables,
  ) {
    final table = tables[index];
    final active = safeActiveIndex == index;
    return Material(
      key: _keyFor(table.name),
      color: active ? p.primary : p.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _selectTable(index, tables),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: active ? null : Border.all(color: p.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (table.sensitive) ...[
                Icon(
                  Icons.lock_outline,
                  size: 13,
                  color: active ? p.onPrimary : p.warning,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                '${table.name} (${table.rowCount})',
                style: AppTraceTokens.labelSm(
                  active ? p.onPrimary : p.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTablePage(
    AppTracePalette p,
    DbTable table,
    EdgeInsets resolvedPadding,
  ) {
    final isMasked = table.sensitive && !_revealed.contains(table.name);
    final tone = _toneFor(table.type);
    final columns = table.effectiveColumns;
    final rows = _filteredRows(table);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        resolvedPadding.left,
        AppTraceTokens.gutterSm,
        resolvedPadding.right,
        resolvedPadding.bottom,
      ),
      children: [
        Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppTraceTokens.radiusMd),
            border: Border.all(color: p.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppTraceTokens.gutterMd),
                child: Row(
                  children: [
                    AppTraceToneBadge(
                      label: table.type.label,
                      tone: tone,
                      palette: p,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  table.name,
                                  style: AppTraceTokens.monoMd(p.onSurface),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (table.sensitive) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.lock_outline,
                                  size: 13,
                                  color: p.warning,
                                ),
                              ],
                            ],
                          ),
                          Text(
                            '${rows.length}${_query.trim().isNotEmpty ? ' / ${table.rowCount}' : ''} row${rows.length == 1 ? '' : 's'} · ${AppTraceFormat.time(table.updatedAt)}',
                            style: AppTraceTokens.labelXs(p.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.outlineVariant),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                child: Row(
                  children: [
                    if (table.sensitive)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            if (_revealed.contains(table.name)) {
                              _revealed.remove(table.name);
                            } else {
                              _revealed.add(table.name);
                            }
                          });
                        },
                        icon: Icon(
                          isMasked
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 15,
                          color: p.warning,
                        ),
                        label: Text(
                          isMasked ? 'Reveal' : 'Hide',
                          style: AppTraceTokens.labelSm(p.warning),
                        ),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _copyJson(table),
                      icon: Icon(Icons.copy, size: 14, color: p.primary),
                      label: Text(
                        'Copy JSON',
                        style: AppTraceTokens.labelSm(p.primary),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => ref
                          .read(localDbControllerProvider)
                          .clearTableRows(table.name),
                      icon: Icon(
                        Icons.delete_outline,
                        size: 15,
                        color: p.error,
                      ),
                      label: Text(
                        'Clear',
                        style: AppTraceTokens.labelSm(p.error),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ),
              if (rows.isEmpty || columns.isEmpty)
                CommonEmptyState(
                  icon: Icons.storage_outlined,
                  title: table.rows.isEmpty
                      ? 'Table is empty.'
                      : 'No matching rows for "$_query".',
                  subtitle: table.rows.isEmpty
                      ? null
                      : 'Try clearing your search filter.',
                  palette: p,
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: DataTable(
                    headingRowHeight: 34,
                    dataRowMinHeight: 32,
                    dataRowMaxHeight: 48,
                    horizontalMargin: 10,
                    columnSpacing: 16,
                    headingRowColor: WidgetStatePropertyAll(
                      p.surfaceContainerLow,
                    ),
                    border: TableBorder.all(
                      color: p.outlineVariant.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(
                        AppTraceTokens.radiusSm,
                      ),
                    ),
                    columns: [
                      for (final col in columns)
                        DataColumn(
                          label: Text(
                            col,
                            style: AppTraceTokens.labelXs(p.primary),
                          ),
                        ),
                    ],
                    rows: [
                      for (final row in rows)
                        DataRow(
                          cells: [
                            for (final col in columns)
                              DataCell(
                                SelectableText(
                                  isMasked
                                      ? '••••••'
                                      : (row[col]?.toString() ?? 'null'),
                                  style: AppTraceTokens.monoSm(
                                    isMasked
                                        ? p.warning
                                        : (row[col] == null
                                              ? p.onSurfaceVariant
                                              : p.onSurface),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StickyDbHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Color backgroundColor;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const _StickyDbHeaderDelegate({
    required this.height,
    required this.backgroundColor,
    required this.borderColor,
    required this.padding,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: height,
      padding: padding,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyDbHeaderDelegate oldDelegate) {
    return height != oldDelegate.height ||
        backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        child != oldDelegate.child;
  }
}
