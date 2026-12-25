import 'package:sqflite/sqflite.dart';
import '../../services/write_notifier.dart';

/// Tabel yang punya kolom penanda penolakan server (sync_rejected + rejected_reason).
const List<String> kRejectableTables = [
  'transactions',
  'products',
  'categories',
  'voided_open_orders',
  'auto_discounts',
  'expense_categories',
  'expense_items',
  'expenses',
];

const Map<String, String> kRejectedTableLabels = {
  'transactions': 'Transaksi',
  'products': 'Produk',
  'categories': 'Kategori',
  'voided_open_orders': 'Void pesanan',
  'auto_discounts': 'Diskon otomatis',
  'expense_categories': 'Kategori pengeluaran',
  'expense_items': 'Item pengeluaran',
  'expenses': 'Pengeluaran',
};

/// Ekspresi SQL untuk label yang ditampilkan per tabel.
const Map<String, String> _rejectedLabelSql = {
  'transactions': "COALESCE(nota_no, 'Transaksi #' || id)",
  'products': 'name',
  'categories': 'name',
  'voided_open_orders': "order_type || COALESCE(' meja ' || table_number, '')",
  'auto_discounts': 'title',
  'expense_categories': 'name',
  'expense_items': 'name',
  'expenses': 'item_name',
};

/// Kolom waktu (epoch ms) per tabel, kalau ada.
const Map<String, String> _rejectedDateColumn = {
  'transactions': 'created_at',
  'voided_open_orders': 'voided_at',
  'expenses': 'created_at',
};

class RejectedRow {
  final String table;
  final int id;
  final String label;
  final DateTime? at;
  final String? reason;

  const RejectedRow({
    required this.table,
    required this.id,
    required this.label,
    required this.at,
    required this.reason,
  });
}

/// Alasan disimpan dibatasi supaya pesan error server yang panjang tidak
/// membengkakkan database lokal.
String? clipRejectedReason(String? reason) {
  if (reason == null) return null;
  return reason.length > 500 ? reason.substring(0, 500) : reason;
}

Future<bool> isLocalRowRejected(
    DatabaseExecutor exec, String table, int id) async {
  final rows = await exec.query(table,
      columns: ['sync_rejected'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1);
  return rows.isNotEmpty && ((rows.first['sync_rejected'] as num?) ?? 0) == 1;
}

Future<void> _addColumnIfMissing(
    Database db, String table, String column, String definition) async {
  final info = await db.rawQuery('PRAGMA table_info($table)');
  if (info.any((row) => row['name'] == column)) return;
  await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
}

/// Migrasi v29: semua tabel yang bisa ditolak server punya sync_rejected dan
/// rejected_reason. Idempoten (aman dijalankan ulang di fresh install).
Future<void> upgradeRejectionsV29(Database db) async {
  for (final table in kRejectableTables) {
    await _addColumnIfMissing(
        db, table, 'sync_rejected', 'INTEGER NOT NULL DEFAULT 0');
    await _addColumnIfMissing(db, table, 'rejected_reason', 'TEXT');
  }
}

mixin LocalDbRejections {
  Future<Database> get database;

  /// Tandai satu baris sebagai ditolak server. Baris tetap di HP, tidak lagi
  /// dicoba ulang, dan muncul di layar Data Ditolak.
  Future<void> markRejectedRow(String table, int id,
      {String? reason, bool skipSync = false}) async {
    final db = await database;
    await db.update(
      table,
      {
        'is_synced': 1,
        'sync_rejected': 1,
        'rejected_reason': clipRejectedReason(reason),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (!skipSync) await WriteNotifier.notify();
  }

  /// Kirim ulang: baris dikembalikan ke antrean sync.
  Future<void> resetRejectedRow(String table, int id) async {
    final db = await database;
    await db.update(
      table,
      {'is_synced': 0, 'sync_rejected': 0, 'rejected_reason': null},
      where: 'id = ? AND sync_rejected = 1',
      whereArgs: [id],
    );
    await WriteNotifier.notify();
  }

  Future<List<RejectedRow>> listRejectedRows() async {
    final db = await database;
    final rows = <RejectedRow>[];
    for (final table in kRejectableTables) {
      final dateCol = _rejectedDateColumn[table];
      final result = await db.rawQuery('''
        SELECT id, ${_rejectedLabelSql[table]} AS label,
               ${dateCol ?? 'NULL'} AS at, rejected_reason AS reason
        FROM $table
        WHERE sync_rejected = 1
        ORDER BY id DESC
      ''');
      for (final r in result) {
        final at = r['at'];
        rows.add(RejectedRow(
          table: table,
          id: (r['id'] as num).toInt(),
          label: (r['label'] as String?) ?? '-',
          at: at is num ? DateTime.fromMillisecondsSinceEpoch(at.toInt()) : null,
          reason: r['reason'] as String?,
        ));
      }
    }
    return rows;
  }

  Future<Map<String, int>> countRejectedSync() async {
    final db = await database;
    final counts = <String, int>{};
    for (final table in kRejectableTables) {
      final result = await db
          .rawQuery('SELECT COUNT(*) AS c FROM $table WHERE sync_rejected = 1');
      counts[table] = Sqflite.firstIntValue(result) ?? 0;
    }
    return counts;
  }
}
