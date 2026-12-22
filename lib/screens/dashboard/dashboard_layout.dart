part of '../dashboard_screen.dart';

extension _DashboardLayout on DashboardScreenState {
  Widget _buildHeader(int kontribusi) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ringkasan Hari Ini',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _headline(kontribusi),
          style: const TextStyle(
            fontSize: 15,
            color: AppTheme.textLightColor,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSummaryGrid({
    required int kontribusi,
    required NumberFormat formatCurrency,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSummaryCard(
              title: 'Uang Masuk',
              value: _isLoading
                  ? '—'
                  : 'Rp ${formatCurrency.format(_totalSales)}',
              icon: Icons.account_balance_wallet_outlined,
              expanded: true,
            ),
            const SizedBox(width: 16),
            _buildSummaryCard(
              title: 'Jumlah Transaksi',
              value: _isLoading ? '—' : '$_transactionCount',
              icon: Icons.receipt_outlined,
              expanded: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildSummaryCard(
              title: 'Uang Keluar',
              value: _isLoading
                  ? '—'
                  : '- Rp ${formatCurrency.format(_totalExpenses)}',
              icon: Icons.money_off,
              isDanger: _totalExpenses > 0,
              expanded: true,
            ),
            const SizedBox(width: 16),
            _buildSummaryCard(
              title: 'Sisa Uang',
              value: _isLoading
                  ? '—'
                  : 'Rp ${formatCurrency.format(kontribusi)}',
              icon: Icons.trending_up,
              isDanger: kontribusi < 0,
              isPositive: kontribusi >= 0,
              expanded: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDenseSummaryRow({
    required int kontribusi,
    required NumberFormat formatCurrency,
  }) {
    return Row(
      children: [
        _buildSummaryCard(
          title: 'Uang Masuk',
          value: _isLoading
              ? '—'
              : 'Rp ${formatCurrency.format(_totalSales)}',
          icon: Icons.account_balance_wallet_outlined,
          expanded: true,
          dense: true,
        ),
        const SizedBox(width: 12),
        _buildSummaryCard(
          title: 'Jumlah Transaksi',
          value: _isLoading ? '—' : '$_transactionCount',
          icon: Icons.receipt_outlined,
          expanded: true,
          dense: true,
        ),
        const SizedBox(width: 12),
        _buildSummaryCard(
          title: 'Uang Keluar',
          value: _isLoading
              ? '—'
              : '- Rp ${formatCurrency.format(_totalExpenses)}',
          icon: Icons.money_off,
          isDanger: _totalExpenses > 0,
          expanded: true,
          dense: true,
        ),
        const SizedBox(width: 12),
        _buildSummaryCard(
          title: 'Sisa Uang',
          value: _isLoading
              ? '—'
              : 'Rp ${formatCurrency.format(kontribusi)}',
          icon: Icons.trending_up,
          isDanger: kontribusi < 0,
          isPositive: kontribusi >= 0,
          expanded: true,
          dense: true,
        ),
      ],
    );
  }

  Widget _buildWideBody({
    required int kontribusi,
    required NumberFormat formatCurrency,
    required double marginRatio,
  }) {
    final isShort = Breakpoints.isShortHeight(context);
    final targetCard = _DashboardTargetCard(
      isLoading: _isLoading,
      monthlyFixedCost: _monthlyFixedCost,
      contribution: kontribusi,
      marginRatio: marginRatio,
      dense: isShort,
    );
    final syncCard = _DashboardSyncCard(dense: isShort);
    final openOrdersCard = _openOrderCount > 0
        ? _DashboardOpenOrdersCard(
            count: _openOrderCount,
            value: _openOrderValue,
            oldestMinutes: _oldestOrderMinutes,
            onTap: widget.onStartTransaction,
            dense: isShort,
          )
        : null;
    final voidCard = _voidCount > 0
        ? _DashboardVoidCard(
            count: _voidCount,
            total: _voidTotal,
            dense: isShort,
          )
        : null;
    final alertsCard = _openOrderCount > 0 || _voidCount > 0
        ? _DashboardAlertsCard(
            openOrderCount: _openOrderCount,
            openOrderValue: _openOrderValue,
            oldestMinutes: _oldestOrderMinutes,
            voidCount: _voidCount,
            voidTotal: _voidTotal,
            onTap: widget.onStartTransaction,
          )
        : null;
    final productsCard = _topProducts.isNotEmpty
        ? _DashboardTopProductsCard(products: _topProducts, dense: isShort)
        : null;
    final ctaCard =
        _transactionCount == 0 ? _buildCallToAction(isCompact: true) : null;

    final columns = <List<Widget>>[
      if (isShort) ...[
        _stackCards([targetCard]),
        _stackCards([alertsCard, syncCard]),
        _stackCards([productsCard, ctaCard]),
      ] else ...[
        _stackCards([targetCard, syncCard]),
        _stackCards([openOrdersCard, voidCard, productsCard, ctaCard]),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isShort) _buildHeader(kontribusi),
        _buildDenseSummaryRow(
          kontribusi: kontribusi,
          formatCurrency: formatCurrency,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < columns.length; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: columns[i],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  List<Widget> _stackCards(List<Widget?> items) {
    final stacked = <Widget>[];
    for (final item in items.whereType<Widget>()) {
      if (stacked.isNotEmpty) stacked.add(const SizedBox(height: 16));
      stacked.add(item);
    }
    return stacked;
  }
}
