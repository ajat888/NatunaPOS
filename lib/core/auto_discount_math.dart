import 'dart:convert';
import '../models/auto_discount.dart';

class AppliedAutoDiscount {
  final String title;
  final int amount;

  const AppliedAutoDiscount({required this.title, required this.amount});
}

class AutoDiscountResult {
  final int discountTotal;
  final List<AppliedAutoDiscount> applied;

  const AutoDiscountResult({required this.discountTotal, required this.applied});
}

class AutoDiscountMath {
  AutoDiscountMath._();

  static AutoDiscountResult apply({
    required Map<int, int> qtyByProductId,
    required int subtotal,
    required List<AutoDiscount> rules,
  }) {
    final applied = <AppliedAutoDiscount>[];
    int remaining = subtotal < 0 ? 0 : subtotal;
    int totalDiscount = 0;

    for (final rule in rules) {
      if (rule.productIds.isEmpty || remaining <= 0) continue;
      final allPresent = rule.productIds.every(
        (id) => (qtyByProductId[id] ?? 0) > 0,
      );
      if (!allPresent) continue;

      final take = rule.amount < remaining ? rule.amount : remaining;
      if (take <= 0) continue;
      remaining -= take;
      totalDiscount += take;
      applied.add(AppliedAutoDiscount(title: rule.title, amount: take));
    }

    return AutoDiscountResult(discountTotal: totalDiscount, applied: applied);
  }

  static bool isSameProductSet(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    final setA = a.toSet();
    final setB = b.toSet();
    return setA.length == setB.length && setA.containsAll(setB);
  }

  static String? encodeDetail(List<AppliedAutoDiscount> applied) {
    if (applied.isEmpty) return null;
    return jsonEncode(
      applied.map((a) => {'title': a.title, 'amount': a.amount}).toList(),
    );
  }

  static List<AppliedAutoDiscount> decodeDetail(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List;
    return list.map((e) {
      final map = e as Map<String, dynamic>;
      return AppliedAutoDiscount(
        title: map['title'] as String,
        amount: (map['amount'] as num).toInt(),
      );
    }).toList();
  }
}
