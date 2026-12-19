part of '../reports_screen.dart';

int _moneyOf(Map<String, dynamic> p, String key) =>
    (p[key] as num?)?.toInt() ?? 0;

double _marginOf(Map<String, dynamic> p) {
  final revenue = _moneyOf(p, 'revenue');
  return revenue > 0 ? _moneyOf(p, 'profit') / revenue * 100 : 0.0;
}

class _ReportsTopProducts extends StatelessWidget {
  final List<Map<String, dynamic>> topProducts;
  const _ReportsTopProducts({required this.topProducts});

  @override
  Widget build(BuildContext context) {
    if (topProducts.isEmpty) return const SizedBox.shrink();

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
            'Menu Terlaris (${topProducts.length})',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          children: [
            for (int i = 0; i < topProducts.length; i++)
              _productRow(topProducts[i], i, fmt),
          ],
        ),
      ),
    );
  }

  Widget _productRow(Map<String, dynamic> p, int index, NumberFormat fmt) {
    final revenue = _moneyOf(p, 'revenue');
    final profit = _moneyOf(p, 'profit');
    final margin = _marginOf(p);
    final isLowMargin = margin < 20.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textLightColor,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        p['name'] as String,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isLowMargin) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppTheme.dangerColor.withOpacity(0.5),
                          ),
                        ),
                        child: const Text(
                          'Margin Rendah',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.dangerColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Omzet Rp ${fmt.format(revenue)} • Untung Rp ${fmt.format(profit)} (Margin ${margin.toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLightColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${p['qty_sold']} porsi',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
