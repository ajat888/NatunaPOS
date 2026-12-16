part of '../reports_screen.dart';

Widget _reportsTargetRows(
  NumberFormat fmt,
  ReportSummary summary,
  int monthly,
  bool isMonthlyPeriod,
) {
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
  final periodSuffix = days == daysInMonth
      ? 'per bulan'
      : (days == 1 ? 'per hari' : 'untuk $days hari');
  final impasSales = FixedCostMath.revenueToCloseGap(
    gap: summary.totalExpenses + target,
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
          'Prorata Rp ${fmt.format(monthly)} per bulan untuk $days hari',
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
