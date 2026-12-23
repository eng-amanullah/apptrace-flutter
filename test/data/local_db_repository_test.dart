import 'dart:convert';

import 'package:apptrace_flutter/apptrace_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryLocalDbRepository', () {
    late InMemoryLocalDbRepository repo;

    setUp(() => repo = InMemoryLocalDbRepository());
    tearDown(() => repo.dispose());

    test('upsertTable inserts and updates tables by name', () {
      final now = DateTime.utc(2026, 12, 21);
      repo.upsertTable(
        DbTable(
          name: 'users',
          type: DbStoreType.sqlite,
          updatedAt: now,
          rows: const [
            {'id': 1, 'name': 'Alice'},
          ],
        ),
      );
      expect(repo.tables.length, 1);
      expect(repo.tables.first.rowCount, 1);

      repo.upsertTable(
        DbTable(
          name: 'users',
          type: DbStoreType.sqlite,
          updatedAt: now,
          rows: const [
            {'id': 1, 'name': 'Alice'},
            {'id': 2, 'name': 'Bob'},
          ],
        ),
      );
      expect(repo.tables.length, 1);
      expect(repo.tables.first.rowCount, 2);
      expect(repo.tables.first.effectiveColumns, ['id', 'name']);
    });

    test('clearTableRows empties rows while keeping table definition', () {
      repo.upsertTable(
        DbTable(
          name: 'prefs',
          type: DbStoreType.sharedPrefs,
          updatedAt: DateTime.utc(2026, 12, 21),
          rows: const [
            {'key': 'theme', 'value': 'dark'},
          ],
        ),
      );

      repo.clearTableRows('prefs');
      expect(repo.tables.length, 1);
      expect(repo.tables.first.rows, isEmpty);
    });

    test('removeTable and clearAll emit updates on stream', () async {
      final emitted = <int>[];
      final sub = repo.stream.listen((t) => emitted.add(t.length));
      addTearDown(sub.cancel);

      repo.upsertTable(
        DbTable(
          name: 'a',
          type: DbStoreType.hive,
          updatedAt: DateTime.utc(2026, 12, 21),
        ),
      );
      repo.upsertTable(
        DbTable(
          name: 'b',
          type: DbStoreType.secureStorage,
          sensitive: true,
          updatedAt: DateTime.utc(2026, 12, 21),
        ),
      );
      repo.removeTable('a');
      repo.clearAll();
      await Future<void>.delayed(Duration.zero);

      expect(repo.tables, isEmpty);
      expect(emitted, [1, 2, 1, 0]);
    });

    test('DbTable.toJson exports valid JSON with rows and metadata', () {
      final table = DbTable(
        name: 'cart',
        type: DbStoreType.hive,
        updatedAt: DateTime.utc(2026, 12, 21),
        rows: const [
          {'sku': 'A1', 'qty': 2},
        ],
      );
      final decoded = jsonDecode(table.toJson()) as Map<String, dynamic>;
      expect(decoded['name'], 'cart');
      expect(decoded['type'], 'hive');
      expect(decoded['rowCount'], 1);
    });

    test('DbStoreType covers Android, iOS, Web, and cross-platform stores', () {
      expect(
        DbStoreType.values,
        containsAll([
          DbStoreType.sqlite,
          DbStoreType.room,
          DbStoreType.drift,
          DbStoreType.sharedPrefs,
          DbStoreType.dataStore,
          DbStoreType.userDefaults,
          DbStoreType.coreData,
          DbStoreType.keychain,
          DbStoreType.hive,
          DbStoreType.isar,
          DbStoreType.objectBox,
          DbStoreType.secureStorage,
          DbStoreType.localStorage,
          DbStoreType.sessionStorage,
          DbStoreType.indexedDb,
          DbStoreType.cookies,
          DbStoreType.cacheStorage,
          DbStoreType.custom,
        ]),
      );
    });
  });
}
