import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqflite/sqflite.dart' hide Transaction;

mixin LocalDbTransactionsMigrations {
  static Future<void> createTableTransactionsLegacy(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id INTEGER PRIMARY KEY,
        total INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        is_synced INTEGER DEFAULT 0,
        is_deleted INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaction_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        price INTEGER NOT NULL,
        hpp INTEGER NOT NULL,
        qty INTEGER NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_tx_items_tx ON transaction_items(transaction_id)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_tx_created ON transactions(created_at)');
  }

  static Future<void> upgradeTransactionsV8(Database db) async {
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN cash_received INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.cash_received already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN change_amount INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.change_amount already exists: $e');
    }
    try {
      await db.execute('ALTER TABLE transactions ADD COLUMN table_number TEXT');
    } catch (e) {
      debugPrint('transactions.table_number already exists: $e');
    }
    try {
      await db.execute('ALTER TABLE transactions ADD COLUMN order_type TEXT');
    } catch (e) {
      debugPrint('transactions.order_type already exists: $e');
    }
  }

  static Future<void> upgradeTransactionsV9(Database db) async {
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN subtotal INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.subtotal already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN bill_discount INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.bill_discount already exists: $e');
    }
    try {
      await db.execute(
          "ALTER TABLE transactions ADD COLUMN discount_type TEXT DEFAULT 'nominal'");
    } catch (e) {
      debugPrint('transactions.discount_type already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN discount_value INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.discount_value already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN tax_rate REAL DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.tax_rate already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN tax_amount INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.tax_amount already exists: $e');
    }
  }

  static Future<void> upgradeTransactionsV11(Database db) async {
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN parent_order_key TEXT');
    } catch (e) {
      debugPrint('transactions.parent_order_key already exists: $e');
    }
  }

  static Future<void> upgradeTransactionsV13(Database db) async {
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN is_voided INTEGER DEFAULT 0');
    } catch (e) {
      debugPrint('transactions.is_voided already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN void_reason TEXT');
    } catch (e) {
      debugPrint('transactions.void_reason already exists: $e');
    }
    try {
      await db.execute('ALTER TABLE transactions ADD COLUMN voided_by TEXT');
    } catch (e) {
      debugPrint('transactions.voided_by already exists: $e');
    }
    try {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN voided_at INTEGER');
    } catch (e) {
      debugPrint('transactions.voided_at already exists: $e');
    }
  }

  static Future<void> upgradeTransactionsV18(Database db) async {
  try {
    await db.execute(
        'ALTER TABLE transactions ADD COLUMN payment_method TEXT');
  } catch (e) {
    debugPrint('transactions.payment_method already exists: $e');
  }
}
}
