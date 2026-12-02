part of '../reports_screen.dart';

class _ReportsSummaryCards extends StatelessWidget {
  final ReportSummary summary;
  final bool wholeMonth;
  const _ReportsSummaryCards({required this.summary, this.wholeMonth = false});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern('id');
    final totalOut = summary.totalExpenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSmartInsight(context),
        const SizedBox(height: 12),
        _summaryCard(
          'Uang Masuk',
          'Rp ${fmt.format(summary.totalSales)}',
          Icons.account_balance_wallet_outlined,
          subtitle: '${summary.totalTransactions} transaksi',
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Uang Keluar',
                '- Rp ${fmt.format(totalOut)}',
                Icons.money_off,
                danger: totalOut > 0,
                subtitle: 'Belanja & biaya lain',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _summaryCard(
                'Sisa Uang (sebelum biaya tetap)',
                'Rp ${fmt.format(summary.netProfit)}',
                Icons.trending_up,
                danger: summary.netProfit < 0,
                positive: summary.netProfit >= 0,
                subtitle: 'Setelah bahan & belanja',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              title: const Text(
                'Lihat Rincian Uang',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              iconColor: AppTheme.primaryColor,
              collapsedIconColor: AppTheme.textLightColor,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _detailsCard(
                    context,
                    fmt,
                    summary.totalTransactions > 0
                        ? (summary.totalSales / summary.totalTransactions)
                            .round()
                        : 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSmartInsight(BuildContext context) {
    if (summary.totalTransactions == 0) return const SizedBox.shrink();

    final fmt = NumberFormat.decimalPattern('id');
    String topExpenseText = '';
    if (summary.expenses.isNotEmpty) {
      final sortedExp = List<Expense>.from(summary.expenses)
        ..sort((a, b) => b.amount.compareTo(a.amount));
      final top = sortedExp.first;
      topExpenseText =
          ' Pengeluaran terbesar Anda: ${top.itemName} (Rp ${fmt.format(top.amount)}).';
    }

    if (summary.netProfit < 0) {
      return _insightBanner(
        context,
        icon: Icons.warning_amber_rounded,
        color: AppTheme.dangerColor,
        title: 'Perhatian: Sisa Uang negatif',
        message:
            'Uang keluar lebih besar dari uang masuk.$topExpenseText Segera kurangi pengeluaran atau evaluasi harga jual.',
      );
    } else if (summary.totalExpenses > (summary.totalSales * 0.3)) {
      return _insightBanner(
        context,
        icon: Icons.info_outline,
        color: Colors.orange.shade800,
        title: 'Peringatan Pengeluaran',
        message:
            'Pengeluaran Anda mencapai lebih dari 30% dari uang masuk.$topExpenseText Cek kembali apakah belanja ini mendesak.',
      );
    } else {
      return _insightBanner(
        context,
        icon: Icons.info_outline,
        color: AppTheme.primaryColor,
        title: 'Kesimpulan',
        message: _conclusionText(),
      );
    }
  }

  String _conclusionText() {
    final monthly = FixedCostSettings.instance.monthly.value;
    if (monthly <= 0) {
      return 'Isi biaya tetap bulanan di Pengaturan untuk melihat seberapa jauh biaya tetap tertutup.';
    }
    final days = summary.to.difference(summary.from).inDays + 1;
    final daysInMonth =
        DateUtils.getDaysInMonth(summary.to.year, summary.to.month);
    final target =
        wholeMonth ? monthly.toDouble() : monthly * days / daysInMonth;
    final fmt = NumberFormat.decimalPattern('id');
    if (summary.netProfit >= target) {
      return wholeMonth
          ? 'Biaya tetap bulan ini sudah tertutup.'
          : 'Biaya tetap periode ini sudah tertutup.';
    }
    final percent = (summary.netProfit / target * 100).clamp(0, 100).round();
    final shortfall = fmt.format((target - summary.netProfit).round());
    return wholeMonth
        ? 'Bulan ini baru menutup $percent% biaya tetap. Kurang Rp $shortfall dari sisa uang bulan ini.'
        : 'Periode ini baru menutup $percent% biaya tetap. Kurang Rp $shortfall dari sisa uang periode ini.';
  }

  Widget _insightBanner(
    BuildContext context, {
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
                    fontSize: 11,
                    color: AppTheme.textColor,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon, {
    bool danger = false,
    bool positive = false,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: danger ? AppTheme.dangerColor : AppTheme.textLightColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        danger ? AppTheme.dangerColor : AppTheme.textLightColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: danger
                  ? AppTheme.dangerColor
                  : (positive ? Colors.green.shade700 : AppTheme.textColor),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style:
                  const TextStyle(fontSize: 10, color: AppTheme.textLightColor),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailsCard(BuildContext context, NumberFormat fmt, int avgTx) {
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
          Row(
            children: [
              const Text(
                'ALUR UANG',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppTheme.textLightColor,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => _showDetailInfo(context),
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(2.0),
                  child: Icon(
                    Icons.help_outline,
                    size: 16,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _row('Uang Masuk', 'Rp ${fmt.format(summary.totalSales)}',
              bold: true),
          const SizedBox(height: 6),
          if (summary.totalSales > 0) ...[
            _buildProgressBar(),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Text(
                      '(-) Modal bahan',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.dangerColor),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => _showSpecificInfo(
                        context,
                        'Modal bahan',
                        'Modal bahan baku dari menu yang terjual hari ini. Contoh: harga daging, beras, dan sayur di piring pelanggan.',
                      ),
                      child: const Icon(Icons.info_outline,
                          size: 14, color: AppTheme.textLightColor),
                    ),
                  ],
                ),
              ),
              Text(
                'Rp ${fmt.format(summary.totalHpp)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.dangerColor,
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: Color(0xFFE2E8F0)),
          _row('Sisa setelah bahan', 'Rp ${fmt.format(summary.grossProfit)}',
              bold: true),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Text(
                      '(-) Belanja & biaya lain',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.dangerColor),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => _showSpecificInfo(
                        context,
                        'Belanja & biaya lain',
                        'Biaya di luar menu yang dikeluarkan hari ini, seperti beli stok bulanan (beras/gas), gaji karyawan, listrik, atau peralatan.',
                      ),
                      child: const Icon(Icons.info_outline,
                          size: 14, color: AppTheme.textLightColor),
                    ),
                  ],
                ),
              ),
              Text(
                'Rp ${fmt.format(summary.totalExpenses)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.dangerColor,
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: Color(0xFFE2E8F0)),
          _row(
            'Sisa Uang (sebelum biaya tetap)',
            'Rp ${fmt.format(summary.netProfit)}',
            bold: true,
            danger: summary.netProfit < 0,
            positive: summary.netProfit >= 0,
          ),
          const SizedBox(height: 16),
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          _row('Total Item Terjual', '${summary.totalItems} item'),
          const SizedBox(height: 6),
          _row('Rata-rata per transaksi', 'Rp ${fmt.format(avgTx)}'),
          const SizedBox(height: 6),
          if (summary.voidTransactionCount > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Transaksi Dibatalkan',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.dangerColor)),
                    Text('(Tidak dihitung)',
                        style: TextStyle(
                            fontSize: 10, color: AppTheme.textLightColor)),
                  ],
                ),
                Text(
                  '${summary.voidTransactionCount} • Rp ${fmt.format(summary.totalVoidAmount)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.dangerColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          if (summary.voidOpenOrderCount > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pesanan Dibatalkan',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.dangerColor)),
                    Text('(Tidak dihitung)',
                        style: TextStyle(
                            fontSize: 10, color: AppTheme.textLightColor)),
                  ],
                ),
                Text(
                  '${summary.voidOpenOrderCount} • Rp ${fmt.format(summary.totalVoidOpenOrderAmount)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.dangerColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          if (summary.voidTransactionCount == 0 &&
              summary.voidOpenOrderCount == 0) ...[
            _row('Pembatalan', 'Tidak ada', danger: false),
            const SizedBox(height: 6),
          ],
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          _row(
            'Uang tunai seharusnya di laci',
            'Rp ${fmt.format(summary.cashExpected)}',
            bold: true,
          ),
          const SizedBox(height: 6),
          _row(
            'Pembayaran digital (QRIS)',
            'Rp ${fmt.format(summary.qrisTotal)}',
            bold: false,
          ),
          if (summary.unknownPaymentTotal > 0) ...[
            const SizedBox(height: 6),
            _row(
              'Tidak diketahui',
              'Rp ${fmt.format(summary.unknownPaymentTotal)}',
              bold: false,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final hpp = summary.totalHpp.clamp(0, summary.totalSales);
    final exp = summary.totalExpenses.clamp(0, summary.totalSales - hpp);
    final profit = summary.netProfit > 0
        ? summary.netProfit.clamp(0, summary.totalSales - hpp - exp)
        : 0;

    return Container(
      height: 10,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        color: const Color(0xFFE2E8F0),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Row(
          children: [
            if (hpp > 0)
              Expanded(
                  flex: hpp, child: Container(color: AppTheme.dangerColor)),
            if (exp > 0)
              Expanded(
                  flex: exp, child: Container(color: Colors.orange.shade800)),
            if (profit > 0)
              Expanded(
                  flex: profit, child: Container(color: Colors.green.shade700)),
          ],
        ),
      ),
    );
  }

  void _showSpecificInfo(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Text(title),
        content: Text(message,
            style: const TextStyle(fontSize: 13, color: AppTheme.textColor)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI'),
          ),
        ],
      ),
    );
  }

  void _showDetailInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Arti Angka-Angka'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sisa setelah bahan',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
              'Uang masuk dikurangi modal bahan dari menu yang terjual. Ini belum dikurangi belanja dan biaya lain.',
              style: TextStyle(fontSize: 12, color: AppTheme.textLightColor),
            ),
            SizedBox(height: 12),
            Text('Sisa Uang (sebelum biaya tetap)',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
              'Sisa setelah bahan dikurangi belanja dan biaya lain. Angka inilah yang dibandingkan dengan target biaya tetap.',
              style: TextStyle(fontSize: 12, color: AppTheme.textLightColor),
            ),
            SizedBox(height: 12),
            Text('Uang tunai seharusnya di laci',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
              'Uang fisik (tunai) yang seharusnya ada di laci kasir dari penjualan. Belum dikurangi belanja yang diambil dari laci.',
              style: TextStyle(fontSize: 12, color: AppTheme.textLightColor),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI'),
          ),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool danger = false,
    bool bold = false,
    bool positive = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
              color: danger ? AppTheme.dangerColor : AppTheme.textLightColor,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: danger
                ? AppTheme.dangerColor
                : (positive ? Colors.green.shade700 : AppTheme.textColor),
          ),
        ),
      ],
    );
  }
}
