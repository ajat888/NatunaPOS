part of '../reports_screen.dart';

void _showSpecificInfo(BuildContext context, String title, String message) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: Text(title),
      content: Text(message,
          style: const TextStyle(fontSize: 13, color: AppTheme.textColor)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI')),
      ],
    ),
  );
}

void _showDetailInfo(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: const Text('Cara menghitung untung'),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Pemasukan',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Semua uang dari penjualan pada periode ini. Transaksi yang dibatalkan tidak dihitung.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('2. Modal bahan',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Nilai bahan pada menu yang terjual. Bukan semua belanja bahan, hanya bahan yang sudah jadi penjualan.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('3. Untung kotor',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text('Pemasukan dikurangi modal bahan.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('4. Pengeluaran lain',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Biaya di luar bahan menu, seperti listrik, gaji, sewa, dan peralatan.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('5. Untung bersih',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Untung kotor dikurangi pengeluaran lain. Ini untung sebelum biaya tetap (sewa, listrik, gaji) yang diisi di Pengaturan.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('6. Biaya tetap',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Sewa, listrik, dan gaji bulanan dari Pengaturan, dibagi sesuai jumlah hari periode yang dipilih. Dipakai untuk menghitung titik impas.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('Uang tunai di laci',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Uang dari penjualan tunai yang masuk ke laci kasir. Belanja belum dipotong dari angka ini, jadi bukan untung dan belum tentu sama dengan uang fisik yang tersisa di laci.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('Belanja bahan',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Uang untuk membeli bahan persediaan, misalnya beras, minyak, atau daging. Uangnya sudah keluar, tetapi belum dihitung biaya karena bahannya belum terjual. Contoh: beli beras Rp 100.000, baru Rp 50.000 yang terpakai bulan ini — yang dihitung biaya hanya Rp 50.000.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI')),
      ],
    ),
  );
}

void _showMoneyTerms(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: const Text('Tiga angka yang sering tertukar'),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pemasukan',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Semua uang dari penjualan, tunai maupun QRIS. Ini bukan untung, karena biaya belum dikurangi.',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('Untung bersih',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Pemasukan dikurangi modal bahan dan pengeluaran lain. Ini yang bisa Anda pakai untuk membayar sewa, listrik, dan gaji.',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            SizedBox(height: 12),
            Text('Uang tunai masuk',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Hanya pembayaran tunai yang masuk laci. QRIS masuk rekening. Belanja belum dipotong dari angka ini, jadi bisa lebih besar daripada untung.',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
            Divider(height: 24, color: Color(0xFFE2E8F0)),
            Text('Contoh',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppTheme.textColor)),
            SizedBox(height: 4),
            Text(
                'Jual Rp 1.000.000. Modal bahan menu Rp 400.000. Listrik Rp 100.000. '
                'Untung bersih = Rp 500.000. Uang tunai yang tercatat masuk tetap '
                'Rp 1.000.000 karena belanja belum dipotong di angka itu.',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI')),
      ],
    ),
  );
}
