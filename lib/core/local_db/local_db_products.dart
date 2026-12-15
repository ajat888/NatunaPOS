import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../../models/product.dart';
import '../../services/write_notifier.dart';
import 'local_db_rejections.dart';

bool _sameProductRow(Map<String, Object?> row, Product snapshot) {
  return row['name'] == snapshot.name &&
      row['price'] == snapshot.price &&
      ((row['hpp'] as int?) ?? 0) == snapshot.hpp &&
      row['category_id'] == snapshot.categoryId &&
      row['image_url'] == snapshot.imageUrl &&
      row['local_image_path'] == snapshot.localImagePath &&
      ((row['is_deleted'] as int?) ?? 0) == (snapshot.isDeleted ? 1 : 0);
}

mixin LocalDbProducts {
  Future<Database> get database;

  static Future<void> createTableProducts(Database db) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        hpp INTEGER DEFAULT 0,
        category_id INTEGER,
        image_url TEXT,
        local_image_path TEXT,
        is_synced INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0,
        client_uuid TEXT
      )
    ''');
  }

  Future<void> replaceAllProducts(List<Product> serverProducts, {bool skipSync = false}) async {
    final db = await database;
    await db.transaction((txn) async {
      final unsyncedMaps = await txn.query('products', where: 'is_synced = 0 OR sync_rejected = 1');
      final unsyncedIds = unsyncedMaps.map((m) => m['id'] as int).toSet();

      final deletedMaps = await txn.query('products',
          where: 'is_deleted = 1 AND is_synced = 1');
      final deletedIds = deletedMaps.map((m) => m['id'] as int).toSet();

      final existingMaps = await txn.query(
        'products',
        columns: ['id', 'local_image_path', 'image_url'],
        where: 'local_image_path IS NOT NULL',
      );
      final localCacheByPid = <int, ({String path, String? url})>{};
      for (final m in existingMaps) {
        final pid = m['id'] as int;
        final path = m['local_image_path'] as String?;
        final url = m['image_url'] as String?;
        if (path != null && File(path).existsSync()) {
          localCacheByPid[pid] = (path: path, url: url);
        }
      }

      await txn.delete('products', where: 'is_synced = 1 AND is_deleted = 0 AND sync_rejected = 0');

      final batch = txn.batch();
      for (final p in serverProducts) {
        if (unsyncedIds.contains(p.id)) continue;
        if (deletedIds.contains(p.id)) continue;
        final dbMap = p.toDb();
        final cache = localCacheByPid[p.id];
        if (cache != null && p.imageUrl != null && p.imageUrl == cache.url) {
          dbMap['local_image_path'] = cache.path;
        }
        batch.insert('products', dbMap,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<List<Product>> getProducts() async {
    final db = await database;
    final maps =
        await db.query('products', where: 'is_deleted = 0', orderBy: 'id ASC');
    return maps.map((m) => Product.fromDb(m)).toList();
  }

  static Future<void> upgradeProductsV17(Database db) async {
    await db.execute('ALTER TABLE products ADD COLUMN client_uuid TEXT');
    final pending = await db.query('products', columns: ['id'], where: 'id < 0');
    for (final row in pending) {
      await db.update(
        'products',
        {'client_uuid': Product.generateClientUuid()},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  Future<List<Product>> getInactiveProducts() async {
    final db = await database;
    final maps =
        await db.query('products', where: 'is_deleted = 1', orderBy: 'id ASC');
    return maps.map((m) => Product.fromDb(m)).toList();
  }

  Future<List<Product>> getUnsyncedProducts() async {
    final db = await database;
    final maps =
        await db.query('products', where: 'is_synced = 0 AND is_deleted = 0');
    return maps.map((m) => Product.fromDb(m)).toList();
  }

  Future<Set<int>> getPendingProductIds() async {
    final db = await database;
    final maps = await db.query('products', columns: ['id'], where: 'is_synced = 0');
    return maps.map((m) => m['id'] as int).toSet();
  }

  Future<List<Product>> getDeletedProducts() async {
    final db = await database;
    final maps =
        await db.query('products', where: 'is_deleted = 1 AND is_synced = 0');
    return maps.map((m) => Product.fromDb(m)).toList();
  }

  Future<List<Product>> getProductsNeedingImageDownload() async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: "is_deleted = 0 AND image_url IS NOT NULL AND image_url != ''",
    );
    final products = maps.map((m) => Product.fromDb(m)).toList();
    return products.where((p) {
      if (p.localImagePath == null || p.localImagePath!.isEmpty) return true;
      return !File(p.localImagePath!).existsSync();
    }).toList();
  }

  Future<void> updateProductLocalImagePath(int productId, String path, {bool skipSync = false}) async {
    final db = await database;
    await db.update(
      'products',
      {'local_image_path': path},
      where: 'id = ?',
      whereArgs: [productId],
    );
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<List<String>> getAllLocalImagePaths() async {
    final db = await database;
    final maps = await db.query(
      'products',
      columns: ['local_image_path'],
      where: 'local_image_path IS NOT NULL',
    );
    return maps
        .map((m) => m['local_image_path'] as String)
        .where((path) => path.isNotEmpty)
        .toList();
  }

  Future<bool> isProductNameDuplicate(String name, {int? excludeId}) async {
    final db = await database;
    final whereClause = excludeId != null
        ? 'LOWER(name) = ? AND is_deleted = 0 AND id != ?'
        : 'LOWER(name) = ? AND is_deleted = 0';
    final whereArgsList = excludeId != null
        ? [name.toLowerCase().trim(), excludeId]
        : [name.toLowerCase().trim()];

    final maps = await db.query(
      'products',
      where: whereClause,
      whereArgs: whereArgsList,
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  Future<void> upsertProduct(Product product, {bool skipSync = false}) async {
    final db = await database;
    await db.insert('products', product.toDb(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> updateProductFields({
    required int id,
    required String name,
    required int price,
    required int hpp,
    int? categoryId,
    String? imageUrl,
    String? localImagePath,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.update(
      'products',
      {
        'name': name,
        'price': price,
        'hpp': hpp,
        'category_id': categoryId,
        'image_url': imageUrl,
        'local_image_path': localImagePath,
        'is_deleted': 0,
        'is_synced': 0,
        'sync_rejected': 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> upsertProductFromPull(Product product) async {
    final db = await database;
    final existing = await db.query(
      'products',
      columns: ['image_url', 'local_image_path', 'client_uuid', 'sync_rejected', 'is_synced'],
      where: 'id = ?',
      whereArgs: [product.id],
      limit: 1,
    );
    final row = product.toDb();
    if (existing.isNotEmpty) {
      final old = existing.first;
      // Edit lokal yang belum terkirim tidak boleh ditimpa versi server.
      if ((old['is_synced'] as num?) == 0) return;
      final sameImage = old['image_url'] == product.imageUrl;
      row['local_image_path'] = sameImage ? old['local_image_path'] : null;
      row['client_uuid'] = old['client_uuid'];
      row['sync_rejected'] = old['sync_rejected'];
    }
    await db.insert('products', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteProduct(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markProductDeleted(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('products', {'is_deleted': 1, 'is_synced': 0},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> restoreProduct(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('products', {'is_deleted': 0, 'is_synced': 0},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markProductSyncedAndDeleted(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('products', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markProductSynced(int id, {bool skipSync = false}) async {
    final db = await database;
    await db.update('products', {'is_synced': 1},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markProductRejected(int id,
      {bool skipSync = false, String? reason}) async {
    final db = await database;
    await db.update('products',
        {'is_synced': 1, 'sync_rejected': 1, 'rejected_reason': clipRejectedReason(reason)},
        where: 'id = ?', whereArgs: [id]);
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> remapProductCategory(int oldCategoryId, int newCategoryId, {bool skipSync = false}) async {
    final db = await database;
    await db.update(
      'products',
      {'category_id': newCategoryId, 'is_synced': 0},
      where: 'category_id = ?',
      whereArgs: [oldCategoryId],
    );
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markProductPushed({
    required Product snapshot,
    required int? categoryId,
    required String? imageUrl,
    required String? localImagePath,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction<void>((txn) async {
      final rows = await txn.query('products',
          where: 'id = ?', whereArgs: [snapshot.id], limit: 1);
      if (rows.isEmpty || !_sameProductRow(rows.first, snapshot)) return;
      await txn.update(
        'products',
        {
          'category_id': categoryId,
          'image_url': imageUrl,
          'local_image_path': localImagePath,
          'is_synced': 1,
        },
        where: 'id = ?',
        whereArgs: [snapshot.id],
      );
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> transactionalReplaceProduct({
    required int oldId,
    required Product snapshot,
    required Product newProduct,
    required int newServerId,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('products',
          where: 'id = ?', whereArgs: [oldId], limit: 1);
      final carried = (rows.isNotEmpty && !_sameProductRow(rows.first, snapshot))
          ? {...rows.first, 'id': newServerId, 'is_synced': 0}
          : {...newProduct.toDb(), 'client_uuid': snapshot.clientUuid};
      await txn.insert('products', carried,
          conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.update(
        'transaction_items',
        {'product_id': newServerId},
        where: 'product_id = ?',
        whereArgs: [oldId],
      );
      await txn.update(
        'open_order_items',
        {'product_id': newServerId},
        where: 'product_id = ?',
        whereArgs: [oldId],
      );
      // Diskon otomatis juga menyimpan ID produk lokal; tanpa ini, diskon
      // mengacu ke ID yang sudah tidak ada dan gagal dikirim selamanya.
      await txn.update(
        'auto_discount_items',
        {'product_id': newServerId},
        where: 'product_id = ?',
        whereArgs: [oldId],
      );
      await txn.delete('products', where: 'id = ?', whereArgs: [oldId]);
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> markMissingProductsAsDeleted(List<int> serverIds) async {
  final db = await database;
  final localActive = await db.query('products', columns: ['id'], where: 'is_synced = 1 AND is_deleted = 0 AND sync_rejected = 0');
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
    batch.update('products', {'is_deleted': 1}, where: 'id = ?', whereArgs: [id]);
  }
  await batch.commit(noResult: true);
  }
}