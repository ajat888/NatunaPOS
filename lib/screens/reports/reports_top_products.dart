part of '../reports_screen.dart';

int _moneyOf(Map<String, dynamic> p, String key) =>
    (p[key] as num?)?.toInt() ?? 0;

double _marginOf(Map<String, dynamic> p) {
  final revenue = _moneyOf(p, 'revenue');
  return revenue > 0 ? _moneyOf(p, 'profit') / revenue * 100 : 0.0;
}

String _medal(int index) {
  if (index == 0) return '\u{1F947}';
  if (index == 1) return '\u{1F948}';
  if (index == 2) return '\u{1F949}';
  return '${index + 1}.';
}

class _ReportsTopProducts extends StatelessWidget {
  final List<Map<String, dynamic>> topProducts;
  const _ReportsTopProducts({required this.topProducts});

  @override
  Widget build(BuildContext context) {
    if (topProducts.isEmpty) return const SizedBox.shrink();

    final fmt = NumberFormat.decimalPattern('id');
    final top10 = topProducts.take(10).toList();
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
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          title: const Row(
            children: [
              Icon(Icons.star, color: Colors.amber, size: 18),
              SizedBox(width: 6),
              Text(
                'MENU TERLARIS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppTheme.textLightColor,
                ),
              ),
            ],
          ),
          children: [
            for (int i = 0; i < top10.length; i++) _productRow(top10[i], i, fmt),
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
    final pctColor =
        isLowMargin ? AppTheme.dangerColor : AppTheme.textLightColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(_medal(index), style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p['name'] as String,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
                Row(
                  children: [
                    Text(
                      'Omzet: Rp ${fmt.format(revenue)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textLightColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Untung: Rp ${fmt.format(profit)}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: profit > 0
                            ? Colors.green.shade700
                            : AppTheme.dangerColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(Margin ${margin.toStringAsFixed(0)}%)',
                      style: TextStyle(fontSize: 10, color: pctColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${p['qty_sold']}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              const Text(
                'porsi',
                style: TextStyle(
                  fontSize: 10,
                  color: AppTheme.textLightColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
