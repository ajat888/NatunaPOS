part of '../reports_screen.dart';

class _ReportsHeader extends StatelessWidget {
  final ReportSummary summary;

  const _ReportsHeader({required this.summary});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: FixedCostSettings.instance.monthly,
      builder: (context, monthly, _) => _buildCard(context, monthly),
    );
  }

  Widget _buildCard(BuildContext context, int monthly) {
    final hasFixed = monthly > 0;
    final fixedCost = hasFixed
        ? FixedCostMath.share(
            monthly: monthly,
            from: summary.from,
            to: summary.to,
          )
        : 0;
    final result = summary.netProfit - fixedCost;
    final isProfit = result >= 0;
    final color = isProfit ? Colors.green.shade700 : AppTheme.dangerColor;
    final totalBiaya = summary.totalHpp + summary.totalExpenses + fixedCost;
    final caption = hasFixed
        ? (isProfit
            ? 'Untung bersih setelah biaya tetap'
            : 'Rugi setelah biaya tetap')
        : (isProfit
            ? 'Untung belum termasuk biaya tetap'
            : 'Rugi belum termasuk biaya tetap');
    final warning = _warningBanner(fixedCost, result);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isProfit ? 'UNTUNG' : 'RUGI',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.4,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      summary.totalTransactions == 0
                          ? 'Belum ada transaksi di periode ini'
                          : '${summary.totalTransactions} transaksi · ${summary.totalItems} item terjual',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textLightColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                caption,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textLightColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _rp(result.abs()),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 12),
              _line('Penjualan', _rp(summary.totalSales)),
              _line('Total biaya', _rp(totalBiaya), danger: true),
              _line('Uang tunai di laci', _rp(summary.cashExpected)),
              const SizedBox(height: 8),
              Text(
                'Uang tunai belum dipotong belanja bahan. QRIS '
                '${_rp(summary.qrisTotal)} masuk ke rekening.',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textLightColor,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _showMoneyTerms(context),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppTheme.primaryColor,
                  ),
                  icon: const Icon(Icons.help_outline, size: 14),
                  label: const Text(
                    'Apa bedanya penjualan, untung, dan uang di laci?',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Row(
                children: [
                  Icon(Icons.auto_awesome,
                      size: 12, color: AppTheme.textLightColor),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Butuh saran? Ketuk ikon ✨ di kanan atas untuk Analisis AI.',
                      style: TextStyle(
                          fontSize: 11, color: AppTheme.textLightColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (warning != null) ...[
          const SizedBox(height: 10),
          warning,
        ],
      ],
    );
  }

  Widget _line(
    String label,
    String value, {
    bool danger = false,
    bool bold = false,
  }) {
    final style = TextStyle(
      fontSize: 13,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      color: danger ? AppTheme.dangerColor : AppTheme.textColor,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }

  String _topExpenseText() {
    if (summary.expenses.isEmpty) return '';
    final sorted = List<Expense>.from(summary.expenses)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final top = sorted.first;
    return ' Pengeluaran terbesar: ${top.itemName} (${_rp(top.amount)}).';
  }

  Widget? _warningBanner(int fixedCost, int result) {
    if (summary.totalTransactions == 0) {
      final belanja = summary.totalExpenses + summary.totalStockPurchases;
      if (belanja <= 0) return null;
      return _banner(
        icon: Icons.info_outline,
        color: Colors.orange.shade800,
        title: 'Belum ada penjualan, sudah ada belanja',
        message:
            'Belanja ${_rp(belanja)} sudah tercatat tetapi belum ada pemasukan. '
            'Pastikan penjualan memang belum terjadi, bukan belum tercatat.',
      );
    }
    if (result < 0) {
      final biaya = summary.totalHpp + summary.totalExpenses + fixedCost;
      final suffix =
          fixedCost > 0 ? ' setelah biaya tetap' : ' sebelum biaya tetap';
      return _banner(
        icon: Icons.warning_amber_rounded,
        color: AppTheme.dangerColor,
        title: 'Periode ini rugi ${_rp(-result)}$suffix',
        message:
            'Total biaya ${_rp(biaya)} lebih besar dari pemasukan '
            '${_rp(summary.totalSales)}.${_topExpenseText()} '
            'Kurangi pengeluaran atau naikkan harga jual.',
      );
    }
    if (summary.totalStockPurchases == 0 &&
        summary.totalHpp > 0 &&
        !summary.hasStockCategory) {
      return _banner(
        icon: Icons.warning_amber_rounded,
        color: Colors.orange.shade800,
        title: 'Belanja bahan belum tercatat',
        message:
            'Belanja bahan Rp 0, padahal modal bahan yang terjual '
            '${_rp(summary.totalHpp)}. Kemungkinan bahan dibeli lewat kategori '
            'pengeluaran biasa. Tandai kategori itu sebagai belanja bahan di '
            'Pengaturan kategori.',
      );
    }
    if (summary.totalExpenses * 3 > summary.totalSales) {
      return _banner(
        icon: Icons.info_outline,
        color: Colors.orange.shade800,
        title: 'Pengeluaran lain tinggi',
        message:
            'Pengeluaran lain ${_rp(summary.totalExpenses)} lebih dari sepertiga '
            'pemasukan ${_rp(summary.totalSales)}.${_topExpenseText()} '
            'Cek lagi apakah belanja ini perlu.',
      );
    }
    return null;
  }

  Widget _banner({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
