part of 'printer_service.dart';

extension PrinterClosingReceipt on PrinterService {
  Future<bool> printClosing(DailyClosing closing,
      {int? target, DateTime? from}) {
    return _printBytesOf(
        (generator) async => _closingBytes(closing, target, generator, from));
  }

  List<int> _closingBytes(
      DailyClosing c, int? target, Generator g, DateTime? from) {
    final settings = AppSettings.instance;
    final fmt = NumberFormat.decimalPattern('id');
    final bytes = <int>[];
    final sisaBahan = c.totalSales - c.totalHpp;
    final sisaUang = sisaBahan - c.totalExpenses;

    bytes.addAll(g.reset());
    bytes.addAll(g.text(
      settings.storeName.value.toUpperCase(),
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    ));
    bytes.addAll(g.text(
      from == null ? 'LAPORAN CLOSING' : 'LAPORAN CLOSING BULANAN',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));
    bytes.addAll(g.hr());
    if (from == null) {
      bytes.addAll(_line(g, 'Tanggal',
          DateFormat('dd/MM/yyyy').format(c.closedAt)));
    } else {
      bytes.addAll(_line(
          g,
          'Periode',
          '${DateFormat('dd/MM/yy').format(from)} - '
              '${DateFormat('dd/MM/yy').format(c.closedAt)}'));
    }
    bytes.addAll(_line(g, 'Oleh', c.closedBy));
    bytes.addAll(_line(g, 'Waktu', DateFormat('HH:mm').format(c.closedAt)));
    bytes.addAll(g.hr());
    bytes.addAll(_line(g, 'Jumlah Transaksi', '${c.totalTransactions}'));
    bytes.addAll(_line(g, 'Uang Masuk', _rp(fmt, c.totalSales)));
    bytes.addAll(_line(g, 'Modal bahan', _rp(fmt, c.totalHpp)));
    bytes.addAll(_line(g, 'Sisa setelah bahan', _rp(fmt, sisaBahan)));
    bytes.addAll(_line(g, 'Belanja & biaya lain', _rp(fmt, c.totalExpenses)));
    bytes.addAll(
        _line(g, 'Sisa Uang (sebelum biaya tetap)', _rp(fmt, sisaUang)));
    bytes.addAll(g.hr());
    if (target == null) {
      bytes.addAll(g.text('Target biaya tetap belum diisi. Isi di Pengaturan.'));
    } else {
      final hasil = sisaUang - target;
      bytes.addAll(_line(g, 'Target biaya tetap', _rp(fmt, target)));
      bytes.addAll(_line(
        g,
        'Hasil akhir',
        hasil < 0 ? '- ${_rp(fmt, -hasil)}' : _rp(fmt, hasil),
        bold: true,
      ));
      if (hasil < 0) {
        bytes.addAll(g.text(
            'Penjualan belum menutup biaya tetap. Kekurangannya ${_rp(fmt, -hasil)}'));
        final marginRatio = c.totalSales > 0 ? sisaBahan / c.totalSales : 0.0;
        if (marginRatio > 0) {
          bytes.addAll(g.text(
            'Perkiraan uang masuk tambahan yang dibutuhkan: ${_rp(fmt, ((-hasil) / marginRatio).round())}.',
            styles: const PosStyles(bold: true),
          ));
        }
      }
    }
    bytes.addAll(g.hr());
    bytes.addAll(_line(g, 'Cash Seharusnya', _rp(fmt, c.cashExpected)));
    bytes.addAll(_line(g, 'Cash Aktual', _rp(fmt, c.cashActual)));
    bytes.addAll(_line(g, 'Selisih', _rp(fmt, c.cashDifference)));
    bytes.addAll(g.hr());
    bytes.addAll(_line(
        g, 'Void', '${c.voidCount} | ${_rp(fmt, c.totalVoidAmount)}'));
    final note = c.closingNote;
    if (note != null && note.isNotEmpty) {
      bytes.addAll(g.text('Catatan: $note'));
    }
    bytes.addAll(g.feed(1));
    bytes.addAll(g.cut());
    return bytes;
  }

  String _rp(NumberFormat fmt, int value) => 'Rp ${fmt.format(value)}';

  List<int> _line(Generator g, String label, String value,
      {bool bold = false}) {
    const width = 32;
    final pad = width - label.length - value.length;
    final text = pad >= 1
        ? '$label${' ' * pad}$value'
        : '$label\n${value.padLeft(width)}';
    return g.text(text, styles: PosStyles(bold: bold));
  }
}
