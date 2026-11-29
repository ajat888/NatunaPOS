part of '../reports_screen.dart';

double _marginPct(Map<String, dynamic> product) {
  final price = (product['unit_price'] as num?)?.toInt() ?? 0;
  final hpp = (product['unit_hpp'] as num?)?.toInt() ?? 0;
  return price > 0 ? (price - hpp) / price * 100 : 0;
}

class _ReportsMarginTable extends StatefulWidget {
  final List<Map<String, dynamic>> products;

  const _ReportsMarginTable({required this.products});

  @override
  State<_ReportsMarginTable> createState() => _ReportsMarginTableState();
}

class _ReportsMarginTableState extends State<_ReportsMarginTable> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.products
        .where((product) => ((product['unit_price'] as num?)?.toInt() ?? 0) > 0)
        .toList()
      ..sort((a, b) => _marginPct(a).compareTo(_marginPct(b)));
    if (rows.isEmpty) return const SizedBox.shrink();

    final shown = _showAll ? rows : rows.take(4).toList();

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
          const Text(
            'Untung per Menu',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Per porsi, dari harga jual. Diurutkan dari untung paling tipis. '
            'Menu dengan sisa untung di bawah ${_kMarginTipisPct.toStringAsFixed(0)}% '
            'sebaiknya tidak diberi diskon.',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textLightColor,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0)
              const Divider(height: 16, color: Color(0xFFE2E8F0)),
            _marginRow(shown[i]),
          ],
          if (rows.length > 4) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _showAll = !_showAll),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _showAll
                      ? 'Tampilkan lebih sedikit'
                      : 'Tampilkan semua (${rows.length} menu)',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          const Text(
            'Untung di sini untung kotor per porsi: harga jual dikurangi modal '
            'bahan. Belum dipotong biaya tetap.',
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

  Widget _marginRow(Map<String, dynamic> product) {
    final price = (product['unit_price'] as num?)?.toInt() ?? 0;
    final hpp = (product['unit_hpp'] as num?)?.toInt() ?? 0;
    final margin = price - hpp;
    final percent = _marginPct(product);
    final thin = percent < _kMarginTipisPct;
    final qty = (product['qty_sold'] as num?)?.toInt() ?? 0;
    final name = product['name'] as String? ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (thin) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: AppTheme.dangerColor.withOpacity(0.5)),
                        ),
                        child: const Text(
                          'Tipis',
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
                Text(
                  'Harga ${_rp(price)} · modal bahan ${_rp(hpp)} · terjual $qty porsi',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLightColor,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Untung ${_rp(margin)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: thin ? AppTheme.dangerColor : AppTheme.primaryColor,
                ),
              ),
              Text(
                'sisa ${percent.toStringAsFixed(0)}% dari harga',
                style: TextStyle(
                  fontSize: 10,
                  color:
                      thin ? AppTheme.dangerColor : AppTheme.textLightColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}