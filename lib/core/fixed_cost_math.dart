class FixedCostMath {
  FixedCostMath._();

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 1).subtract(const Duration(days: 1)).day;

  static int share({
    required int monthly,
    required DateTime from,
    required DateTime to,
  }) {
    if (monthly <= 0) return 0;
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    if (end.isBefore(start)) return 0;
    var total = 0;
    var cursor = DateTime(start.year, start.month, 1);
    while (!cursor.isAfter(end)) {
      final daysIn = daysInMonth(cursor.year, cursor.month);
      final monthStart = DateTime(cursor.year, cursor.month, 1);
      final monthEnd = DateTime(cursor.year, cursor.month, daysIn);
      final first = start.isAfter(monthStart) ? start : monthStart;
      final last = end.isBefore(monthEnd) ? end : monthEnd;
      final covered = last.difference(first).inDays + 1;
      if (covered >= daysIn) {
        total += monthly;
      } else if (covered > 0) {
        total += (monthly * covered + daysIn ~/ 2) ~/ daysIn;
      }
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return total;
  }

  static int coveragePercent({
    required int fixedCost,
    required int profit,
  }) {
    if (fixedCost <= 0 || profit <= 0) return 0;
    if (profit >= fixedCost) return 100;
    return profit * 100 ~/ fixedCost;
  }

  static double coverageRatio({
    required int fixedCost,
    required int profit,
  }) {
    if (fixedCost <= 0 || profit <= 0) return 0;
    final ratio = profit / fixedCost;
    return ratio > 1 ? 1 : ratio;
  }

  static int? revenueToCloseGap({
    required int gap,
    required int grossProfit,
    required int sales,
  }) {
    if (gap <= 0) return 0;
    if (sales <= 0 || grossProfit <= 0) return null;
    return (gap * sales + grossProfit - 1) ~/ grossProfit;
  }

  static int perDay(int amount, int days) {
    if (amount <= 0 || days <= 0) return 0;
    return (amount + days - 1) ~/ days;
  }
}