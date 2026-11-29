part of '../reports_screen.dart';

class _ReportsFixedCost extends StatelessWidget {
  final ReportSummary summary;
  final ReportSummary? monthToDate;

  const _ReportsFixedCost({required this.summary, this.monthToDate});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: FixedCostSettings.instance.monthly,
      builder: (context, monthly, _) => _buildCard(context, monthly),
    );
  }

  Widget _buildCard(BuildContext context, int monthly) {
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
              'Target biaya tetap belum bisa dihitung',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Isi biaya tetap bulanan (sewa, listrik, gaji) di Pengaturan '
              'supaya aplikasi bisa menghitung titik impas dan target bulan ini.',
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
    final subtitle = reached
        ? 'Biaya tetap tertutup untuk periode ini'
        : '$percent% tertutup · kurang ${_rp(gap)}';

    return Container(
      decoration: decoration,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: const Text(
            'Target biaya tetap',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: reached ? Colors.green.shade700 : AppTheme.dangerColor,
            ),
          ),
          iconColor: AppTheme.primaryColor,
          collapsedIconColor: AppTheme.textLightColor,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Biaya tetap untuk $days hari: ${_rp(fixedCost)}. '
              'Angka ini dari biaya bulanan yang diisi di Pengaturan.',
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
            _row(
              reached ? 'Status' : 'Kekurangan untung untuk menutup biaya tetap',
              reached ? 'Biaya tetap tertutup' : _rp(gap),
              danger: !reached,
            ),
            if (!reached && revenueNeed != null) ...[
              _row(
                'Perkiraan (estimasi) pemasukan yang masih perlu ditambah',
                _rp(revenueNeed),
              ),
              const SizedBox(height: 4),
              Text(
                'Ini estimasi, bukan target pasti. Dihitung dengan persentase '
                'untung kotor ${grossMargin.toStringAsFixed(0)}% dari pemasukan.',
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
        _row(
          'Untung sebelum biaya tetap (sampai hari ini)',
          _rp(mtdProfit),
          danger: mtdProfit < 0,
        ),
        if (mtdGap > 0) ...[
          _row('Kekurangan untung untuk menutup biaya tetap', _rp(mtdGap),
              danger: true),
          if (revenueNeed != null) ...[
            _row('Perkiraan (estimasi) pemasukan per hari yang diperlukan',
                _rp(perDay)),
            _row('Rata-rata pemasukan per hari', _rp(avgDaily)),
            const SizedBox(height: 8),
            Text(
              avgDaily >= perDay
                  ? 'Aman: rata-rata pemasukan Anda sudah di atas perkiraan '
                      'kebutuhan untuk menutup biaya tetap bulan ini.'
                  : 'Masih kurang: perkiraan kebutuhan ${_rp(perDay)} per hari, '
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
              'Ini estimasi, bukan target pasti. Perkiraan per hari adalah '
              'pemasukan, bukan untung.',
              style: TextStyle(
                fontSize: 12,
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
