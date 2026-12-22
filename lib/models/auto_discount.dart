class AutoDiscount {
  final int id;
  final String title;
  final String validUntil;
  final int amount;
  final List<int> productIds;
  final bool isSynced;
  final bool isDeleted;

  const AutoDiscount({
    required this.id,
    required this.title,
    required this.validUntil,
    required this.amount,
    required this.productIds,
    this.isSynced = false,
    this.isDeleted = false,
  });

  AutoDiscount copyWith({
    int? id,
    bool? isSynced,
    bool? isDeleted,
    List<int>? productIds,
  }) {
    return AutoDiscount(
      id: id ?? this.id,
      title: title,
      validUntil: validUntil,
      amount: amount,
      productIds: productIds ?? this.productIds,
      isSynced: isSynced ?? this.isSynced,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  bool isActiveOn(DateTime day) {
    final today = '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    return !isDeleted && validUntil.compareTo(today) >= 0;
  }

  bool sameContent(AutoDiscount other) {
    if (title != other.title ||
        validUntil != other.validUntil ||
        amount != other.amount ||
        isDeleted != other.isDeleted) {
      return false;
    }
    final a = productIds.toSet();
    final b = other.productIds.toSet();
    return a.length == b.length && a.containsAll(b);
  }
}
