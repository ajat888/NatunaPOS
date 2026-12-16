import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import '../../models/transaction.dart';
import '../../services/write_notifier.dart';

mixin LocalDbTransactionsPay {
  Future<Database> get database;

  Future<void> _ensureDayOpen(DatabaseExecutor txn, DateTime at) async {
    final key = DateFormat('yyyy-MM-dd').format(at);
    final closed = await txn.query('daily_closings',
        columns: ['id'], where: 'closing_date = ?', whereArgs: [key], limit: 1);
    if (closed.isNotEmpty) {
      throw Exception(
          'Hari ini sudah ditutup. Penjualan baru tidak bisa dicatat.');
    }
  }

  String _itemKey(int? productId, String name, int price, int hpp, int qty) {
    return '$productId|$name|$price|$hpp|$qty';
  }

  bool _sameOrderItems(List<Map<String, Object?>> rows, List<TransactionLine> lines) {
    final current = rows
        .map((r) => _itemKey(
              (r['product_id'] as num?)?.toInt(),
              r['product_name'] as String,
              (r['price'] as num).toInt(),
              (r['hpp'] as num).toInt(),
              (r['qty'] as num).toInt(),
            ))
        .toList()
      ..sort();
    final expected = lines
        .map((l) => _itemKey(l.productId, l.productName, l.price, l.hpp, l.qty))
        .toList()
      ..sort();
    if (current.length != expected.length) return false;
    for (var i = 0; i < current.length; i++) {
      if (current[i] != expected[i]) return false;
    }
    return true;
  }

  Future<void> payOpenOrderAtomic({
    required int transactionId,
    required String orderKey,
    required int total,
    required int subtotal,
    required int billDiscount,
    required String discountType,
    required int discountValue,
    required double taxRate,
    required int taxAmount,
    required DateTime createdAt,
    required List<TransactionLine> lines,
    required int cashReceived,
    required int changeAmount,
    required String? tableNumber,
    required String? orderType,
    required String? paymentMethod,
    int autoDiscount = 0,
    String? autoDiscountName,
    String? notaNo,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await _ensureDayOpen(txn, createdAt);
      final currentRows = await txn.query('open_order_items',
          where: 'order_key = ?', whereArgs: [orderKey]);
      if (!_sameOrderItems(currentRows, lines)) {
        throw Exception(
            'Pesanan berubah sejak pembayaran dibuka. Tutup pembayaran dan buka ulang.');
      }
      await txn.insert('transactions', {
        'id': transactionId,
        'total': total,
        'subtotal': subtotal,
        'bill_discount': billDiscount,
        'discount_type': discountType,
        'discount_value': discountValue,
        'tax_rate': taxRate,
        'tax_amount': taxAmount,
        'created_at': createdAt.toUtc().millisecondsSinceEpoch,
        'is_synced': 0,
        'is_deleted': 0,
        'cash_received': cashReceived,
        'change_amount': changeAmount,
        'table_number': tableNumber,
        'order_type': orderType,
        'parent_order_key': null,
        'is_voided': 0,
        'payment_method': paymentMethod,
        'auto_discount': autoDiscount,
        'auto_discount_name': autoDiscountName,
        'nota_no': notaNo,
      });
      for (final line in lines) {
        await txn.insert('transaction_items', {
          'transaction_id': transactionId,
          'product_id': line.productId,
          'product_name': line.productName,
          'price': line.price,
          'hpp': line.hpp,
          'qty': line.qty,
        });
      }
      await txn.delete('open_order_items',
          where: 'order_key = ?', whereArgs: [orderKey]);
      await txn.delete('open_orders',
          where: 'order_key = ?', whereArgs: [orderKey]);
      await txn.delete('pending_open_order_keys',
          where: 'order_key = ?', whereArgs: [orderKey]);
      await txn.insert(
        'deleted_open_order_keys',
        {
          'order_key': orderKey,
          'deleted_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    if (!skipSync) await WriteNotifier.notify();
  }

  Future<void> payPartialOpenOrderAtomic({
    required int transactionId,
    required String orderKey,
    required int total,
    required int subtotal,
    required int billDiscount,
    required String discountType,
    required int discountValue,
    required double taxRate,
    required int taxAmount,
    required DateTime createdAt,
    required List<TransactionLine> lines,
    required Map<int, int> selectionQtyByItemId,
    required int cashReceived,
    required int changeAmount,
    required String? tableNumber,
    required String? orderType,
    required String? paymentMethod,
    int autoDiscount = 0,
    String? autoDiscountName,
    String? notaNo,
    bool skipSync = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await _ensureDayOpen(txn, createdAt);
      await txn.insert('transactions', {
        'id': transactionId,
        'total': total,
        'subtotal': subtotal,
        'bill_discount': billDiscount,
        'discount_type': discountType,
        'discount_value': discountValue,
        'tax_rate': taxRate,
        'tax_amount': taxAmount,
        'created_at': createdAt.toUtc().millisecondsSinceEpoch,
        'is_synced': 0,
        'is_deleted': 0,
        'cash_received': cashReceived,
        'change_amount': changeAmount,
        'table_number': tableNumber,
        'order_type': orderType,
        'parent_order_key': orderKey,
        'is_voided': 0,
        'payment_method': paymentMethod,
        'auto_discount': autoDiscount,
        'auto_discount_name': autoDiscountName,
        'nota_no': notaNo,
      });
      for (final line in lines) {
        await txn.insert('transaction_items', {
          'transaction_id': transactionId,
          'product_id': line.productId,
          'product_name': line.productName,
          'price': line.price,
          'hpp': line.hpp,
          'qty': line.qty,
        });
      }
      for (final entry in selectionQtyByItemId.entries) {
        final itemId = entry.key;
        final paidQty = entry.value;
        if (paidQty <= 0) continue;
        final rows = await txn.query('open_order_items',
            where: 'id = ?', whereArgs: [itemId], limit: 1);
        if (rows.isEmpty) continue;
        final currentQty = (rows.first['qty'] as num).toInt();
        final newQty = currentQty - paidQty;
        if (newQty <= 0) {
          await txn.delete('open_order_items',
              where: 'id = ?', whereArgs: [itemId]);
        } else {
          await txn.update('open_order_items', {'qty': newQty},
              where: 'id = ?', whereArgs: [itemId]);
        }
      }
      final remaining = await txn.query('open_order_items',
          where: 'order_key = ?', whereArgs: [orderKey], limit: 1);
      if (remaining.isEmpty) {
        await txn.delete('open_orders',
            where: 'order_key = ?', whereArgs: [orderKey]);
        await txn.delete('pending_open_order_keys',
            where: 'order_key = ?', whereArgs: [orderKey]);
        await txn.insert(
          'deleted_open_order_keys',
          {
            'order_key': orderKey,
            'deleted_at': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    if (!skipSync) await WriteNotifier.notify();
  }
}