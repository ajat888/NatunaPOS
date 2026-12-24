import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/daily_closing.dart';
import '../../services/write_notifier.dart';

mixin LocalDbClosings {
  Future<Database> get database;

  static Future<void> createTableDailyClosings(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_closings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        closing_date TEXT NOT NULL UNIQUE,
        total_sales INTEGER NOT NULL,
        total_transactions INTEGER NOT NULL,
        total_hpp INTEGER NOT NULL,
        total_expenses INTEGER NOT NULL,
        total_void_amount INTEGER NOT NULL,
        void_count INTEGER NOT NULL,
        cash_expected INTEGER NOT NULL,
        cash_actual INTEGER NOT NULL,
        cash_difference INTEGER NOT NULL,
        closing_note TEXT,
        closed_by TEXT NOT NULL,
        closed_at INTEGER NOT NULL,
        is_synced INTEGER DEFAULT 0
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_daily_closings_date ON daily_closings(closing_date DESC)');
  }

  static Future<void> upgradeDailyClosingsV15(Database db) async {
    await createTableDailyClosings(db);
  }

static Future<void> upgradeDailyClosingsV16(Database db) async {
  try {
    await db.execute('ALTER TABLE daily_closings ADD COLUMN is_synced INTEGER DEFAULT 0');
  } catch (e) {
    debugPrint('daily_closings.is_synced already exists: $e');
  }
}

  Future<void> insertDailyClosing(DailyClosing closing, {bool skipSync = false}) async {
    final db = await database;
    await db.insert('daily_closings', closing.toDb(),
        conflictAlgorithm: ConflictAlgorithm.abort);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<DailyClosing?> getDailyClosingByDate(String closingDate) async {
    final db = await database;
    final maps = await db.query('daily_closings',
        where: 'closing_date = ?', whereArgs: [closingDate], limit: 1);
    if (maps.isEmpty) return null;
    return DailyClosing.fromDb(maps.first);
  }

  Future<List<DailyClosing>> getRecentDailyClosings({int limit = 30}) async {
    final db = await database;
    final maps = await db.query('daily_closings',
        orderBy: 'closing_date DESC', limit: limit);
    return maps.map((m) => DailyClosing.fromDb(m)).toList();
  }

  Future<List<DailyClosing>> getUnsyncedClosings() async {
    final db = await database;
    final maps = await db.query('daily_closings',
        where: 'is_synced = 0', orderBy: 'closing_date ASC');
    return maps.map((m) => DailyClosing.fromDb(m)).toList();
  }

  Future<void> markClosingSynced(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('daily_closings', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  /// Batalkan closing lokal. Baris server ditimpa saat closing ulang (upsert
  /// onConflict user_id,closing_date), jadi tidak perlu hapus server.
  Future<void> deleteDailyClosingByDate(String closingDate) async {
    final db = await database;
    await db.delete('daily_closings',
        where: 'closing_date = ?', whereArgs: [closingDate]);
    await WriteNotifier.notify();
  }

  Future<void> upsertPulledClosing(DailyClosing closing, {bool skipSync = false}) async {
  final db = await database;
  await db.insert('daily_closings', closing.copyWith(isSynced: true).toDb(),
      conflictAlgorithm: ConflictAlgorithm.replace);
  if (!skipSync) await WriteNotifier.notify();
  }
}