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
    final input = _validatedAutoDiscountInput(
      title: title,
      amount: amount,
      productIds: productIds,
    );
    await _ensureNoDuplicateAutoDiscount(
      productIds: input.productIds,
      exceptId: null,
    );
    await _localDb.insertAutoDiscount(
      title: input.title,
      validUntil: _formatAutoDiscountDate(validUntil),
      amount: amount,
      productIds: input.productIds,
    );
  }

  Future<void> updateAutoDiscount({
    required int id,
    required String title,
    required DateTime validUntil,
    required int amount,
    required List<int> productIds,
  }) async {
    final input = _validatedAutoDiscountInput(
      title: title,
      amount: amount,
      productIds: productIds,
    );
    await _ensureNoDuplicateAutoDiscount(
      productIds: input.productIds,
      exceptId: id,
    );
    await _localDb.updateAutoDiscount(
      id: id,
      title: input.title,
      validUntil: _formatAutoDiscountDate(validUntil),
      amount: amount,
      productIds: input.productIds,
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

  ({String title, List<int> productIds}) _validatedAutoDiscountInput({
    required String title,
    required int amount,
    required List<int> productIds,
  }) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) throw Exception('Judul diskon wajib diisi');
    if (productIds.isEmpty) throw Exception('Pilih minimal satu menu');
    if (amount <= 0) throw Exception('Nominal diskon harus lebih dari 0');
    return (title: cleanTitle, productIds: productIds.toSet().toList());
  }

  Future<void> _ensureNoDuplicateAutoDiscount({
    required List<int> productIds,
    required int? exceptId,
  }) async {
    final existing = await _localDb.getAutoDiscounts();
    final duplicate = existing.any(
      (r) =>
          r.id != exceptId &&
          r.isActiveOn(DateTime.now()) &&
          AutoDiscountMath.isSameProductSet(r.productIds, productIds),
    );
    if (duplicate) {
      throw Exception('Sudah ada diskon untuk kombinasi menu ini');
    }
  }

  String _formatAutoDiscountDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
