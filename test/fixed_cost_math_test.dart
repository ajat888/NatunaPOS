import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/core/fixed_cost_math.dart';

void main() {
  group('FixedCostMath.share', () {
    test('satu bulan penuh memakai angka bulanan apa adanya', () {
      final total = FixedCostMath.share(
        monthly: 3100000,
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 31),
      );
      expect(total, 3100000);
    });

    test('satu hari diprorata sesuai jumlah hari bulan', () {
      final total = FixedCostMath.share(
        monthly: 3000000,
        from: DateTime(2026, 4, 10),
        to: DateTime(2026, 4, 10),
      );
      expect(total, 100000);
    });

    test('rentang lintas bulan dijumlah per bulan', () {
      final total = FixedCostMath.share(
        monthly: 3100000,
        from: DateTime(2026, 3, 30),
        to: DateTime(2026, 4, 2),
      );
      expect(total, 406667);
    });

    test('bulan tanpa biaya tetap menghasilkan nol', () {
      final total = FixedCostMath.share(
        monthly: 0,
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 31),
      );
      expect(total, 0);
    });
  });

  group('FixedCostMath.coverage', () {
    test('persentase tertutup dibatasi seratus', () {
      expect(
        FixedCostMath.coveragePercent(fixedCost: 1000000, profit: 2500000),
        100,
      );
      expect(
        FixedCostMath.coveragePercent(fixedCost: 1000000, profit: 250000),
        25,
      );
      expect(
        FixedCostMath.coveragePercent(fixedCost: 1000000, profit: -50000),
        0,
      );
    });

    test('rasio tutup tidak pernah lebih dari satu', () {
      expect(
        FixedCostMath.coverageRatio(fixedCost: 1000000, profit: 2500000),
        1,
      );
      expect(
        FixedCostMath.coverageRatio(fixedCost: 1000000, profit: 500000),
        0.5,
      );
    });
  });

  group('FixedCostMath.revenueToCloseGap', () {
    test('memakai persentase untung kotor', () {
      final need = FixedCostMath.revenueToCloseGap(
        gap: 500000,
        grossProfit: 2000000,
        sales: 5000000,
      );
      expect(need, 1250000);
    });

    test('tidak bisa dihitung saat untung kotor nol', () {
      expect(
        FixedCostMath.revenueToCloseGap(gap: 500000, grossProfit: 0, sales: 0),
        isNull,
      );
    });

    test('tanpa kekurangan berarti tidak perlu tambahan', () {
      expect(
        FixedCostMath.revenueToCloseGap(
          gap: 0,
          grossProfit: 2000000,
          sales: 5000000,
        ),
        0,
      );
    });
  });

  test('FixedCostMath.perDay membulatkan ke atas', () {
    expect(FixedCostMath.perDay(1000000, 3), 333334);
    expect(FixedCostMath.perDay(0, 3), 0);
    expect(FixedCostMath.perDay(1000000, 0), 0);
  });
}