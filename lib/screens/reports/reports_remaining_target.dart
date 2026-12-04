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
            return _buildBody(monthly, mtd);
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

  Widget _buildBody(int monthly, ReportSummary mtd) {
    final fmt = NumberFormat.decimalPattern('id');
    final daysInMonth =
        DateUtils.getDaysInMonth(summary.to.year, summary.to.month);
    final remainingDays = daysInMonth - summary.to.day;
    final mtdContribution = mtd.grossProfit - mtd.totalExpenses;
    final gap = monthly - mtdContribution;
    final marginAfter =
        mtd.totalSales > 0 ? mtdContribution / mtd.totalSales : 0.0;
    final neededOmzet = gap > 0 && marginAfter > 0 ? gap / marginAfter : 0.0;
    final perDayNeeded = remainingDays > 0 ? neededOmzet / remainingDays : 0.0;
    final avgDaily = mtd.totalSales / summary.to.day;
    final covered = gap <= 0;
    final paceOk = avgDaily >= perDayNeeded;
    final paceGap = perDayNeeded - avgDaily;
    final statusText = covered
        ? 'Sudah tertutup. Biaya tetap bulan ini sudah terpenuhi dari uang masuk sejauh ini.'
        : paceOk
            ? 'Belum tertutup. Laju uang masuk per hari sudah cukup, tetapi sisa biaya tetap belum terpenuhi.'
            : 'Belum tertutup. Uang masuk per hari masih kurang Rp ${fmt.format(paceGap.round())} dari target.';

    if (remainingDays <= 0) {
      return _note('Tidak ada sisa hari di bulan ini.');
    }
    if (gap > 0 && marginAfter <= 0) {
      return _note(
        mtd.totalSales <= 0
            ? 'Belum bisa dihitung: belum ada penjualan bulan ini'
            : 'Belum bisa dihitung: keuntungan setelah belanja bulan ini nol atau minus',
      );
    }
    if (summary.to.day < 7) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Belum cukup data untuk estimasi bulan ini. Estimasi ditampilkan setelah ada 7 hari data.',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.dangerColor,
            ),
          ),
          _note('Baru ${summary.to.day} hari data.'),
          if (covered) ...[
            const SizedBox(height: 8),
            _status(statusText, Colors.green),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _note('Berdasarkan ${summary.to.day} hari data.'),
        if (!covered) ...[
          const SizedBox(height: 8),
          _tgtRow('Sisa hari', '$remainingDays hari'),
          _tgtRow('Sisa biaya tetap yang belum tertutup', 'Rp ${fmt.format(gap)}'),
          _tgtRow('Uang Masuk per hari yang dibutuhkan',
              'Rp ${fmt.format(perDayNeeded.round())}'),
          _tgtRow('Rata-rata Uang Masuk per hari',
              'Rp ${fmt.format(avgDaily.round())}'),
          _tgtRow('Proyeksi Uang Masuk sebulan',
              'Rp ${fmt.format((avgDaily * daysInMonth).round())}'),
        ],
        const SizedBox(height: 8),
        _status(statusText, covered ? Colors.green : AppTheme.dangerColor),
        if (!covered) ...[
          const SizedBox(height: 8),
          _note(
            'Perkiraan: uang masuk yang dibutuhkan dihitung dengan anggapan belanja naik sebanding dengan uang masuk.',
          ),
        ],
      ],
    );
  }

  Widget _note(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        color: AppTheme.textLightColor,
      ),
    );
  }

  Widget _status(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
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
