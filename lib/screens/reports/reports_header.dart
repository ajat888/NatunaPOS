part of '../reports_screen.dart';

class _ReportsHeader extends StatelessWidget {
  final ReportSummary summary;
  final ReportSummary? previous;

  const _ReportsHeader({required this.summary, required this.previous});

  @override
  Widget build(BuildContext context) {
    final profit = summary.netProfit;
    final isProfit = profit >= 0;
    final color = isProfit ? Colors.green.shade700 : AppTheme.dangerColor;
    final comparison = _comparisonText();
    final warning = _warningBanner();
    final running = _isSameDay(summary.to, DateTime.now());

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
                        fontSize: 9,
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
                        fontSize: 11,
                        color: AppTheme.textLightColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                isProfit ? 'Untung bersih' : 'Rugi bersih',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textLightColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _rp(profit.abs()),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              if (comparison != null) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isProfit ? Icons.trending_up : Icons.trending_down,
                      size: 13,
                      color: AppTheme.textLightColor,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        running ? '$comparison · periode masih berjalan' : comparison,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textLightColor,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
  @override
  Widget build(BuildContext context) {
    final profit = summary.netProfit;
    final isProfit = profit >= 0;
    final color = isProfit ? Colors.green.shade700 : AppTheme.dangerColor;
    final comparison = _comparisonText();
    final warning = _warningBanner();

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
                isProfit
                    ? 'Untung sebelum biaya tetap'
                    : 'Rugi sebelum biaya tetap',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textLightColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _rp(profit.abs()),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              if (comparison != null) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isProfit ? Icons.trending_up : Icons.trending_down,
                      size: 14,
                      color: AppTheme.textLightColor,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        comparison,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textLightColor,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _metric(
                    label: 'Pemasukan',
                    value: _rp(summary.totalSales),
                    note: summary.qrisTotal > 0
                        ? 'Termasuk QRIS ${_rp(summary.qrisTotal)}'
                        : 'Dari semua cara bayar',
                  ),
                  const SizedBox(width: 12),
                  _metric(
                    label: 'Uang tunai masuk',
                    value: _rp(summary.cashExpected),
                    note: 'Hanya tunai, belum dipotong belanja',
                  ),
                ],
              ),
              const SizedBox(height: 8),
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
                    'Apa bedanya untung, pemasukan, dan uang di laci?',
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

  Widget _metric({
    required String label,
    required String value,
    required String note,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppTheme.textLightColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            style: const TextStyle(
              fontSize: 10,
              color: AppTheme.textLightColor,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String? _comparisonText() {
    if (_isSameDay(summary.to, DateTime.now())) {
      return 'Perbandingan muncul setelah hari ini selesai';
    }
    final prev = previous;
    if (prev == null) return 'Belum ada data pembanding';
    if (prev.totalTransactions == 0 &&
        prev.totalSales == 0 &&
        prev.netProfit == 0) {
      return 'Belum ada data pembanding';
    }
    final days = summary.to.difference(summary.from).inDays + 1;
    final range = days == 1 ? 'hari sebelumnya' : '$days hari sebelumnya';
    final diff = summary.netProfit - prev.netProfit;
    if (diff == 0) return 'Untung sama dengan $range';
    final direction = diff > 0 ? 'lebih tinggi' : 'lebih rendah';
    return 'Untung ${_rp(diff.abs())} $direction dari $range';
  }

  String _topExpenseText() {
    if (summary.expenses.isEmpty) return '';
    final sorted = List<Expense>.from(summary.expenses)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final top = sorted.first;
    return ' Pengeluaran terbesar: ${top.itemName} (${_rp(top.amount)}).';
  }

  Widget? _warningBanner() {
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
    if (summary.netProfit < 0) {
      final biaya = summary.totalSales - summary.netProfit;
      return _banner(
        icon: Icons.warning_amber_rounded,
        color: AppTheme.dangerColor,
        title: 'Sebelum biaya tetap sudah rugi ${_rp(-summary.netProfit)}',
        message:
            'Biaya ${_rp(biaya)} lebih besar dari pemasukan ${_rp(summary.totalSales)}.'
            '${_topExpenseText()} Kurangi pengeluaran atau naikkan harga jual. '
            'Hasil setelah sewa, listrik, dan gaji ada di kartu Biaya Tetap.',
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