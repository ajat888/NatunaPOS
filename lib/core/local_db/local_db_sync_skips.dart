import 'package:sqflite/sqflite.dart' hide Transaction;

/// Baris yang gagal ditarik (transaksi dan produk) dicatat di sini supaya bisa
/// diulang di sync berikutnya. Tanpa ini, penanda waktu tarik data maju
/// melewatinya selamanya.
mixin LocalDbSyncSkips {
  Future<Database> get database;

  static Future<void> createTableSyncSkips(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_skipped_transactions (
        id INTEGER PRIMARY KEY,
        reason TEXT,
        skipped_at INTEGER
      )
    ''');
  }

  Future<void> markTransactionSkipped(int id, String reason) async {
    final db = await database;
    await db.insert(
      'sync_skipped_transactions',
      {
        'id': id,
        'reason': reason,
        'skipped_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<int>> getSkippedTransactionIds() async {
    final db = await database;
    final rows = await db.query('sync_skipped_transactions', columns: ['id']);
    return rows.map((r) => (r['id'] as num).toInt()).toList();
  }

  Future<void> clearTransactionSkipped(int id) async {
    final db = await database;
    await db.delete('sync_skipped_transactions',
        where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> createTableSkippedProducts(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_skipped_products (
        id INTEGER PRIMARY KEY,
        reason TEXT,
        skipped_at INTEGER
      )
    ''');
  }

  Future<void> markProductSkipped(int id, String reason) async {
    final db = await database;
    await db.insert(
      'sync_skipped_products',
      {
        'id': id,
        'reason': reason,
        'skipped_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<int>> getSkippedProductIds() async {
    final db = await database;
    final rows = await db.query('sync_skipped_products', columns: ['id']);
    return rows.map((r) => (r['id'] as num).toInt()).toList();
  }

  Future<void> clearProductSkipped(int id) async {
    final db = await database;
    await db
        .delete('sync_skipped_products', where: 'id = ?', whereArgs: [id]);
  }
}
