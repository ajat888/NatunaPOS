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
        if (summary.transactions.isNotEmpty) _transactionsCard(context),
        if (summary.transactions.isNotEmpty && summary.expenses.isNotEmpty)
          const SizedBox(height: 12),
        if (summary.expenses.isNotEmpty) _expensesCard(context),
      ],
    );
  }

  Widget _transactionsCard(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final items = summary.transactions.take(100).toList();
    final trimmed = items.length < summary.totalTransactions;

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
            'Transaksi (${summary.totalTransactions})',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          subtitle: trimmed
              ? Text(
                  'Menampilkan ${items.length} transaksi terbaru',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLightColor,
                  ),
                )
              : null,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: [
            for (final tx in items) _transactionTile(context, tx, dateFmt),
          ],
        ),
      ),
    );
  }

  Widget _transactionTile(
    BuildContext context,
    Transaction tx,
    DateFormat dateFmt,
  ) {
    var itemSummary =
        tx.items.take(2).map((i) => '${i.qty}x ${i.productName}').join(', ');
    if (tx.items.length > 2) itemSummary += ', ...';

    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        splashColor: Colors.transparent,
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      _rp(tx.total),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: tx.isVoided
                            ? AppTheme.textLightColor
                            : AppTheme.textColor,
                        decoration: tx.isVoided
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  if (tx.isVoided) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'DIBATALKAN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                itemSummary,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${tx.itemCount} item · ${dateFmt.format(tx.createdAt)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textLightColor,
                ),
              ),
            ],
          ),
        ),
        children: [
          ...tx.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.productName}  ×${item.qty}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    _rp(item.subtotal),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textLightColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 16, color: Color(0xFFE2E8F0)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Subtotal',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textLightColor),
              ),
              Text(
                _rp(tx.subtotal),
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textColor),
              ),
            ],
          ),
          if (tx.billDiscount > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Diskon',
                  style:
                      TextStyle(fontSize: 12, color: AppTheme.dangerColor),
                ),
                Text(
                  '- ${_rp(tx.billDiscount)}',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.dangerColor),
                ),
              ],
            ),
          ],
          if (tx.taxAmount > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PPN ${tx.taxRate}%',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textLightColor),
                ),
                Text(
                  _rp(tx.taxAmount),
                  style:
                      const TextStyle(fontSize: 12, color: AppTheme.textColor),
                ),
              ],
            ),
          ],
          if (tx.billDiscount > 0 || tx.taxAmount > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
                Text(
                  _rp(tx.total),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ],
          if (tx.cashReceived > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tunai / Kembali',
                  style: TextStyle(
                      fontSize: 11, color: AppTheme.textLightColor),
                ),
                Text(
                  '${_rp(tx.cashReceived)} / ${_rp(tx.changeAmount)}',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textLightColor),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _expensesCard(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final sorted = List<Expense>.from(summary.expenses)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final items = sorted.take(100).toList();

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
            'Catatan pengeluaran (${summary.expenses.length})',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          subtitle: Text(
            summary.expenses.length >= 200
                ? 'Termasuk belanja bahan. Maksimal 200 catatan terbaru.'
                : 'Termasuk belanja bahan. Untung hanya dipotong pengeluaran '
                    'selain bahan.',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textLightColor,
            ),
          ),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: [
            for (final expense in items)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            expense.itemName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${expense.categoryName} · '
                            '${dateFmt.format(expense.createdAt)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textLightColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '- ${_rp(expense.amount)}',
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