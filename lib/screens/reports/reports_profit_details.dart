part of '../reports_screen.dart';

class _ReportsProfitDetails extends StatelessWidget {
  final ReportSummary summary;

  const _ReportsProfitDetails({required this.summary});

  @override
  Widget build(BuildContext context) {
    final avgTx = summary.totalTransactions > 0
        ? summary.totalSales ~/ summary.totalTransactions
        : 0;
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: const Text(
            'Cara hitung untung',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Dari penjualan sampai untung bersih',
            style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
          ),
          iconColor: AppTheme.primaryColor,
          collapsedIconColor: AppTheme.textLightColor,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueListenableBuilder<int>(
              valueListenable: FixedCostSettings.instance.monthly,
              builder: (context, monthly, _) =>
                  _details(context, monthly, avgTx),
            ),
          ],
        ),
      ),
    );
  }

  Widget _details(BuildContext context, int monthly, int avgTx) {
    final fixedCost = monthly > 0
        ? FixedCostMath.share(
            monthly: monthly,
            from: summary.from,
            to: summary.to,
          )
        : 0;
    final bersih = summary.netProfit - fixedCost;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'CARA MENGHITUNG',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppTheme.textLightColor,
                ),
              ),
            ),
            InkWell(
              onTap: () => _showDetailInfo(context),
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.help_outline,
                  size: 16,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _row('Penjualan', _rp(summary.totalSales), bold: true),
        if (summary.totalSales > 0) ...[
          const SizedBox(height: 8),
          _buildProgressBar(summary),
          const SizedBox(height: 6),
          const Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendDot(color: AppTheme.dangerColor, label: 'Modal bahan'),
              _LegendDot(color: Color(0xFFEF6C00), label: 'Pengeluaran lain'),
              _LegendDot(color: Color(0xFF2E7D32), label: 'Sisa untung'),
            ],
          ),
        ],
        const Divider(height: 20, color: Color(0xFFE2E8F0)),
        _row(
          '(-) Modal bahan',
          _rp(summary.totalHpp),
          danger: true,
          onInfo: () => _showSpecificInfo(
            context,
            'Modal bahan',
            'Modal bahan dari setiap menu yang terjual, misalnya harga daging, '
                'beras, dan sayur di piring pelanggan. Angkanya diambil dari '
                'modal bahan per menu yang Anda isi di daftar menu.',
          ),
        ),
        const SizedBox(height: 4),
        _row('= Untung kotor', _rp(summary.grossProfit), bold: true),
        const Divider(height: 20, color: Color(0xFFE2E8F0)),
        _row(
          '(-) Pengeluaran lain',
          _rp(summary.totalExpenses),
          danger: true,
          onInfo: () => _showSpecificInfo(
            context,
            'Pengeluaran lain',
            'Biaya di luar modal bahan menu, seperti peralatan atau kemasan. '
            'Sewa, listrik, dan gaji tidak dicatat di sini, tetapi di Pengaturan biaya tetap. '
            'Belanja bahan yang masuk stok tidak dihitung di sini.',
          ),
        ),
        const SizedBox(height: 4),
        _row(
          '= Untung sebelum biaya tetap',
          _rp(summary.netProfit),
          bold: true,
          danger: summary.netProfit < 0,
        ),
        const Divider(height: 20, color: Color(0xFFE2E8F0)),
        _row(
          monthly > 0
              ? '(-) Biaya tetap periode ini'
              : '(-) Biaya tetap (belum diisi)',
          _rp(fixedCost),
          danger: true,
        ),
        const SizedBox(height: 4),
        _row(
          '= Untung bersih',
          _rp(bersih),
          bold: true,
          danger: bersih < 0,
          positive: bersih >= 0,
        ),
        const SizedBox(height: 6),
        const Text(
          'Untung bersih inilah angka yang tampil di kartu atas.',
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textLightColor,
            height: 1.35,
          ),
        ),
        const Divider(height: 24, color: Color(0xFFE2E8F0)),
        const Text(
          'UANG KELUAR, BELANJA, DAN PEMBATALAN',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: AppTheme.textLightColor,
          ),
        ),
        const SizedBox(height: 8),
        _row(
          'Total uang keluar dari laci',
          _rp(summary.totalStockPurchases + summary.totalExpenses),
        ),
        const SizedBox(height: 4),
        _row(
          'Belanja bahan (tidak mengurangi untung lagi)',
          _rp(summary.totalStockPurchases),
          onInfo: () => _showSpecificInfo(
            context,
            'Belanja bahan',
            'Uang untuk membeli bahan persediaan, misalnya beras, minyak, atau '
                'daging. Uangnya sudah keluar dari laci, tetapi belum menjadi '
                'biaya periode ini. Biaya baru muncul saat bahannya terjual, '
                'lewat "modal bahan" tiap menu.\n\n'
                'Contoh: beli beras Rp 100.000, baru Rp 50.000 yang terpakai '
                'untuk menu yang terjual. Yang dihitung biaya hanya Rp 50.000. '
                'Kalau Rp 100.000 juga dihitung, untung Anda akan terlihat lebih '
                'kecil dari yang sebenarnya.',
          ),
        ),
        const SizedBox(height: 4),
        _row(
          'Pembayaran QRIS (masuk rekening, bukan laci)',
          _rp(summary.qrisTotal),
          onInfo: () => _showSpecificInfo(
            context,
            'QRIS',
            'Uang dari pembayaran QRIS masuk ke rekening, bukan ke laci kasir. '
                'Karena itu angkanya tidak termasuk dalam "uang tunai masuk".',
          ),
        ),
        if (summary.unknownPaymentTotal > 0) ...[
          const SizedBox(height: 4),
          _row('Cara bayar tidak diketahui',
              _rp(summary.unknownPaymentTotal)),
        ],
        const SizedBox(height: 4),
        _row('Jumlah item terjual', '${summary.totalItems} item'),
        const SizedBox(height: 4),
        _row('Rata-rata pemasukan per transaksi', _rp(avgTx)),
        const SizedBox(height: 4),
        if (summary.voidTransactionCount > 0) ...[
          _row(
            'Transaksi dibatalkan (tidak masuk pemasukan)',
            '${summary.voidTransactionCount} · ${_rp(summary.totalVoidAmount)}',
            danger: true,
          ),
          const SizedBox(height: 4),
        ],
        if (summary.voidOpenOrderCount > 0) ...[
          _row(
            'Pesanan dibatalkan (tidak masuk pemasukan)',
            '${summary.voidOpenOrderCount} · '
                '${_rp(summary.totalVoidOpenOrderAmount)}',
            danger: true,
          ),
          const SizedBox(height: 4),
        ],
        if (summary.voidTransactionCount == 0 &&
            summary.voidOpenOrderCount == 0)
          _row('Pembatalan', 'Tidak ada'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppTheme.textLightColor,
          ),
        ),
      ],
    );
  }
}

Widget _buildProgressBar(ReportSummary summary) {
  final sales = summary.totalSales < 0 ? 0 : summary.totalSales;
  final hpp = summary.totalHpp < 0
      ? 0
      : (summary.totalHpp > sales ? sales : summary.totalHpp);
  final afterHpp = sales - hpp;
  final exp = summary.totalExpenses < 0
      ? 0
      : (summary.totalExpenses > afterHpp ? afterHpp : summary.totalExpenses);
  final afterExp = afterHpp - exp;
  final profit = summary.netProfit <= 0
      ? 0
      : (summary.netProfit > afterExp ? afterExp : summary.netProfit);

  return Container(
    height: 10,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(5),
      color: const Color(0xFFE2E8F0),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Row(
        children: [
          if (hpp > 0)
            Expanded(
              flex: hpp,
              child: Container(color: AppTheme.dangerColor),
            ),
          if (exp > 0)
            Expanded(
              flex: exp,
              child: Container(color: const Color(0xFFEF6C00)),
            ),
          if (profit > 0)
            Expanded(
              flex: profit,
              child: Container(color: const Color(0xFF2E7D32)),
            ),
        ],
      ),
    ),
  );
}
