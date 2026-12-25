part of 'supabase_service.dart';

extension SupabaseServiceData on SupabaseService {
  Future<List<Product>> getLocalProducts() => _localDb.getProducts();
  Future<List<Product>> getLocalInactiveProducts() =>
      _localDb.getInactiveProducts();
  Future<List<Category>> getLocalCategories() => _localDb.getCategories();
  Future<List<Category>> getLocalInactiveCategories() =>
      _localDb.getInactiveCategories();

  Future<bool> isProductNameDuplicate(String name, {int? excludeId}) =>
      _localDb.isProductNameDuplicate(name, excludeId: excludeId);

  Future<void> createProduct({
    required String name,
    required int price,
    required int hpp,
    int? categoryId,
    String? localImagePath,
  }) async {
    final tempId = -DateTime.now().millisecondsSinceEpoch;
    await _localDb.upsertProduct(Product(
      id: tempId,
      name: name,
      price: price,
      hpp: hpp,
      categoryId: categoryId,
      localImagePath: localImagePath,
      isSynced: false,
      clientUuid: Product.generateClientUuid(),
    ));
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required int price,
    required int hpp,
    int? categoryId,
    String? localImagePath,
    String? existingImageUrl,
  }) async {
    await _localDb.updateProductFields(
      id: id,
      name: name,
      price: price,
      hpp: hpp,
      categoryId: categoryId,
      imageUrl: existingImageUrl,
      localImagePath: localImagePath,
    );
  }

  Future<void> deleteProduct(int id) async {
    await _localDb.markProductDeleted(id);
  }

  Future<void> restoreProduct(int id) async {
    await _localDb.restoreProduct(id);
  }

  Future<void> createCategory(String name) async {
    final tempId = -DateTime.now().millisecondsSinceEpoch;
    await _localDb
        .upsertCategory(Category(id: tempId, name: name, isSynced: false));
  }

  Future<void> updateCategory({required int id, required String name}) async {
    await _localDb
        .upsertCategory(Category(id: id, name: name, isSynced: false));
  }

  Future<void> deleteCategory(int id) async {
    await _localDb.markCategoryDeleted(id);
  }

  Future<void> restoreCategory(int id) async {
    await _localDb.restoreCategory(id);
  }

  Future<int> payOpenOrder({
    required String orderKey,
    required int cashReceived,
    required int changeAmount,
    required int billDiscount,
    required String discountType,
    required int discountValue,
    required double taxRate,
    required String paymentMethod,
    int? expectedTotal,
}) async {
    final order = await _localDb.getOpenOrder(orderKey);
    if (order == null) throw Exception('Pesanan tidak ditemukan');

    final subtotal = order.subtotal;
    final now = DateTime.now();
    final transactionId = -now.toUtc().microsecondsSinceEpoch;
    final notaNo = await _localDb.nextNotaNo(await AppSettings.instance.installId());
    final lines = order.items
        .map((e) => TransactionLine(
              productId: e.productId,
              productName: e.productName,
              price: e.price,
              hpp: e.hpp,
              qty: e.qty,
            ))
        .toList();
    final autoResult = await computeAutoDiscount(
      qtyByProductId: qtyByProductFromLines(lines),
      subtotal: subtotal,
    );
    final autoDiscount = autoResult.discountTotal;
    final manualDiscount =
        billDiscount.clamp(0, subtotal - autoDiscount).toInt();
    final dasarPajak = subtotal - autoDiscount - manualDiscount;
    final taxAmount = taxRate > 0 ? (dasarPajak * taxRate / 100).round() : 0;
    final grandTotal = dasarPajak + taxAmount;
    if (expectedTotal != null && expectedTotal != grandTotal) {
      throw Exception(
          'Pesanan berubah sejak pembayaran dibuka (total $grandTotal, bukan $expectedTotal). Tutup pembayaran dan buka ulang.');
    }

    await _localDb.payOpenOrderAtomic(
      transactionId: transactionId,
      orderKey: orderKey,
      total: grandTotal,
      subtotal: subtotal,
      billDiscount: manualDiscount,
      autoDiscount: autoDiscount,
      autoDiscountName: AutoDiscountMath.encodeDetail(autoResult.applied),
      notaNo: notaNo,
      discountType: discountType,
      discountValue: discountValue,
      taxRate: taxRate,
      taxAmount: taxAmount,
      createdAt: now,
      lines: lines,
      cashReceived: cashReceived,
      changeAmount: changeAmount,
      tableNumber: order.orderKey,
      orderType: order.orderType,
      paymentMethod: paymentMethod,
    );
    return transactionId;
  }

  Future<int> payPartialOpenOrder({
    required String orderKey,
    required Map<int, int> selections,
    required int cashReceived,
    required int changeAmount,
    required int billDiscount,
    required String discountType,
    required int discountValue,
    required double taxRate,
    required String paymentMethod,
    int? expectedTotal,
}) async {
    final order = await _localDb.getOpenOrder(orderKey);
    if (order == null) throw Exception('Pesanan tidak ditemukan');

    final itemsById = {for (final item in order.items) item.id: item};
    final lines = <TransactionLine>[];
    int subtotal = 0;
    for (final entry in selections.entries) {
      final item = itemsById[entry.key];
      if (item == null) continue;
      final qty = entry.value;
      if (qty <= 0) continue;
      subtotal += item.price * qty;
      lines.add(TransactionLine(
        productId: item.productId,
        productName: item.productName,
        price: item.price,
        hpp: item.hpp,
        qty: qty,
      ));
    }
    if (lines.isEmpty) throw Exception('Tidak ada item yang dipilih');

    final autoResult = await computeAutoDiscount(
      qtyByProductId: qtyByProductFromLines(lines),
      subtotal: subtotal,
    );
    final autoDiscount = autoResult.discountTotal;
    final manualDiscount =
        billDiscount.clamp(0, subtotal - autoDiscount).toInt();
    final dasarPajak = subtotal - autoDiscount - manualDiscount;
    final taxAmount = taxRate > 0 ? (dasarPajak * taxRate / 100).round() : 0;
    final grandTotal = dasarPajak + taxAmount;
    if (expectedTotal != null && expectedTotal != grandTotal) {
      throw Exception(
          'Pesanan berubah sejak pembayaran dibuka (total $grandTotal, bukan $expectedTotal). Tutup pembayaran dan buka ulang.');
    }

    final now = DateTime.now();
    final transactionId = -now.toUtc().microsecondsSinceEpoch;
    final notaNo = await _localDb.nextNotaNo(await AppSettings.instance.installId());

    await _localDb.payPartialOpenOrderAtomic(
      transactionId: transactionId,
      orderKey: orderKey,
      total: grandTotal,
      subtotal: subtotal,
      billDiscount: manualDiscount,
      autoDiscount: autoDiscount,
      autoDiscountName: AutoDiscountMath.encodeDetail(autoResult.applied),
      notaNo: notaNo,
      discountType: discountType,
      discountValue: discountValue,
      taxRate: taxRate,
      taxAmount: taxAmount,
      createdAt: now,
      lines: lines,
      selectionQtyByItemId: selections,
      cashReceived: cashReceived,
      changeAmount: changeAmount,
      tableNumber: order.orderKey,
      orderType: order.orderType,
      paymentMethod: paymentMethod,
    );
    return transactionId;
  }

  Future<List<Transaction>> getLocalTransactions({int limit = 100}) async {
    return _localDb.getTransactions(limit: limit);
  }

  Future<Transaction?> getLocalTransactionById(int id) async {
    return _localDb.getTransactionById(id);
  }

  Future<Map<String, int>> getTodaySummary() async {
    return _localDb.getTodaySummary();
  }

  Future<List<Transaction>> getLocalSalesForRange(DateTime from, DateTime to) async {
    return _localDb.getSalesWithItemsBetween(from, to);
  }

  Future<Map<String, int>> getLocalSalesSummaryForRange(DateTime from, DateTime to) async {
    return _localDb.getSalesSummaryBetween(from, to);
  }

  Future<void> voidTransaction({
    required int id,
    required String reason,
  }) async {
    final cashier = AppSettings.instance.cashierName.value.trim();
    final voidedBy = cashier.isEmpty ? 'Kasir' : cashier;
    await _localDb.voidTransaction(
      id: id,
      reason: reason.trim(),
      voidedBy: voidedBy,
    );
  }

  Future<void> voidOpenOrder({
    required String orderKey,
    required String reason,
  }) async {
    final cashier = AppSettings.instance.cashierName.value.trim();
    final voidedBy = cashier.isEmpty ? 'Kasir' : cashier;
    await _localDb.voidOpenOrderWithArchive(
      orderKey: orderKey,
      reason: reason.trim(),
      voidedBy: voidedBy,
    );
  }

  Future<List<VoidedOpenOrder>> getTodayVoidedOpenOrders() {
    final now = DateTime.now();
    return _localDb.getVoidedOpenOrdersBetween(
      DateTime(now.year, now.month, now.day),
      DateTime(now.year, now.month, now.day + 1),
    );
  }
}