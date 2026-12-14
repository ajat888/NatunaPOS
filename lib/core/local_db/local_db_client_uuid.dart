import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart';
import '../../models/product.dart';

const List<String> kClientUuidTables = [
  'categories',
  'expense_categories',
  'expense_items',
];

Future<void> addClientUuidColumns(Database db) async {
  for (final table in kClientUuidTables) {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN client_uuid TEXT');
    } catch (e) {
      debugPrint('$table.client_uuid sudah ada: $e');
    }
    final rows = await db.query(table, columns: ['id'], where: 'client_uuid IS NULL');
    for (final row in rows) {
      await db.update(
        table,
        {'client_uuid': Product.generateClientUuid()},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }
}

Future<String> resolveClientUuid(
    Database db, String table, int id, String? given) async {
  if (given != null && given.isNotEmpty) return given;
  final rows = await db.query(table,
      columns: ['client_uuid'], where: 'id = ?', whereArgs: [id], limit: 1);
  final existing = rows.isEmpty ? null : rows.first['client_uuid'] as String?;
  if (existing != null && existing.isNotEmpty) return existing;
  return Product.generateClientUuid();
}
