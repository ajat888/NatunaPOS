import 'package:sqflite/sqflite.dart';
import '../../models/expense_category.dart';
import 'local_db_client_uuid.dart';
import '../../services/write_notifier.dart';

bool _sameExpenseCategoryRow(Map<String, Object?> row, ExpenseCategory snapshot) {
  return row['name'] == snapshot.name &&
      ((row['is_stock'] as int?) ?? 0) == (snapshot.isStock ? 1 : 0) &&
      ((row['is_deleted'] as int?) ?? 0) == (snapshot.isDeleted ? 1 : 0);
}

mixin LocalDbExpenseCategories {
  Future<Database> get database;

  static Future<void> createTableExpenseCategories(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expense_categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        is_synced INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0,
        is_stock INTEGER DEFAULT 0
      )
    ''');
  }

  Future<void> replaceAllExpenseCategories(List<ExpenseCategory> categories, {bool skipSync = false}) async {
    final db = await database;
    await db.transaction((txn) async {
      final unsyncedMaps = await txn.query('expense_categories', where: 'is_synced = 0 OR sync_rejected = 1');
      final unsyncedIds = unsyncedMaps.map((m) => m['id'] as int).toSet();

      final deletedMaps = await txn.query('expense_categories',
          where: 'is_deleted = 1 AND is_synced = 1');
      final deletedIds = deletedMaps.map((m) => m['id'] as int).toSet();

      await txn.delete('expense_categories', where: 'is_synced = 1 AND is_deleted = 0 AND sync_rejected = 0');

      final batch = txn.batch();
      for (final c in categories) {
        if (unsyncedIds.contains(c.id)) continue;
        if (deletedIds.contains(c.id)) continue;
        batch.insert('expense_categories', c.toDb(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<List<ExpenseCategory>> getExpenseCategories() async {
    final db = await database;
    final maps = await db.query('expense_categories',
        where: 'is_deleted = 0', orderBy: 'name ASC');
    return maps.map((m) => ExpenseCategory.fromDb(m)).toList();
  }

  Future<List<ExpenseCategory>> getInactiveExpenseCategories() async {
    final db = await database;
    final maps = await db.query('expense_categories',
        where: 'is_deleted = 1', orderBy: 'name ASC');
    return maps.map((m) => ExpenseCategory.fromDb(m)).toList();
  }

  Future<List<ExpenseCategory>> getUnsyncedExpenseCategories() async {
    final db = await database;
    final maps = await db.query('expense_categories',
        where: 'is_synced = 0 AND is_deleted = 0');
    return maps.map((m) => ExpenseCategory.fromDb(m)).toList();
  }

  Future<List<ExpenseCategory>> getDeletedExpenseCategories() async {
    final db = await database;
    final maps = await db.query('expense_categories',
        where: 'is_deleted = 1 AND is_synced = 0');
    return maps.map((m) => ExpenseCategory.fromDb(m)).toList();
  }

  Future<void> upsertExpenseCategory(ExpenseCategory category, {bool skipSync = false}) async {
    final db = await database;
    final row = category.toDb();
    row['client_uuid'] = await resolveClientUuid(db, 'expense_categories', category.id, category.clientUuid);
    await db.insert('expense_categories', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markExpenseCategoryPushed({
    required ExpenseCategory snapshot,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction<void>((txn) async {
      final rows = await txn.query('expense_categories',
          where: 'id = ?', whereArgs: [snapshot.id], limit: 1);
      if (rows.isEmpty || !_sameExpenseCategoryRow(rows.first, snapshot)) return;
      await txn.update('expense_categories', {'is_synced': 1},
          where: 'id = ?', whereArgs: [snapshot.id]);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> replaceExpenseCategoryAndCarry({
    required int oldId,
    required ExpenseCategory snapshot,
    required ExpenseCategory newCategory,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('expense_categories',
          where: 'id = ?', whereArgs: [oldId], limit: 1);
      final carried = (rows.isNotEmpty && !_sameExpenseCategoryRow(rows.first, snapshot))
          ? {...rows.first, 'id': newCategory.id, 'is_synced': 0}
          : newCategory.toDb();
      await txn.insert('expense_categories', carried,
          conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.delete('expense_categories', where: 'id = ?', whereArgs: [oldId]);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markExpenseCategoryDeleted(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('expense_categories', {'is_deleted': 1, 'is_synced': 0},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> setExpenseCategoryStock(int id, bool isStock, {bool skipSync = false}) async {
    final db = await database;
    await db.update('expense_categories', {'is_stock': isStock ? 1 : 0, 'is_synced': 0},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }
  
  Future<void> restoreExpenseCategory(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('expense_categories', {'is_deleted': 0, 'is_synced': 0},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markExpenseCategorySynced(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('expense_categories', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<bool> isExpenseCategoryNameDuplicate(String name, {int? excludeId}) async {
    final db = await database;
    final whereClause = excludeId != null
        ? 'LOWER(name) = ? AND is_deleted = 0 AND id != ?'
        : 'LOWER(name) = ? AND is_deleted = 0';
    final whereArgsList = excludeId != null
        ? [name.toLowerCase().trim(), excludeId]
        : [name.toLowerCase().trim()];
    final maps = await db.query('expense_categories',
        where: whereClause, whereArgs: whereArgsList, limit: 1);
    return maps.isNotEmpty;
  }

  Future<void> markMissingExpenseCategoriesAsDeleted(List<int> serverIds) async {
  final db = await database;
  final localActive = await db.query('expense_categories', columns: ['id'], where: 'is_synced = 1 AND is_deleted = 0 AND sync_rejected = 0');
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
    batch.update('expense_categories', {'is_deleted': 1}, where: 'id = ?', whereArgs: [id]);
  }
  await batch.commit(noResult: true);
  }
}