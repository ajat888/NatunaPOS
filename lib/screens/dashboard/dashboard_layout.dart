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
    final sideCards = <Widget>[
      if (_openOrderCount > 0) ...[
        _DashboardOpenOrdersCard(
          count: _openOrderCount,
          value: _openOrderValue,
          oldestMinutes: _oldestOrderMinutes,
          onTap: widget.onStartTransaction,
          dense: isShort,
        ),
        const SizedBox(height: 16),
      ],
      if (_voidCount > 0) ...[
        _DashboardVoidCard(count: _voidCount, total: _voidTotal, dense: isShort),
        const SizedBox(height: 16),
      ],
      if (_topProducts.isNotEmpty) ...[
        _DashboardTopProductsCard(products: _topProducts, dense: isShort),
        const SizedBox(height: 16),
      ],
      if (_transactionCount == 0)
        _buildCallToAction(isCompact: false),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!Breakpoints.isShortHeight(context)) _buildHeader(kontribusi),
        _buildDenseSummaryRow(
          kontribusi: kontribusi,
          formatCurrency: formatCurrency,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardTargetCard(
                    isLoading: _isLoading,
                    monthlyFixedCost: _monthlyFixedCost,
                    contribution: kontribusi,
                    marginRatio: marginRatio,
                    dense: isShort,
                  ),
                  const SizedBox(height: 16),
                  _DashboardSyncCard(dense: isShort),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sideCards,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
