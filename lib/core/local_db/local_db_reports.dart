// lib/core/local_db/local_db_reports.dart
import 'package:sqflite/sqflite.dart' hide Transaction;
import '../../models/expense.dart';
import '../../models/transaction.dart';

mixin LocalDbReports {
  Future<Database> get database;

Future<Map<String, int>> getSalesSummaryBetween(
    DateTime from, DateTime to) async {
  final db = await database;
  final r = await db.rawQuery(
    'SELECT '
    '(SELECT COUNT(*) FROM transactions WHERE is_deleted = 0 AND is_voided = 0 AND created_at >= ? AND created_at < ?) AS c, '
    '(SELECT COALESCE(SUM(total), 0) FROM transactions WHERE is_deleted = 0 AND is_voided = 0 AND created_at >= ? AND created_at < ?) AS t, '
    '(SELECT COALESCE(SUM(ti.qty), 0) FROM transaction_items ti INNER JOIN transactions t2 ON ti.transaction_id = t2.id WHERE t2.is_deleted = 0 AND t2.is_voided = 0 AND t2.created_at >= ? AND t2.created_at < ?) AS i',
    [
      from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch,
      from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch,
      from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch,
    ],
  );
  final row = r.first;
  return {
    'count': (row['c'] as num?)?.toInt() ?? 0,
    'total': (row['t'] as num?)?.toInt() ?? 0,
    'items': (row['i'] as num?)?.toInt() ?? 0,
  };
}

  Future<int> getHppBetween(DateTime from, DateTime to) async {
    final db = await database;
    final r = await db.rawQuery(
      'SELECT COALESCE(SUM(ti.hpp * ti.qty), 0) AS h '
      'FROM transaction_items ti '
      'INNER JOIN transactions t ON ti.transaction_id = t.id '
      'WHERE t.is_deleted = 0 AND t.is_voided = 0 '
      'AND t.created_at >= ? AND t.created_at < ?',
      [from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch],
    );
    return (r.first['h'] as num?)?.toInt() ?? 0;
  }

  Future<int> getCashExpectedBetween(DateTime from, DateTime to) async {
    final db = await database;
    final r = await db.rawQuery(
      'SELECT COALESCE(SUM(cash_received - change_amount), 0) AS c '
      'FROM transactions '
      'WHERE is_deleted = 0 AND is_voided = 0 AND payment_method = \'CASH\' '
      'AND created_at >= ? AND created_at < ?',
      [from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch],
    );
    return (r.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, int>> getNonCashSummaryBetween(
      DateTime from, DateTime to) async {
    final db = await database;
    final f = from.toUtc().millisecondsSinceEpoch;
    final t = to.toUtc().millisecondsSinceEpoch;
    final r = await db.rawQuery(
      'SELECT '
      '(SELECT COALESCE(SUM(total), 0) FROM transactions WHERE is_deleted = 0 AND is_voided = 0 AND payment_method = \'QRIS\' AND created_at >= ? AND created_at < ?) AS q, '
      '(SELECT COALESCE(SUM(total), 0) FROM transactions WHERE is_deleted = 0 AND is_voided = 0 AND payment_method IS NULL AND created_at >= ? AND created_at < ?) AS u',
      [f, t, f, t],
    );
    final row = r.first;
    return {
      'qris': (row['q'] as num?)?.toInt() ?? 0,
      'unknown': (row['u'] as num?)?.toInt() ?? 0,
    };
  }

  Future<Map<String, int>> getVoidTransactionsSummaryBetween(
      DateTime from, DateTime to) async {
    final db = await database;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS c, COALESCE(SUM(total), 0) AS t '
      'FROM transactions '
      'WHERE is_deleted = 0 AND is_voided = 1 '
      'AND created_at >= ? AND created_at < ?',
      [from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch],
    );
    final row = r.first;
    return {
      'count': (row['c'] as num?)?.toInt() ?? 0,
      'total': (row['t'] as num?)?.toInt() ?? 0,
    };
  }

  Future<Map<String, int>> getExpenseSummaryBetween(
      DateTime from, DateTime to) async {
    final db = await database;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS c, COALESCE(SUM(e.amount), 0) AS t '
      'FROM expenses e '
      'WHERE e.is_deleted = 0 '
      'AND e.created_at >= ? AND e.created_at < ?',
      [from.toUtc().millisecondsSinceEpoch, to.toUtc().millisecondsSinceEpoch],
    );
    final row = r.first;
    return {
      'count': (row['c'] as num?)?.toInt() ?? 0,
      'total': (row['t'] as num?)?.toInt() ?? 0,
    };
  }

  Future<List<Transaction>> getTransactionsBetween(
      DateTime from, DateTime to, {int? limit = 200}) async {
    final db = await database;
    final txMaps = await db.query(
      'transactions',
      where: 'is_deleted = 0 AND created_at >= ? AND created_at < ?',
      whereArgs: [
        from.toUtc().millisecondsSinceEpoch,
        to.toUtc().millisecondsSinceEpoch,
      ],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    if (txMaps.isEmpty) return [];
    final txIds = txMaps.map((m) => m['id'] as int).toList();
    final ph = List.filled(txIds.length, '?').join(',');
    final itemMaps = await db.query(
      'transaction_items',
      where: 'transaction_id IN ($ph)',
      whereArgs: txIds,
    );
    final itemsByTx = <int, List<TransactionItem>>{};
    for (final m in itemMaps) {
      final item = TransactionItem.fromDb(m);
      itemsByTx.putIfAbsent(item.transactionId, () => []).add(item);
    }
    return txMaps.map((m) {
      final id = m['id'] as int;
      return Transaction.fromDb(m, itemsByTx[id] ?? []);
    }).toList();
  }

  Future<List<Expense>> getExpensesBetween(
      DateTime from, DateTime to, {int? limit = 200}) async {
    final db = await database;
    final maps = await db.query(
      'expenses',
      where: 'is_deleted = 0 AND created_at >= ? AND created_at < ?',
      whereArgs: [
        from.toUtc().millisecondsSinceEpoch,
        to.toUtc().millisecondsSinceEpoch,
      ],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return maps.map((m) => Expense.fromDb(m)).toList();
  }

  Future<List<Map<String, dynamic>>> getProductPerformanceBetween(
      DateTime from, DateTime to) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        t.id AS tx_id,
        t.bill_discount AS bill_discount,
        t.auto_discount AS auto_discount,
        ti.product_id AS product_id,
        ti.product_name AS product_name,
        ti.price AS price,
        ti.hpp AS hpp,
        ti.qty AS qty
      FROM transaction_items ti
      INNER JOIN transactions t ON ti.transaction_id = t.id
      WHERE t.is_deleted = 0 AND t.is_voided = 0
        AND t.created_at >= ? AND t.created_at < ?
      ORDER BY t.id, ti.id
    ''', [
      from.toUtc().millisecondsSinceEpoch,
      to.toUtc().millisecondsSinceEpoch,
    ]);
    final linesByTx = <int, List<Map<String, Object?>>>{};
    final discountByTx = <int, int>{};
    for (final r in rows) {
      final txId = (r['tx_id'] as num).toInt();
      linesByTx.putIfAbsent(txId, () => []).add(r);
      discountByTx[txId] = ((r['bill_discount'] as num?)?.toInt() ?? 0) +
          ((r['auto_discount'] as num?)?.toInt() ?? 0);
    }
    final agg = <int, List<int>>{};
    for (final entry in linesByTx.entries) {
      final lines = entry.value;
      final amounts = [
        for (final l in lines)
          ((l['price'] as num?)?.toInt() ?? 0) *
              ((l['qty'] as num?)?.toInt() ?? 0),
      ];
      final shares = _allocateDiscount(amounts, discountByTx[entry.key] ?? 0);
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        final qty = (l['qty'] as num?)?.toInt() ?? 0;
        final gross = amounts[i];
        final hpp = ((l['hpp'] as num?)?.toInt() ?? 0) * qty;
        final key = (l['product_id'] as num?)?.toInt() ?? -1;
        final a = agg.putIfAbsent(key, () => [0, 0, 0, 0]);
        a[0] += qty;
        a[1] += gross;
        a[2] += gross - shares[i];
        a[3] += hpp;
      }
    }
    final nameById = <int, String>{};
    for (final r in rows.reversed) {
      final pid = (r['product_id'] as num?)?.toInt() ?? -1;
      nameById.putIfAbsent(pid, () => (r['product_name'] as String?) ?? '');
    }
    return agg.entries.map((e) {
      final qty = e.value[0];
      final gross = e.value[1];
      final revenue = e.value[2];
      final totalHpp = e.value[3];
      final unitPrice = qty > 0 ? gross ~/ qty : 0;
      final unitHpp = qty > 0 ? totalHpp ~/ qty : 0;
      return <String, dynamic>{
        'product_id': e.key == -1 ? null : e.key,
        'name': nameById[e.key] ?? '',
        'unit_price': unitPrice,
        'unit_hpp': unitHpp,
        'unit_profit':
            qty > 0 ? (revenue - totalHpp) ~/ qty : unitPrice - unitHpp,
        'qty_sold': qty,
        'revenue': revenue,
        'total_hpp': totalHpp,
        'profit': revenue - totalHpp,
      };
    }).toList()
      ..sort((a, b) => (b['revenue'] as int).compareTo(a['revenue'] as int));
  }

  Future<List<Map<String, dynamic>>> getDailySalesBreakdown(
      DateTime from, DateTime to) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        DATE(created_at / 1000, 'unixepoch', 'localtime') AS day,
        COUNT(*) AS tx_count,
        COALESCE(SUM(total), 0) AS sales
      FROM transactions
      WHERE is_deleted = 0 AND is_voided = 0
        AND created_at >= ? AND created_at < ?
      GROUP BY day
      ORDER BY day ASC
    ''', [
      from.toUtc().millisecondsSinceEpoch,
      to.toUtc().millisecondsSinceEpoch,
    ]);
    return rows
        .map((r) => <String, dynamic>{
              'date': (r['day'] as String?) ?? '',
              'tx_count': (r['tx_count'] as num?)?.toInt() ?? 0,
              'sales': (r['sales'] as num?)?.toInt() ?? 0,
            })
        .toList();
  }
  Future<List<Map<String, dynamic>>> getHourlySalesBreakdown(
    DateTime from, DateTime to) async {
  final db = await database;
  final rows = await db.rawQuery('''
    SELECT
      STRFTIME('%H', created_at / 1000, 'unixepoch', 'localtime') AS hour,
      COUNT(*) AS tx_count,
      COALESCE(SUM(total), 0) AS sales
    FROM transactions
    WHERE is_deleted = 0 AND is_voided = 0
      AND created_at >= ? AND created_at < ?
    GROUP BY hour
    ORDER BY hour ASC
  ''', [
    from.toUtc().millisecondsSinceEpoch,
    to.toUtc().millisecondsSinceEpoch,
  ]);
  return rows
      .map((r) => <String, dynamic>{
            'hour': (r['hour'] as String?) ?? '00',
            'tx_count': (r['tx_count'] as num?)?.toInt() ?? 0,
            'sales': (r['sales'] as num?)?.toInt() ?? 0,
          })
      .toList();
}
}

List<int> _allocateDiscount(List<int> amounts, int discount) {
  final sum = amounts.fold<int>(0, (s, v) => s + v);
  if (sum <= 0 || discount <= 0) {
    return List<int>.filled(amounts.length, 0);
  }
  final last = amounts.lastIndexWhere((v) => v > 0);
  final shares = <int>[];
  var allocated = 0;
  for (var i = 0; i < amounts.length; i++) {
    final share =
        i == last ? discount - allocated : discount * amounts[i] ~/ sum;
    shares.add(share);
    allocated += share;
  }
  return shares;
}