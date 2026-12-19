part of '../reports_screen.dart';

class _ReportsLists extends StatelessWidget {
  final ReportSummary summary;
  const _ReportsLists({required this.summary});

  @override
  Widget build(BuildContext context) {
    final hasAny =
        summary.transactions.isNotEmpty || summary.expenses.isNotEmpty;
    if (!hasAny) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Center(
          child: Text(
            'Tidak ada transaksi di rentang ini.',
            style: TextStyle(color: AppTheme.textLightColor),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.expenses.isNotEmpty) _expensesCard(context),
      ],
    );
  }

Widget _expensesCard(BuildContext context) {
  final fmt = NumberFormat.decimalPattern('id');
  final groups = <String, ({int total, int count})>{};
  for (final e in summary.expenses) {
    final g = groups[e.itemName];
    groups[e.itemName] = (
      total: (g?.total ?? 0) + e.amount,
      count: (g?.count ?? 0) + 1,
    );
  }
  final sortedGroups = groups.entries.toList()
    ..sort((a, b) => b.value.total.compareTo(a.value.total));
  final items = sortedGroups.take(100).toList();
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
        title: Text(
          'Pengeluaran (${summary.expenses.length})',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textColor,
          ),
        ),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          for (final g in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.key,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${g.value.count} transaksi',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textLightColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '- Rp ${fmt.format(g.value.total)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.dangerColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
}
