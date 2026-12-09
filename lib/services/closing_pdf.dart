import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../core/closing_figures.dart';
import '../models/daily_closing.dart';
import 'app_settings.dart';

/// Arsip closing dalam bentuk PDF A4 satu halaman.
/// Labelnya sama dengan struk 58 mm, angkanya dari ClosingFigures.
/// File hanya dibuat sementara untuk dibagikan. Arsip utamanya ada di email owner.
class ClosingPdf {
  static Future<Uint8List> build(DailyClosing c, int? target) async {
    final f = ClosingFigures(c, target);
    final fmt = NumberFormat.decimalPattern('id');
    String rp(int v) => 'Rp ${fmt.format(v)}';
    final store = AppSettings.instance.storeName.value;

    final rows = <pw.Widget>[
      _line('Tanggal', DateFormat('dd/MM/yyyy').format(c.closedAt)),
      _line('Oleh', c.closedBy),
      _line('Waktu', DateFormat('HH:mm').format(c.closedAt)),
      pw.Divider(),
      _line('Jumlah Transaksi', '${c.totalTransactions}'),
      _line('Uang Masuk', rp(c.totalSales)),
      _line('Modal bahan', rp(c.totalHpp)),
      _line('Sisa setelah bahan', rp(f.sisaBahan)),
      _line('Belanja & biaya lain', rp(c.totalExpenses)),
      _line('Sisa Uang (sebelum biaya tetap)', rp(f.sisaUang)),
      pw.Divider(),
    ];

    final hasil = f.hasil;
    if (target == null || hasil == null) {
      rows.add(pw.Text('Target biaya tetap belum diisi. Isi di Pengaturan.'));
    } else {
      rows.add(_line('Target biaya tetap', rp(target)));
      rows.add(_line(
        'Hasil akhir',
        hasil < 0 ? '- ${rp(-hasil)}' : rp(hasil),
        bold: true,
      ));
      final kurang = f.kekurangan;
      if (kurang != null) {
        rows.add(pw.SizedBox(height: 6));
        rows.add(pw.Text(
            'Penjualan belum menutup biaya tetap. Kekurangannya ${rp(kurang)}'));
        final tambahan = f.tambahanUangMasuk;
        if (tambahan != null) {
          rows.add(pw.Text(
            'Perkiraan uang masuk tambahan yang dibutuhkan: ${rp(tambahan)}.',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ));
        }
      }
    }

    rows.add(pw.Divider());
    rows.add(_line('Cash Seharusnya', rp(c.cashExpected)));
    rows.add(_line('Cash Aktual', rp(c.cashActual)));
    rows.add(_line('Selisih', rp(c.cashDifference)));
    rows.add(pw.Divider());
    rows.add(_line('Void', '${c.voidCount} | ${rp(c.totalVoidAmount)}'));
    final note = c.closingNote;
    if (note != null && note.isNotEmpty) {
      rows.add(pw.SizedBox(height: 6));
      rows.add(pw.Text('Catatan: $note'));
    }

    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.Text(
              store.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'LAPORAN CLOSING',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 16),
          ...rows,
        ],
      ),
    ));
    return doc.save();
  }

  /// Membuat PDF sementara lalu membuka menu bagikan HP.
  /// Kasir memilih Gmail, lalu email terkirim dengan PDF terlampir.
  static Future<void> share(DailyClosing c, int? target) async {
    final bytes = await build(c, target);
    final dir = await getTemporaryDirectory();
    final safeDate = c.closingDate.replaceAll(RegExp(r'[^0-9A-Za-z-]'), '-');
    final file = File('${dir.path}/laporan_closing_$safeDate.pdf');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: 'Laporan closing ${c.closingDate}',
      text: 'Laporan closing ${c.closingDate} terlampir.',
    );
  }

  static pw.Widget _line(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.Text(value, style: style),
        ],
      ),
    );
  }
}
