part of '../reports_screen.dart';

class _ReportsBreakEvenCard extends StatelessWidget {
  final ReportSummary summary;
  const _ReportsBreakEvenCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: FixedCostSettings.instance.monthly,
      builder: (context, monthly, _) => _buildCard(context, monthly),
    );
  }

  Widget _buildCard(BuildContext context, int monthly) {
    final fmt = NumberFormat.decimalPattern('id');
    final isToday = DateUtils.isSameDay(summary.from, summary.to) &&
        DateUtils.isSameDay(summary.to, DateTime.now());
    final periodTitle = isToday ? 'Hari Ini' : 'Periode Ini';
    final periodLabel = isToday ? 'hari ini' : 'periode ini';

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
            'Target Biaya Tetap',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 12),
          _sectionTitle('Hasil Periode Ini'),
          const SizedBox(height: 8),
          ..._warningLines(fmt),
          _ReportsDetailsCard(summary: summary),
          const Divider(height: 24, color: Color(0xFFE2E8F0)),
          _sectionTitle('Biaya Tetap $periodTitle'),
          const SizedBox(height: 8),
          ..._fixedCostLines(fmt, monthly, periodLabel),
          const Divider(height: 24, color: Color(0xFFE2E8F0)),
          _sectionTitle('Estimasi Bulan Ini'),
          const SizedBox(height: 8),
          _ReportsRemainingTarget(summary: summary),
        ],
      ),
    );
  }

  List<Widget> _warningLines(NumberFormat fmt) {
    if (summary.totalTransactions == 0) return const <Widget>[];
    if (summary.netProfit < 0) {
      return [
        _warningText(
          AppTheme.dangerColor,
          'Perhatian: Sisa Uang negatif. Uang keluar lebih besar dari uang masuk.${_topExpenseText(fmt)} Segera kurangi pengeluaran atau evaluasi harga jual.',
        ),
      ];
    }
    if (summary.totalExpenses > (summary.totalSales * 0.3)) {
      return [
        _warningText(
          Colors.orange.shade800,
          'Peringatan Pengeluaran. Pengeluaran Anda mencapai lebih dari 30% dari uang masuk.${_topExpenseText(fmt)} Cek kembali apakah belanja ini mendesak.',
        ),
      ];
    }
    return const <Widget>[];
  }

  String _topExpenseText(NumberFormat fmt) {
    if (summary.expenses.isEmpty) return '';
    final sortedExp = List<Expense>.from(summary.expenses)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final top = sortedExp.first;
    return ' Pengeluaran terbesar Anda: ${top.itemName} (Rp ${fmt.format(top.amount)}).';
  }

  Widget _warningText(Color color, String message) {
    return Text(
      message,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }

  List<Widget> _fixedCostLines(
    NumberFormat fmt,
    int monthly,
    String periodLabel,
  ) {
    if (monthly <= 0) {
      return const <Widget>[
        Text(
          'Isi biaya tetap bulanan di Pengaturan untuk melihat seberapa jauh biaya tetap tertutup.',
          style: TextStyle(fontSize: 13, color: AppTheme.textLightColor),
        ),
      ];
    }

    final days = summary.to.difference(summary.from).inDays + 1;
    final daysInMonth =
        DateUtils.getDaysInMonth(summary.to.year, summary.to.month);
    final target = (monthly * days / daysInMonth).round();
    final contribution = summary.grossProfit - summary.totalExpenses;
    final covered = (contribution / target).clamp(0.0, 1.0).toDouble();
    final reached = contribution >= target;
    final laba = contribution - target;
    final statusText = reached
        ? 'Biaya tetap $periodLabel tertutup. Lebih Rp ${fmt.format(laba)}.'
        : 'Kurang Rp ${fmt.format(-laba)} dari sisa uang $periodLabel.';

    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: covered,
          minHeight: 10,
          backgroundColor: const Color(0xFFE2E8F0),
          color: reached ? Colors.green : AppTheme.primaryColor,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        '${(covered * 100).toStringAsFixed(0)}% tertutup',
        style: const TextStyle(
          fontSize: 12,
          color: AppTheme.textLightColor,
        ),
      ),
      const SizedBox(height: 12),
      _targetRow('Target periode', 'Rp ${fmt.format(target)}'),
      _targetRow(
        'Sisa Uang (sebelum biaya tetap)',
        'Rp ${fmt.format(contribution)}',
        danger: contribution < 0,
      ),
      _targetRow(
        reached
            ? 'Lebih dari target gaji karyawan & sewa'
            : 'Kurang (belum tertutup)',
        'Rp ${fmt.format(reached ? laba : -laba)}',
        danger: !reached,
      ),
      const SizedBox(height: 8),
      Text(
        statusText,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: reached ? Colors.green : AppTheme.dangerColor,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Biaya tetap ${fmt.format(monthly)} per bulan dibagi sesuai jumlah hari: $days dari $daysInMonth hari. Target ini belum termasuk gaji owner.',
        style: const TextStyle(
          fontSize: 11,
          color: AppTheme.textLightColor,
        ),
      ),
    ];
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: AppTheme.textLightColor,
      ),
    );
  }

  Widget _targetRow(String label, String value, {bool danger = false}) {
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
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: danger ? AppTheme.dangerColor : AppTheme.textColor,
            ),
          ),
        ],
      ),
    );
  }
}
