import 'package:sqflite/sqflite.dart' hide Transaction;
import '../../models/auto_discount.dart';
import '../../services/write_notifier.dart';
import 'local_db_rejections.dart';

mixin LocalDbAutoDiscounts {
  Future<Database> get database;

  static Future<void> createTableAutoDiscounts(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS auto_discounts (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        valid_until TEXT NOT NULL,
        amount INTEGER NOT NULL,
        is_synced INTEGER DEFAULT 0,
        is_deleted INTEGER DEFAULT 0,
        sync_rejected INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS auto_discount_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        auto_discount_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_ad_items_ad ON auto_discount_items(auto_discount_id)');
  }

  Future<List<AutoDiscount>> getAutoDiscounts({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'auto_discounts',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'id ASC',
    );
    if (rows.isEmpty) return [];
    final itemRows = await db.query('auto_discount_items', orderBy: 'id ASC');
    final itemsByDiscount = <int, List<int>>{};
    for (final r in itemRows) {
      final adId = (r['auto_discount_id'] as num).toInt();
      itemsByDiscount
          .putIfAbsent(adId, () => [])
          .add((r['product_id'] as num).toInt());
    }
    return rows.map((r) => _fromRow(r, itemsByDiscount[(r['id'] as num).toInt()] ?? [])).toList();
  }

  Future<List<AutoDiscount>> getUnsyncedAutoDiscounts() async {
    final db = await database;
    final rows = await db.query(
      'auto_discounts',
      where: 'is_synced = 0 AND sync_rejected = 0',
      orderBy: 'id ASC',
    );
    if (rows.isEmpty) return [];
    final itemRows = await db.query('auto_discount_items', orderBy: 'id ASC');
    final itemsByDiscount = <int, List<int>>{};
    for (final r in itemRows) {
      final adId = (r['auto_discount_id'] as num).toInt();
      itemsByDiscount
          .putIfAbsent(adId, () => [])
          .add((r['product_id'] as num).toInt());
    }
    return rows.map((r) => _fromRow(r, itemsByDiscount[(r['id'] as num).toInt()] ?? [])).toList();
  }

  AutoDiscount _fromRow(Map<String, Object?> r, List<int> productIds) {
    return AutoDiscount(
      id: (r['id'] as num).toInt(),
      title: r['title'] as String,
      validUntil: r['valid_until'] as String,
      amount: (r['amount'] as num).toInt(),
      productIds: productIds,
      isSynced: ((r['is_synced'] as num?)?.toInt() ?? 0) == 1,
      isDeleted: ((r['is_deleted'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  Future<AutoDiscount?> _getAutoDiscount(DatabaseExecutor exec, int id) async {
    final rows = await exec.query(
      'auto_discounts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final itemRows = await exec.query(
      'auto_discount_items',
      columns: ['product_id'],
      where: 'auto_discount_id = ?',
      whereArgs: [id],
    );
    return _fromRow(
      rows.first,
      itemRows.map((r) => (r['product_id'] as num).toInt()).toList(),
    );
  }

  Future<int> insertAutoDiscount({
    required String title,
    required String validUntil,
    required int amount,
    required List<int> productIds,
    bool skipSync = false,
  }) async {
    final db = await database;
    final newId = -DateTime.now().microsecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.insert('auto_discounts', {
        'id': newId,
        'title': title,
        'valid_until': validUntil,
        'amount': amount,
        'is_synced': 0,
        'is_deleted': 0,
        'sync_rejected': 0,
      });
      for (final pid in productIds) {
        await txn.insert('auto_discount_items', {
          'auto_discount_id': newId,
          'product_id': pid,
        });
      }
    });
    if (!skipSync) await WriteNotifier.notify();
    return newId;
  }

  Future<void> updateAutoDiscount({
    required int id,
    required String title,
    required String validUntil,
    required int amount,
    required List<int> productIds,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'auto_discounts',
        {
          'title': title,
          'valid_until': validUntil,
          'amount': amount,
          'is_synced': 0,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete('auto_discount_items',
          where: 'auto_discount_id = ?', whereArgs: [id]);
      for (final pid in productIds) {
        await txn.insert('auto_discount_items', {
          'auto_discount_id': id,
          'product_id': pid,
        });
      }
    });
    await WriteNotifier.notify();
  }

  Future<void> softDeleteAutoDiscount(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update(
      'auto_discounts',
      {'is_deleted': 1, 'is_synced': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markAutoDiscountSynced(
    AutoDiscount snapshot, {
    bool skipSync = false,
  }) async {
    final db = await database;
    var marked = false;
    await db.transaction((txn) async {
      final current = await _getAutoDiscount(txn, snapshot.id);
      if (current == null || !current.sameContent(snapshot)) return;
      await txn.update(
        'auto_discounts',
        {'is_synced': 1},
        where: 'id = ?',
        whereArgs: [snapshot.id],
      );
      marked = true;
    });
    if (!skipSync && marked) await WriteNotifier.notify();
  }

  Future<void> replaceAutoDiscountId({
    required int oldId,
    required int newId,
    required AutoDiscount snapshot,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final current = await _getAutoDiscount(txn, oldId);
      final unchanged = current != null && current.sameContent(snapshot);
      await txn.update(
        'auto_discounts',
        {'id': newId, 'is_synced': unchanged ? 1 : 0},
        where: 'id = ?',
        whereArgs: [oldId],
      );
      await txn.update(
        'auto_discount_items',
        {'auto_discount_id': newId},
        where: 'auto_discount_id = ?',
        whereArgs: [oldId],
      );
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> upsertPulledAutoDiscount(
    AutoDiscount ad, {
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      // Perubahan lokal yang belum terkirim tidak boleh ditimpa versi server.
      final local = await txn.query(
        'auto_discounts',
        columns: ['is_synced'],
        where: 'id = ?',
        whereArgs: [ad.id],
        limit: 1,
      );
      if (local.isNotEmpty && (local.first['is_synced'] as num?) == 0) return;
      if (await isLocalRowRejected(txn, 'auto_discounts', ad.id)) return;

      await txn.insert(
        'auto_discounts',
        {
          'id': ad.id,
          'title': ad.title,
          'valid_until': ad.validUntil,
          'amount': ad.amount,
          'is_synced': 1,
          'is_deleted': ad.isDeleted ? 1 : 0,
          'sync_rejected': 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('auto_discount_items',
          where: 'auto_discount_id = ?', whereArgs: [ad.id]);
      for (final pid in ad.productIds) {
        await txn.insert('auto_discount_items', {
          'auto_discount_id': ad.id,
          'product_id': pid,
        });
      }
    });
    if (!skipSync) await WriteNotifier.notify();
  }
}
