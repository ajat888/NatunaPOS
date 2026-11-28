part of '../reports_screen.dart';

class _ReportsCashOut extends StatelessWidget {
  final ReportSummary summary;
  const _ReportsCashOut({required this.summary});

  @override
  Widget build(BuildContext context) {
    final belanjaBahan = summary.totalStockPurchases;
    final pengeluaranLain = summary.totalExpenses;
    if (belanjaBahan <= 0 && pengeluaranLain <= 0) {
      return const SizedBox.shrink();
    }
    final fmt = NumberFormat.decimalPattern('id');
    final total = belanjaBahan + pengeluaranLain;
    final selisihStok = belanjaBahan - summary.totalHpp;
    final perluTanda = belanjaBahan == 0 &&
        summary.totalHpp > 0 &&
        !summary.hasStockCategory;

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
            'Uang Keluar Periode Ini',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Termasuk belanja bahan, yang biayanya sudah masuk modal per menu.',
            style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
          ),
          const SizedBox(height: 12),
          _row('Belanja bahan', 'Rp ${fmt.format(belanjaBahan)}'),
          const SizedBox(height: 6),
          _row('Pengeluaran lain', 'Rp ${fmt.format(pengeluaranLain)}'),
          const Divider(height: 16, color: Color(0xFFE2E8F0)),
          _row('Total uang keluar', 'Rp ${fmt.format(total)}', bold: true),
          if (perluTanda) ...[
            const SizedBox(height: 12),
            _stockWarning(fmt),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              _stockText(selisihStok, fmt),
              style: const TextStyle(fontSize: 11, color: AppTheme.textLightColor),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Belum termasuk biaya tetap (gaji, sewa) yang diisi di Pengaturan.',
            style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
          ),
        ],
      ),
    );
  }

  Widget _stockWarning(NumberFormat fmt) {
    final color = Colors.orange.shade800;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Belanja bahan tercatat Rp 0, padahal modal bahan yang terjual '
              'Rp ${fmt.format(summary.totalHpp)}. Kalau bahan dibeli lewat '
              'kategori pengeluaran biasa, tandai kategori itu sebagai belanja '
              'bahan. Kalau tidak, biaya bahan terhitung dua kali dan untung '
              'bersih terlihat lebih kecil dari sebenarnya.',
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textColor, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  String _stockText(int selisih, NumberFormat fmt) {
    if (selisih == 0) {
      return 'Belanja bahan sama dengan bahan yang sudah terpakai.';
    }
    if (selisih > 0) {
      return 'Stok bertambah sekitar Rp ${fmt.format(selisih)}: belanja bahan '
          'lebih besar daripada bahan yang terpakai.';
    }
    return 'Stok berkurang sekitar Rp ${fmt.format(-selisih)}: bahan yang '
        'terpakai lebih besar daripada belanja periode ini.';
  }
}
