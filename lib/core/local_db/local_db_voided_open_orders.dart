import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';
import '../../models/product.dart';
import '../../models/voided_open_order.dart';
import '../../services/write_notifier.dart';
import 'local_db_rejections.dart';

mixin LocalDbVoidedOpenOrders {
  Future<Database> get database;

  static Future<void> createTableVoidedOpenOrders(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS voided_open_orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_key TEXT NOT NULL,
        order_type TEXT NOT NULL,
        table_number INTEGER,
        subtotal INTEGER NOT NULL,
        item_count INTEGER NOT NULL,
        items_json TEXT NOT NULL,
        void_reason TEXT NOT NULL,
        voided_by TEXT NOT NULL,
        voided_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_voided_open_orders_at ON voided_open_orders(voided_at DESC)');
  }

  static Future<void> upgradeVoidedOpenOrdersV14(Database db) async {
    await createTableVoidedOpenOrders(db);
  }

  static Future<void> upgradeVoidedOpenOrdersV27(Database db) async {
    for (final sql in [
      'ALTER TABLE voided_open_orders ADD COLUMN client_uuid TEXT',
      'ALTER TABLE voided_open_orders ADD COLUMN is_synced INTEGER NOT NULL DEFAULT 0',
      'ALTER TABLE voided_open_orders ADD COLUMN sync_rejected INTEGER NOT NULL DEFAULT 0',
    ]) {
      try {
        await db.execute(sql);
      } catch (e) {
        debugPrint('$sql dilewati: $e');
      }
    }
    final missing = await db.query('voided_open_orders',
        columns: ['id'], where: 'client_uuid IS NULL');
    for (final row in missing) {
      await db.update(
        'voided_open_orders',
        {'client_uuid': Product.generateClientUuid()},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_voided_open_orders_uuid ON voided_open_orders(client_uuid)');
  }

  Future<void> archiveVoidedOpenOrder(VoidedOpenOrder voided) async {
    final db = await database;
    await db.insert('voided_open_orders', voided.toDb());
  }

  Future<List<VoidedOpenOrder>> getVoidedOpenOrders({int limit = 200}) async {
    final db = await database;
    final maps = await db.query(
      'voided_open_orders',
      orderBy: 'voided_at DESC',
      limit: limit,
    );
    return maps.map((m) => VoidedOpenOrder.fromDb(m)).toList();
  }

  Future<List<VoidedOpenOrder>> getVoidedOpenOrdersBetween(
      DateTime from, DateTime to) async {
    final db = await database;
    final maps = await db.query(
      'voided_open_orders',
      where: 'voided_at >= ? AND voided_at < ?',
      whereArgs: [
        from.toUtc().millisecondsSinceEpoch,
        to.toUtc().millisecondsSinceEpoch,
      ],
      orderBy: 'voided_at DESC',
    );
    return maps.map((m) => VoidedOpenOrder.fromDb(m)).toList();
  }

  Future<int> countVoidedOpenOrders() async {
    final db = await database;
    final result =
        await db.rawQuery('SELECT COUNT(*) AS c FROM voided_open_orders');
    return (result.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<List<VoidedOpenOrder>> getUnsyncedVoidedOpenOrders() async {
    final db = await database;
    final maps = await db.query(
      'voided_open_orders',
      where: 'is_synced = 0 AND sync_rejected = 0',
      orderBy: 'id ASC',
    );
    return maps.map((m) => VoidedOpenOrder.fromDb(m)).toList();
  }

  Future<void> markVoidedOpenOrderSynced(int id,
      {bool skipSync = false}) async {
    final db = await database;
    await db.update('voided_open_orders', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markVoidedOpenOrderRejected(int id,
      {bool skipSync = false, String? reason}) async {
    final db = await database;
    await db.update('voided_open_orders',
        {'sync_rejected': 1, 'rejected_reason': clipRejectedReason(reason)},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> insertPulledVoidedOpenOrder(VoidedOpenOrder voided,
      {bool skipSync = false}) async {
    final db = await database;
    final map = voided.toDb()..['is_synced'] = 1;
    await db.insert('voided_open_orders', map,
        conflictAlgorithm: ConflictAlgorithm.ignore);
    if (!skipSync) await WriteNotifier.notify();
  }
}
