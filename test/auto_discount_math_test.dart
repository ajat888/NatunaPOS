import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/core/auto_discount_math.dart';
import 'package:natunapos/models/auto_discount.dart';

AutoDiscount _rule({
  int id = 1,
  String title = 'Jumat Berkah',
  String validUntil = '2026-12-31',
  int amount = 5000,
  required List<int> productIds,
  bool isDeleted = false,
}) {
  return AutoDiscount(
    id: id,
    title: title,
    validUntil: validUntil,
    amount: amount,
    productIds: productIds,
    isDeleted: isDeleted,
  );
}

void main() {
  group('AutoDiscountMath.apply', () {
    test('diskon berlaku jika semua menu terpilih ada di pesanan', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 1, 2: 1},
        subtotal: 30000,
        rules: [_rule(productIds: [1, 2], amount: 5000)],
      );
      expect(res.discountTotal, 5000);
      expect(res.applied.single.title, 'Jumat Berkah');
    });

    test('diskon tidak berlaku jika salah satu menu tidak ada', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 3},
        subtotal: 30000,
        rules: [_rule(productIds: [1, 2], amount: 5000)],
      );
      expect(res.discountTotal, 0);
      expect(res.applied, isEmpty);
    });

    test('menu dengan qty 0 dianggap tidak ada', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 1, 2: 0},
        subtotal: 30000,
        rules: [_rule(productIds: [1, 2], amount: 5000)],
      );
      expect(res.discountTotal, 0);
    });

    test('dua diskon yang beririsan keduanya berlaku, harga menu tidak dipotong dua kali', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 1, 2: 1, 3: 1},
        subtotal: 60000,
        rules: [
          _rule(id: 1, title: 'A+B', productIds: [1, 2], amount: 5000),
          _rule(id: 2, title: 'B+C', productIds: [2, 3], amount: 4000),
        ],
      );
      expect(res.discountTotal, 9000);
      expect(res.applied.map((a) => a.title), ['A+B', 'B+C']);
    });

    test('total potongan dibatasi subtotal, tidak boleh minus', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 1, 2: 1, 3: 1},
        subtotal: 6000,
        rules: [
          _rule(id: 1, productIds: [1, 2], amount: 5000),
          _rule(id: 2, productIds: [2, 3], amount: 4000),
        ],
      );
      expect(res.discountTotal, 6000);
      expect(res.applied.map((a) => a.amount), [5000, 1000]);
    });

    test('subtotal 0 atau negatif menghasilkan potongan 0', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 1},
        subtotal: 0,
        rules: [_rule(productIds: [1], amount: 5000)],
      );
      expect(res.discountTotal, 0);
    });

    test('aturan tanpa menu diabaikan', () {
      final res = AutoDiscountMath.apply(
        qtyByProductId: {1: 1},
        subtotal: 30000,
        rules: [_rule(productIds: const [], amount: 5000)],
      );
      expect(res.discountTotal, 0);
    });
  });

  group('AutoDiscountMath.isSameProductSet', () {
    test('urutan tidak berpengaruh', () {
      expect(AutoDiscountMath.isSameProductSet([1, 2], [2, 1]), isTrue);
    });

    test('himpunan beririsan bukan duplikat', () {
      expect(AutoDiscountMath.isSameProductSet([1, 2], [1, 3]), isFalse);
      expect(AutoDiscountMath.isSameProductSet([1, 2], [2, 3]), isFalse);
    });

    test('jumlah menu berbeda bukan duplikat', () {
      expect(AutoDiscountMath.isSameProductSet([1, 2], [1, 2, 3]), isFalse);
    });
  });

  group('AutoDiscountMath detail struk', () {
    test('encode lalu decode menghasilkan data yang sama', () {
      const applied = [
        AppliedAutoDiscount(title: 'A+B', amount: 5000),
        AppliedAutoDiscount(title: 'B+C', amount: 4000),
      ];
      final raw = AutoDiscountMath.encodeDetail(applied);
      final back = AutoDiscountMath.decodeDetail(raw);
      expect(back.map((a) => a.title), ['A+B', 'B+C']);
      expect(back.map((a) => a.amount), [5000, 4000]);
    });

    test('tanpa diskon tidak disimpan dan decode null aman', () {
      expect(AutoDiscountMath.encodeDetail(const []), isNull);
      expect(AutoDiscountMath.decodeDetail(null), isEmpty);
      expect(AutoDiscountMath.decodeDetail(''), isEmpty);
    });
  });

  group('AutoDiscount.isActiveOn', () {
    final today = DateTime(2026, 12, 12);

    test('aktif pada hari berakhir (batas inklusif)', () {
      expect(_rule(validUntil: '2026-12-12', productIds: [1]).isActiveOn(today), isTrue);
    });

    test('tidak aktif setelah tanggal berakhir', () {
      expect(_rule(validUntil: '2026-12-11', productIds: [1]).isActiveOn(today), isFalse);
    });

    test('diskon yang dihapus tidak aktif', () {
      expect(
        _rule(validUntil: '2026-12-31', productIds: [1], isDeleted: true).isActiveOn(today),
        isFalse,
      );
    });
  });
}
