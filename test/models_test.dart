import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/models/auto_discount.dart';
import 'package:natunapos/models/category.dart';
import 'package:natunapos/models/expense_category.dart';
import 'package:natunapos/models/expense_item.dart';
import 'package:natunapos/models/product.dart';
import 'package:natunapos/models/transaction.dart';

void main() {
  group('Product Model', () {
    test('JSON to Model and Model to DB must be consistent', () {
      final json = {
        'id': 1,
        'name': 'Kopi Susu',
        'price': 15000,
        'hpp': 5000,
        'category_id': 2,
        'image_url': 'https://example.com/img.jpg',
        'is_active': true,
      };
      
      final product = Product.fromJson(json);
      expect(product.name, 'Kopi Susu');
      
      final dbMap = product.toDb();
      expect(dbMap['is_synced'], 1);
      expect(dbMap['is_deleted'], 0);
      
      final fromDb = Product.fromDb(dbMap);
      expect(fromDb.name, 'Kopi Susu');
      expect(fromDb.price, 15000);
    });
  });

  group('Product client uuid', () {
    test('clientUuid survives DB round trip', () {
      final p = Product(id: -1, name: 'Teh', price: 5000, hpp: 0, clientUuid: 'abc-123');
      expect(Product.fromDb(p.toDb()).clientUuid, 'abc-123');
    });

    test('generated uuid is RFC 4122 v4 format', () {
      final uuid = Product.generateClientUuid();
      final pattern = RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
      expect(pattern.hasMatch(uuid), isTrue);
    });
  });

  group('Transaction Model', () {
    test('Voided transaction should be parsed correctly from DB', () {
      final dbMap = {
        'id': 99,
        'total': 50000,
        'subtotal': 50000,
        'bill_discount': 0,
        'discount_type': 'nominal',
        'discount_value': 0,
        'tax_rate': 0.0,
        'tax_amount': 0,
        'created_at': 1700000000000,
        'is_synced': 1,
        'cash_received': 50000,
        'change_amount': 0,
        'is_voided': 1,
        'void_reason': 'Salah input',
        'voided_by': 'Kasir 1',
        'voided_at': 1700000005000,
      };

      final tx = Transaction.fromDb(dbMap, []);
      expect(tx.isVoided, true);
      expect(tx.voidReason, 'Salah input');
      expect(tx.voidedAt, isNotNull);
    });
  });

  group('AutoDiscount sync snapshot', () {
    test('sameContent detects edits, delete, and item changes', () {
      const base = AutoDiscount(
        id: -1,
        title: 'Paket',
        validUntil: '2026-12-31',
        amount: 5000,
        productIds: [1, 2],
      );

      expect(base.sameContent(base.copyWith(productIds: [2, 1])), isTrue);
      expect(base.sameContent(base.copyWith(id: 7, isSynced: true)), isTrue);
      expect(base.sameContent(base.copyWith(productIds: [1])), isFalse);
      expect(base.sameContent(base.copyWith(isDeleted: true)), isFalse);
      expect(
        base.sameContent(
          const AutoDiscount(
            id: -1,
            title: 'Paket',
            validUntil: '2026-12-31',
            amount: 6000,
            productIds: [1, 2],
          ),
        ),
        isFalse,
      );
    });
  });

  group('Kategori dan item client uuid', () {
    test('clientUuid category survives DB round trip', () {
      final c = Category(id: -1, name: 'Bahan', clientUuid: 'cat-uuid-1');
      expect(Category.fromDb(c.toDb()).clientUuid, 'cat-uuid-1');
    });

    test('clientUuid expense category survives DB round trip', () {
      final c = ExpenseCategory(id: -1, name: 'Listrik', clientUuid: 'ec-uuid-1');
      expect(ExpenseCategory.fromDb(c.toDb()).clientUuid, 'ec-uuid-1');
    });

    test('clientUuid expense item survives DB round trip', () {
      final it = ExpenseItem(id: -1, categoryId: 2, name: 'Air', clientUuid: 'ei-uuid-1');
      expect(ExpenseItem.fromDb(it.toDb()).clientUuid, 'ei-uuid-1');
    });

    test('copyWith keeps clientUuid when name changes', () {
      final c = Category(id: -1, name: 'Bahan', clientUuid: 'cat-uuid-2');
      expect(c.copyWith(name: 'Bahan baru').clientUuid, 'cat-uuid-2');
    });
  });
}
