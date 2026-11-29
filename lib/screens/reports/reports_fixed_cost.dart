part of '../reports_screen.dart';

class _ReportsFixedCost extends StatelessWidget {
  final ReportSummary summary;
  final ReportSummary? monthToDate;

  const _ReportsFixedCost({required this.summary, this.monthToDate});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: FixedCostSettings.instance.monthly,
      builder: (context, monthly, _) => _buildCard(monthly),
    );
  }

  Widget _buildCard(int monthly) {
    final decoration = BoxDecoration(
      color: AppTheme.surfaceColor,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    );

    if (monthly <= 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: decoration,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Biaya Tetap (sewa, listrik, gaji)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Isi biaya tetap bulanan di Pengaturan supaya aplikasi bisa '
              'menghitung titik impas dan sisa target bulan ini.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textLightColor,
                height: 1.35,
              ),
            ),
          ],
        ),
      );
    }

    final fixedCost = FixedCostMath.share(
      monthly: monthly,
      from: summary.from,
      to: summary.to,
    );
    final profit = summary.netProfit;
    final gap = fixedCost - profit;
    final reached = gap <= 0;
    final ratio = FixedCostMath.coverageRatio(
      fixedCost: fixedCost,
      profit: profit,
    );
    final percent = FixedCostMath.coveragePercent(
      fixedCost: fixedCost,
      profit: profit,
    );
    final covered =
        profit > 0 ? (profit < fixedCost ? profit : fixedCost) : 0;
    final revenueNeed = reached
        ? 0
        : FixedCostMath.revenueToCloseGap(
            gap: gap,
            grossProfit: summary.grossProfit,
            sales: summary.totalSales,
          );
    final days = summary.to.difference(summary.from).inDays + 1;
    final grossMargin = summary.totalSales > 0
        ? summary.grossProfit * 100 / summary.totalSales
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_outlined,
                  size: 18, color: AppTheme.primaryColor),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Biaya Tetap (sewa, listrik, gaji)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Bagian biaya tetap untuk $days hari yang dipilih: ${_rp(fixedCost)}. '
            'Angka di kartu ini memakai untung bersih, bukan pemasukan.',
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textLightColor,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
  Widget _buildCard(int monthly) {
    final decoration = BoxDecoration(
      color: AppTheme.surfaceColor,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    );

    if (monthly <= 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: decoration,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Biaya Tetap (sewa, listrik, gaji)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Isi biaya tetap bulanan di Pengaturan supaya aplikasi bisa '
              'menghitung titik impas dan sisa target bulan ini.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textLightColor,
                height: 1.35,
              ),
            ),
          ],
        ),
      );
    }

    final fixedCost = FixedCostMath.share(
      monthly: monthly,
      from: summary.from,
      to: summary.to,
    );
    final profit = summary.netProfit;
    final afterFixed = profit - fixedCost;
    final gap = fixedCost - profit;
    final reached = gap <= 0;
    final ratio = FixedCostMath.coverageRatio(
      fixedCost: fixedCost,
      profit: profit,
    );
    final percent = FixedCostMath.coveragePercent(
      fixedCost: fixedCost,
      profit: profit,
    );
    final covered =
        profit > 0 ? (profit < fixedCost ? profit : fixedCost) : 0;
    final revenueNeed = reached
        ? 0
        : FixedCostMath.revenueToCloseGap(
            gap: gap,
            grossProfit: summary.grossProfit,
            sales: summary.totalSales,
          );
    final days = summary.to.difference(summary.from).inDays + 1;
    final grossMargin = summary.totalSales > 0
        ? summary.grossProfit * 100 / summary.totalSales
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_outlined,
                  size: 18, color: AppTheme.primaryColor),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Biaya Tetap (sewa, listrik, gaji)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Biaya tetap untuk $days hari: ${_rp(fixedCost)}. '
            'Biaya ini dipotong dari untung sebelum biaya tetap.',
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textLightColor,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: const Color(0xFFE2E8F0),
              color: reached ? Colors.green : AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_rp(covered)} dari ${_rp(fixedCost)} tertutup ($percent%)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 10),
          _row('Untung sebelum biaya tetap', _rp(profit), danger: profit < 0),
          _row('(-) Biaya tetap', _rp(fixedCost)),
          _row(
            '= Untung setelah biaya tetap',
            _rp(afterFixed),
            bold: true,
            danger: afterFixed < 0,
          ),
          const SizedBox(height: 6),
          _row(
            reached ? 'Status' : 'Kekurangan setelah biaya tetap',
            reached ? 'Biaya tetap tertutup' : _rp(gap),
            danger: !reached,
          ),
          if (!reached && revenueNeed != null) ...[
            _row('Perkiraan pemasukan tambahan', _rp(revenueNeed)),
            const SizedBox(height: 4),
            Text(
              'Perkiraan ini memakai untung kotor ${_rp(summary.grossProfit)} '
              'dari pemasukan ${_rp(summary.totalSales)} '
              '(${grossMargin.toStringAsFixed(0)}% dari penjualan).',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textLightColor,
                height: 1.35,
              ),
            ),
          ],
          if (!reached && revenueNeed == null) ...[
            const SizedBox(height: 4),
            const Text(
              'Belum bisa dihitung: untung kotor periode ini masih nol atau minus.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textLightColor,
                height: 1.35,
              ),
            ),
          ],
          if (monthToDate != null) ...[
            const Divider(height: 24, color: Color(0xFFE2E8F0)),
            _monthToDateSection(monthly),
          ],
          const SizedBox(height: 12),
          const Text(
            'Sewa, listrik, dan gaji hanya dicatat di Pengaturan biaya tetap, '
            'jangan juga di Pengeluaran. Kalau dicatat di dua tempat, angkanya '
            'terhitung dua kali.',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textLightColor,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _monthToDateSection(int monthly) {
    final mtd = monthToDate;
    if (mtd == null) return const SizedBox.shrink();
    final daysInMonth = FixedCostMath.daysInMonth(mtd.to.year, mtd.to.month);
    final remainingDays = daysInMonth - mtd.to.day + 1;
    final elapsedDays = mtd.to.day < 1 ? 1 : mtd.to.day;
    final mtdProfit = mtd.netProfit;
    final mtdGap = monthly - mtdProfit;
    final revenueNeed = mtdGap <= 0
        ? 0
        : FixedCostMath.revenueToCloseGap(
            gap: mtdGap,
            grossProfit: mtd.grossProfit,
            sales: mtd.totalSales,
          );
    final perDay = revenueNeed == null
        ? 0
        : FixedCostMath.perDay(revenueNeed, remainingDays);
    final avgDaily = mtd.totalSales ~/ elapsedDays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Sisa bulan ini (termasuk hari ini)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 8),
        _row('Sisa hari', '$remainingDays hari'),
        _row('Biaya tetap bulan ini', _rp(monthly)),
        _row('Untung sebelum biaya tetap (sampai hari ini)', _rp(mtdProfit),
             danger: mtdProfit < 0),
        if (mtdGap > 0) ...[
          _row('Kekurangan setelah biaya tetap', _rp(mtdGap), danger: true),
          if (revenueNeed != null) ...[
            _row('Pemasukan yang perlu masuk per hari', _rp(perDay)),
            _row('Rata-rata pemasukan per hari', _rp(avgDaily)),
            const SizedBox(height: 8),
            Text(
              avgDaily >= perDay
                  ? 'Aman: rata-rata pemasukan Anda sudah di atas kebutuhan '
                      'untuk menutup biaya tetap bulan ini.'
                  : 'Masih kurang: perlu pemasukan ${_rp(perDay)} per hari, '
                      'sedangkan rata-rata sekarang ${_rp(avgDaily)} per hari.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: avgDaily >= perDay
                    ? Colors.green.shade700
                    : AppTheme.dangerColor,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Angka "perlu masuk per hari" adalah pemasukan per hari, bukan '
              'untung. Perkiraan memakai persentase untung kotor bulan ini.',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textLightColor,
                height: 1.35,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            const Text(
              'Belum bisa dihitung: untung kotor bulan ini masih nol atau minus.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textLightColor,
              ),
            ),
          ],
        ] else ...[
          const SizedBox(height: 8),
          Text(
            'Biaya tetap bulan ini sudah tertutup. Sisa kelebihan '
            '${_rp(-mtdGap)}.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.green.shade700,
            ),
          ),
        ],
      ],
    );
  }
}