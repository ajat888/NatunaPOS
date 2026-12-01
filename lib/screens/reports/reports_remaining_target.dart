part of '../reports_screen.dart';

class _ReportsRemainingTarget extends StatelessWidget {
  final ReportSummary summary;
  const _ReportsRemainingTarget({required this.summary});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (summary.to.year != now.year || summary.to.month != now.month) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<int>(
      valueListenable: FixedCostSettings.instance.monthly,
      builder: (context, monthly, _) {
        if (monthly <= 0) return const SizedBox.shrink();
        return FutureBuilder<ReportSummary>(
          future: _loadMonthToDate(),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox.shrink();
            }
            final mtd = snap.data;
            if (snap.hasError || mtd == null) return const SizedBox.shrink();
            return _buildCard(context, monthly, mtd);
          },
        );
      },
    );
  }

  Future<ReportSummary> _loadMonthToDate() {
    final to = summary.to;
    final from = DateTime(to.year, to.month, 1);
    return ReportService.instance.buildReport(from: from, to: to);
  }

  Widget _buildCard(BuildContext context, int monthly, ReportSummary mtd) {
    final fmt = NumberFormat.decimalPattern('id');
    final daysInMonth =
        DateUtils.getDaysInMonth(summary.to.year, summary.to.month);
    final remainingDays = daysInMonth - summary.to.day;
    final mtdContribution = mtd.grossProfit - mtd.totalExpenses;
    final gap = monthly - mtdContribution;
    final marginRatio =
        mtd.totalSales > 0 ? mtd.grossProfit / mtd.totalSales : 0.0;
    final neededOmzet =
        gap > 0 && marginRatio > 0 ? gap / marginRatio : 0.0;
    final perDayNeeded = remainingDays > 0 ? neededOmzet / remainingDays : 0.0;
    final avgDaily = mtd.totalSales / summary.to.day;

    final decoration = BoxDecoration(
      color: AppTheme.surfaceColor,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    );

    if (remainingDays <= 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: decoration,
        child: const Text(
          'Tidak ada sisa hari di bulan ini.',
          style: TextStyle(fontSize: 13, color: AppTheme.textLightColor),
        ),
      );
    }

    if (gap > 0 && marginRatio <= 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: decoration,
        child: Text(
          mtd.totalSales <= 0
              ? 'Belum bisa dihitung: belum ada penjualan bulan ini'
              : 'Belum bisa dihitung: keuntungan kotor bulan ini nol atau minus',
          style: const TextStyle(fontSize: 13, color: AppTheme.textLightColor),
        ),
      );
    }

    final covered = gap <= 0;
    final paceOk = avgDaily >= perDayNeeded;
    final paceGap = perDayNeeded - avgDaily;
    final statusText = covered
        ? 'Sudah tertutup. Biaya tetap bulan ini sudah terpenuhi dari uang masuk sejauh ini.'
        : paceOk
            ? 'Belum tertutup. Laju uang masuk per hari sudah cukup, tetapi baru dihitung dari ${summary.to.day} hari data.'
            : 'Belum tertutup. Uang masuk per hari masih kurang Rp ${fmt.format(paceGap.round())} dari target.';
    final statusColor = covered ? Colors.green : AppTheme.dangerColor;

    return Container(
      decoration: decoration,
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: const Text(
            'Target Sisa Bulan Ini',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          subtitle: Text(
            'Berdasarkan ${summary.to.day} hari data',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textLightColor,
            ),
          ),
          children: [
            if (!covered) ...[
              _tgtRow('Sisa hari', '$remainingDays hari'),
              _tgtRow('Sisa biaya tetap yang belum tertutup',
                  'Rp ${fmt.format(gap)}'),
              _tgtRow('Uang Masuk per hari yang dibutuhkan',
                  'Rp ${fmt.format(perDayNeeded.round())}'),
              _tgtRow('Rata-rata Uang Masuk per hari',
                  'Rp ${fmt.format(avgDaily.round())}'),
              _tgtRow('Proyeksi Uang Masuk sebulan',
                  'Rp ${fmt.format((avgDaily * daysInMonth).round())}'),
              const SizedBox(height: 8),
            ],
            Text(
              statusText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
            if (summary.to.day < 7) ...[
              const SizedBox(height: 8),
              Text(
                'Data baru ${summary.to.day} hari. Proyeksi ini belum stabil.',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.dangerColor,
                ),
              ),
            ],
            if (!covered) ...[
              const SizedBox(height: 8),
              const Text(
                'Perkiraan: uang masuk yang dibutuhkan dihitung dari keuntungan kotor bulan ini, dengan belanja dianggap tertutup dari keuntungan itu.',
                style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _tgtRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textLightColor,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textColor,
          ),
        ),
      ],
    ),
  );
}
