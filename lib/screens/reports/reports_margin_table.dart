part of '../reports_screen.dart';

int _netUnitPrice(Map<String, dynamic> p) {
  final qty = p['qty_sold'] as int;
  return qty > 0 ? (p['revenue'] as int) ~/ qty : 0;
}

double _marginPct(Map<String, dynamic> p) {
  final price = _netUnitPrice(p);
  final hpp = p['unit_hpp'] as int;
  return price > 0 ? (price - hpp) / price * 100 : 0;
}

class _ReportsMarginTable extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  const _ReportsMarginTable({required this.products});

  @override
  Widget build(BuildContext context) {
    final rows = products.where((p) => (p['unit_price'] as int) > 0).toList()
      ..sort((a, b) => _marginPct(a).compareTo(_marginPct(b)));
    if (rows.isEmpty) return const SizedBox.shrink();

    final fmt = NumberFormat.decimalPattern('id');
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: Text(
            'Keuntungan per Menu (${rows.length})',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          subtitle: const Text(
            'Diurutkan dari untung terkecil. Menu di bawah 30% perlu dievaluasi sebelum diberi diskon.',
            style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
          ),
          children: [for (final p in rows) _marginRow(p, fmt)],
        ),
      ),
    );
  }

  Widget _marginRow(Map<String, dynamic> p, NumberFormat fmt) {
    final price = _netUnitPrice(p);
    final hpp = p['unit_hpp'] as int;
    final margin = price - hpp;
    final pct = _marginPct(p);
    final tipis = pct < 30;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['name'] as String,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Harga Rp ${fmt.format(price)} • Modal Rp ${fmt.format(hpp)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLightColor,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Rp ${fmt.format(margin)} (${pct.toStringAsFixed(0)}%)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: tipis ? AppTheme.dangerColor : AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
