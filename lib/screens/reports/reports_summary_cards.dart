part of '../reports_screen.dart';

class _ReportsSummaryCards extends StatelessWidget {
  final ReportSummary summary;
  const _ReportsSummaryCards({required this.summary});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern('id');
    final totalOut = summary.totalExpenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                subtitle: 'Setelah bahan & belanja, sebelum gaji & sewa',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<int>(
          valueListenable: FixedCostSettings.instance.monthly,
          builder: (context, monthly, _) => _periodResultCard(fmt, monthly),
        ),
      ],
    );
  }

  Widget _periodResultCard(NumberFormat fmt, int monthly) {
    if (monthly <= 0) {
      return _summaryCard(
        'Untung/rugi periode ini',
        '-',
        Icons.flag_outlined,
        subtitle: 'Biaya tetap bulanan belum diisi. Isi di Pengaturan.',
      );
    }
    final view = BreakEvenMath.periodView(monthly: monthly, summary: summary);
    final days = view['hari_periode'] as int;
    final target = view['target_periode'] as int;
    final result = summary.netProfit - target;
    final isLoss = result < 0;
    final status = isLoss
        ? 'Kurang Rp ${fmt.format(-result)} dari target biaya tetap $days hari'
        : 'Lebih Rp ${fmt.format(result)} dari target biaya tetap $days hari';
    final warning =
        days < 7 ? '\nData baru $days hari, belum mewakili satu bulan.' : '';
    return _summaryCard(
      'Untung/rugi periode ini',
      '${isLoss ? '- ' : ''}Rp ${fmt.format(result.abs())}',
      isLoss ? Icons.trending_down : Icons.trending_up,
      danger: isLoss,
      positive: !isLoss,
      subtitle: '$status$warning',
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
}
