import 'dart:convert';

/// Kind of local storage backing a [DbTable] snapshot across Android, iOS,
/// Web, and desktop platforms.
enum DbStoreType {
  // Relational & cross-platform DBs
  sqlite('SQLite'),
  drift('Drift'),
  room('Room'),
  coreData('CoreData'),

  // Key-value & preferences
  sharedPrefs('Prefs'),
  dataStore('DataStore'),
  userDefaults('UserDefaults'),

  // NoSQL & object stores
  hive('Hive'),
  isar('Isar'),
  objectBox('ObjectBox'),

  // Secure / credential stores
  secureStorage('Secure'),
  keychain('Keychain'),

  // Web storage
  localStorage('localStorage'),
  sessionStorage('sessionStorage'),
  indexedDb('IndexedDB'),
  cookies('Cookies'),
  cacheStorage('Cache'),

  // Fallback
  custom('Custom');

  final String label;
  const DbStoreType(this.label);
}

/// Immutable snapshot of a local database table or key-value box/store
/// displayed inside the AppTraceCore **DB** inspector tab.
class DbTable {
  final String name;
  final DbStoreType type;
  final List<String> columns;
  final List<Map<String, Object?>> rows;
  final DateTime updatedAt;
  final bool sensitive;

  const DbTable({
    required this.name,
    required this.type,
    this.columns = const [],
    this.rows = const [],
    required this.updatedAt,
    this.sensitive = false,
  });

  int get rowCount => rows.length;

  /// Effective column list inferred from [columns] or the first row's keys.
  List<String> get effectiveColumns {
    if (columns.isNotEmpty) return columns;
    final keys = <String>{};
    for (final row in rows) {
      keys.addAll(row.keys);
    }
    return keys.toList(growable: false);
  }

  /// Exports all rows as pretty-printed JSON.
  String toJson() => const JsonEncoder.withIndent('  ').convert({
    'name': name,
    'type': type.name,
    'rowCount': rows.length,
    'updatedAt': updatedAt.toIso8601String(),
    'rows': rows,
  });

  DbTable copyWith({
    String? name,
    DbStoreType? type,
    List<String>? columns,
    List<Map<String, Object?>>? rows,
    DateTime? updatedAt,
    bool? sensitive,
  }) {
    return DbTable(
      name: name ?? this.name,
      type: type ?? this.type,
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      updatedAt: updatedAt ?? this.updatedAt,
      sensitive: sensitive ?? this.sensitive,
    );
  }
}
