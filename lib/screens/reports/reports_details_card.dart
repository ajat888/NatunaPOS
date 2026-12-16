part of '../reports_screen.dart';

class _ReportsDetailsCard extends StatelessWidget {
  final ReportSummary summary;
  final bool isMonthlyPeriod;
  const _ReportsDetailsCard({
    required this.summary,
    this.isMonthlyPeriod = false,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern('id');
    final avgTx = summary.totalTransactions > 0
        ? (summary.totalSales / summary.totalTransactions).round()
        : 0;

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
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          title: const Text(
            'Lihat Rincian Uang',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          children: [_detailsCard(context, fmt, avgTx)],
        ),
      ),
    );
  }

  Widget _detailsCard(BuildContext context, NumberFormat fmt, int avgTx) {
    return Padding(
      padding: EdgeInsets.zero,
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
          ValueListenableBuilder<int>(
            valueListenable: FixedCostSettings.instance.monthly,
            builder: (context, monthly, _) {
              final target = monthly > 0
                  ? BreakEvenMath.periodView(
                      monthly: monthly, summary: summary)['target_periode'] as int
                  : 0;
              final sisaColor = summary.netProfit < 0
                  ? AppTheme.dangerColor
                  : (target > 0 && summary.netProfit < target
                      ? Colors.orange.shade800
                      : (target > 0
                          ? Colors.green.shade700
                          : AppTheme.textColor));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _row(
                    'Sisa Uang (sebelum biaya tetap)',
                    'Rp ${fmt.format(summary.netProfit)}',
                    bold: true,
                    color: sisaColor,
                  ),
                  const SizedBox(height: 6),
                  _targetRows(fmt, monthly),
                ],
              );
            },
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
            'Pembayaran Tunai',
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
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          _row(
            'Total Pembayaran',
            'Rp ${fmt.format(summary.cashExpected + summary.qrisTotal + summary.unknownPaymentTotal)}',
            bold: true,
          ),
        ],
      ),
    );
  }

  Widget _targetRows(NumberFormat fmt, int monthly) {
    if (monthly <= 0) {
      return const Text(
        'Target biaya tetap belum diisi. Isi di Pengaturan.',
        style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
      );
    }
    final view = BreakEvenMath.periodView(monthly: monthly, summary: summary);
    final days = view['hari_periode'] as int;
    final daysInMonth = view['hari_dalam_bulan'] as int;
    final target = view['target_periode'] as int;
    final result = summary.netProfit - target;
    final isLoss = result < 0;
    final isThin = !isLoss && result < target * 0.2;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final isToday = summary.from == today && summary.to == today;
    final isYesterday = summary.from == yesterday && summary.to == yesterday;
    final periodLabel = isMonthlyPeriod
        ? 'Bulan ini'
        : (isToday ? 'Hari ini' : (isYesterday ? 'Kemarin' : 'Periode ini'));
    final periodSuffix = isMonthlyPeriod
        ? 'per bulan'
        : (days == 1 ? 'per hari' : 'untuk $days hari');
    final impasTarget = isMonthlyPeriod ? monthly : target;
    final impasSales = FixedCostMath.revenueToCloseGap(
      gap: summary.totalExpenses + impasTarget,
      grossProfit: summary.grossProfit,
      sales: summary.totalSales,
    );
    final String conclusion;
    if (impasSales == null) {
      conclusion = summary.totalSales <= 0
          ? '$periodLabel belum ada penjualan. Penjualan impas belum bisa dihitung.'
          : '$periodLabel penjualan Rp ${fmt.format(summary.totalSales)}. Penjualan impas belum bisa dihitung karena sisa setelah bahan belum positif.';
    } else if (summary.totalSales < impasSales) {
      conclusion =
          '$periodLabel penjualan Rp ${fmt.format(summary.totalSales)}. Agar impas, perlu sekitar ${_formatJuta(fmt, impasSales)} $periodSuffix.';
    } else if (isToday) {
      conclusion =
          'Hari ini penjualan Rp ${fmt.format(summary.totalSales)}. Biaya tetap hari ini sudah tertutup; penjualan impas sekitar ${_formatJuta(fmt, impasSales)} per hari sudah tercapai.';
    } else {
      conclusion =
          '$periodLabel penjualan Rp ${fmt.format(summary.totalSales)}. Penjualan impas sekitar ${_formatJuta(fmt, impasSales)} $periodSuffix sudah tercapai.';
    }
    final conclusionColor = isLoss
        ? AppTheme.dangerColor
        : isThin
            ? Colors.orange.shade800
            : Colors.green.shade700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row('(-) Target biaya tetap', 'Rp ${fmt.format(target)}', danger: true),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            'Rp ${fmt.format(monthly)} ÷ $daysInMonth hari × $days hari',
            style: const TextStyle(fontSize: 10, color: AppTheme.textLightColor),
          ),
        ),
        const Divider(height: 16, color: Color(0xFFE2E8F0)),
        _row(
          'Selisih setelah biaya tetap',
          '${isLoss ? '- ' : ''}Rp ${fmt.format(result.abs())}',
          bold: true,
          color: conclusionColor,
        ),
        const SizedBox(height: 8),
        Text(
          conclusion,
          style: TextStyle(fontSize: 12, color: conclusionColor),
        ),
        const SizedBox(height: 8),
        if (impasSales == null)
          _row(
            'Penjualan impas',
            'Belum bisa dihitung',
            color: Colors.orange.shade800,
          )
        else ...[
          _row(
            'Penjualan impas',
            'Sekitar ${_formatJuta(fmt, impasSales)}',
            bold: true,
          ),
          const SizedBox(height: 2),
          if (summary.totalSales < impasSales)
            Text(
              'Perkiraan uang masuk tambahan yang dibutuhkan: Rp ${fmt.format(impasSales - summary.totalSales)}.',
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textLightColor),
            )
          else
            Text(
              'Penjualan sudah Rp ${fmt.format(summary.totalSales - impasSales)} di atas penjualan impas.',
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textLightColor),
            ),
        ],
        if (!isLoss) ...[
          const SizedBox(height: 4),
          const Text(
            'Dianggap tipis jika sisa kurang dari 20% target biaya tetap.',
            style: TextStyle(fontSize: 10, color: AppTheme.textLightColor),
          ),
        ],
      ],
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
            Text('Penjualan tunai',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
              'Uang tunai dari penjualan (tunai diterima dikurangi kembalian). Belum dikurangi belanja yang diambil dari laci.',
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

}
