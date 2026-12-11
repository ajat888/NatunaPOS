part of 'supabase_service.dart';

extension SupabaseServiceAutoDiscount on SupabaseService {
  Future<List<AutoDiscount>> getLocalAutoDiscounts() =>
      _localDb.getAutoDiscounts();

  Future<void> createAutoDiscount({
    required String title,
    required DateTime validUntil,
    required int amount,
    required List<int> productIds,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) throw Exception('Judul diskon wajib diisi');
    if (productIds.isEmpty) throw Exception('Pilih minimal satu menu');
    if (amount <= 0) throw Exception('Nominal diskon harus lebih dari 0');

    final existing = await _localDb.getAutoDiscounts();
    final duplicate = existing.any(
      (r) => AutoDiscountMath.isSameProductSet(r.productIds, productIds),
    );
    if (duplicate) {
      throw Exception('Sudah ada diskon untuk kombinasi menu ini');
    }

    final validUntilStr = '${validUntil.year.toString().padLeft(4, '0')}-'
        '${validUntil.month.toString().padLeft(2, '0')}-'
        '${validUntil.day.toString().padLeft(2, '0')}';

    await _localDb.insertAutoDiscount(
      title: cleanTitle,
      validUntil: validUntilStr,
      amount: amount,
      productIds: productIds.toSet().toList(),
    );
  }

  Future<void> deleteAutoDiscount(int id) =>
      _localDb.softDeleteAutoDiscount(id);

  Future<AutoDiscountResult> computeAutoDiscount({
    required Map<int, int> qtyByProductId,
    required int subtotal,
  }) async {
    final rules = await _localDb.getAutoDiscounts();
    final active = rules.where((r) => r.isActiveOn(DateTime.now())).toList();
    return AutoDiscountMath.apply(
      qtyByProductId: qtyByProductId,
      subtotal: subtotal,
      rules: active,
    );
  }

  Map<int, int> qtyByProductFromLines(List<TransactionLine> lines) {
    final map = <int, int>{};
    for (final line in lines) {
      final pid = line.productId;
      if (pid == null || line.qty <= 0) continue;
      map[pid] = (map[pid] ?? 0) + line.qty;
    }
    return map;
  }
}
