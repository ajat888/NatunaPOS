import 'package:sqflite/sqflite.dart';
import '../../models/category.dart';
import 'local_db_client_uuid.dart';
import '../../services/write_notifier.dart';
import 'local_db_rejections.dart';

bool _sameCategoryRow(Map<String, Object?> row, Category snapshot) {
  return row['name'] == snapshot.name &&
      ((row['is_deleted'] as int?) ?? 0) == (snapshot.isDeleted ? 1 : 0);
}

mixin LocalDbCategories {
  Future<Database> get database;

  static Future<void> createTableCategories(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        is_synced INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0
      )
    ''');
  }

  static Future<void> createTableCategoriesLegacy(Database db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS categories (id INTEGER PRIMARY KEY, name TEXT NOT NULL)');
  }

  Future<void> replaceAllCategories(List<Category> categories, {bool skipSync = false}) async {
    final db = await database;
    await db.transaction((txn) async {
      final unsyncedMaps =
          await txn.query('categories', where: 'is_synced = 0 OR sync_rejected = 1');
      final unsyncedIds = unsyncedMaps.map((m) => m['id'] as int).toSet();

      final deletedMaps = await txn.query('categories',
          where: 'is_deleted = 1 AND is_synced = 1');
      final deletedIds = deletedMaps.map((m) => m['id'] as int).toSet();

      await txn.delete('categories', where: 'is_synced = 1 AND is_deleted = 0 AND sync_rejected = 0');

      final batch = txn.batch();
      for (final c in categories) {
        if (unsyncedIds.contains(c.id)) continue;
        if (deletedIds.contains(c.id)) continue;
        batch.insert('categories', c.toDb(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<List<Category>> getCategories() async {
    final db = await database;
    final maps = await db
        .query('categories', where: 'is_deleted = 0', orderBy: 'id ASC');
    return maps.map((m) => Category.fromDb(m)).toList();
  }

  Future<List<Category>> getInactiveCategories() async {
    final db = await database;
    final maps = await db
        .query('categories', where: 'is_deleted = 1', orderBy: 'id ASC');
    return maps.map((m) => Category.fromDb(m)).toList();
  }

  Future<List<Category>> getUnsyncedCategories() async {
    final db = await database;
    final maps = await db
        .query('categories', where: 'is_synced = 0 AND is_deleted = 0');
    return maps.map((m) => Category.fromDb(m)).toList();
  }

  Future<List<Category>> getDeletedCategories() async {
    final db = await database;
    final maps = await db
        .query('categories', where: 'is_deleted = 1 AND is_synced = 0');
    return maps.map((m) => Category.fromDb(m)).toList();
  }

  Future<void> upsertCategory(Category category, {bool skipSync = false}) async {
    final db = await database;
    final row = category.toDb();
    row['client_uuid'] = await resolveClientUuid(db, 'categories', category.id, category.clientUuid);
    await db.insert('categories', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> deleteCategory(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<int> clearOrphanNegativeCategoryIds({bool skipSync = false}) async {
    final db = await database;
    final count = await db.rawUpdate(
      'UPDATE products SET category_id = NULL, is_synced = 0 '
      'WHERE category_id < 0 AND category_id NOT IN (SELECT id FROM categories)',
    );
    if (!skipSync && count > 0) await WriteNotifier.notify();
    return count;
  }

  Future<void> markCategoryPushed({
    required Category snapshot,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction<void>((txn) async {
      final rows = await txn.query('categories',
          where: 'id = ?', whereArgs: [snapshot.id], limit: 1);
      if (rows.isEmpty || !_sameCategoryRow(rows.first, snapshot)) return;
      await txn.update('categories', {'is_synced': 1},
          where: 'id = ?', whereArgs: [snapshot.id]);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> replaceCategoryAndRemapProducts({
    required int oldId,
    required Category snapshot,
    required Category newCategory,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('categories',
          where: 'id = ?', whereArgs: [oldId], limit: 1);
      final carried = (rows.isNotEmpty && !_sameCategoryRow(rows.first, snapshot))
          ? {...rows.first, 'id': newCategory.id, 'is_synced': 0}
          : newCategory.toDb();
      await txn.insert('categories', carried,
          conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.update(
        'products',
        {'category_id': newCategory.id, 'is_synced': 0},
        where: 'category_id = ?',
        whereArgs: [oldId],
      );
      await txn.delete('categories', where: 'id = ?', whereArgs: [oldId]);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markCategoryDeleted(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'products',
        {'category_id': null, 'is_synced': 0},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await txn.update(
        'categories',
        {'is_deleted': 1, 'is_synced': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> restoreCategory(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('categories', {'is_deleted': 0, 'is_synced': 0},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markCategorySyncedAndDeleted(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('categories', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markCategorySynced(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('categories', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markMissingCategoriesAsDeleted(List<int> serverIds) async {
  final db = await database;
  final localActive = await db.query('categories', columns: ['id'], where: 'is_synced = 1 AND is_deleted = 0 AND sync_rejected = 0');
  final serverSet = serverIds.toSet();
  final toDelete = <int>[];
  for (final row in localActive) {
    final id = row['id'] as int;
    if (!serverSet.contains(id)) {
      toDelete.add(id);
    }
  }
  if (toDelete.isEmpty) return;
  
  final batch = db.batch();
  for (final id in toDelete) {
    batch.update('categories', {'is_deleted': 1}, where: 'id = ?', whereArgs: [id]);
  }
  await batch.commit(noResult: true);
  }

  Future<void> markCategoryRejected(int id,
      {bool skipSync = false, String? reason}) async {
    final db = await database;
    await db.update('categories',
        {'is_synced': 1, 'sync_rejected': 1, 'rejected_reason': clipRejectedReason(reason)},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }
}