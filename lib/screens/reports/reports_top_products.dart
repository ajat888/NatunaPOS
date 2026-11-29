part of '../reports_screen.dart';

class _ReportsTopProducts extends StatelessWidget {
  final List<Map<String, dynamic>> topProducts;

  const _ReportsTopProducts({required this.topProducts});

  @override
  Widget build(BuildContext context) {
    if (topProducts.isEmpty) return const SizedBox.shrink();

    final top3 = topProducts.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.star, color: Colors.amber, size: 18),
              SizedBox(width: 6),
              Text(
                'MENU PALING LAKU',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppTheme.textLightColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Diurutkan dari jumlah porsi yang terjual paling banyak.',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textLightColor,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(top3.length, (index) {
            final product = top3[index];
            final medal = index == 0 ? '🥇' : (index == 1 ? '🥈' : '🥉');
            final profit = (product['profit'] as num?)?.toInt() ?? 0;
            final revenue = (product['revenue'] as num?)?.toInt() ?? 0;
            final qty = (product['qty_sold'] as num?)?.toInt() ?? 0;
            final margin = _marginPct(product);
            final lowMargin = margin < _kMarginTipisPct;

            return Padding(
              padding: EdgeInsets.only(bottom: index == top3.length - 1 ? 0 : 12),
              child: Row(
                children: [
                  Text(medal, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product['name'] as String? ?? '',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (lowMargin) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.dangerColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                      color: AppTheme.dangerColor
                                          .withOpacity(0.5)),
                                ),
                                child: const Text(
                                  'Untung tipis',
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
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            Text(
                              'Omzet ${_rp(revenue)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textLightColor,
                              ),
                            ),
                            Text(
                              'Untung ${_rp(profit)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: profit > 0
                                    ? Colors.green.shade700
                                    : AppTheme.dangerColor,
                              ),
                            ),
                            Text(
                              '(sisa ${margin.toStringAsFixed(0)}% dari harga)',
                              style: TextStyle(
                                fontSize: 10,
                                color: lowMargin
                                    ? AppTheme.dangerColor
                                    : AppTheme.textLightColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$qty',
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
          }),
          const SizedBox(height: 10),
          const Text(
            'Untung di sini untung kotor dari bahan, belum dipotong biaya tetap.',
            style: TextStyle(
              fontSize: 10,
              color: AppTheme.textLightColor,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}