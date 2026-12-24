import 'dart:io';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/fixed_cost_math.dart';
import '../models/daily_closing.dart';
import '../models/expense.dart';
import 'app_settings.dart';
import 'report_service.dart';

const String _folderPath =
    '/storage/emulated/0/Download/NatunaPOS/Laporan';

class ClosingPdfService {
  ClosingPdfService._();
  static final ClosingPdfService instance = ClosingPdfService._();

  Future<String> generate(DailyClosing closing,
      {int? target, DateTime? from}) async {
    final day = DateTime.parse(closing.closingDate);
    final start = from ?? day;
    final monthly = from != null;
    final summary =
        await ReportService.instance.buildReport(from: start, to: day);

    final settings = AppSettings.instance;
    pw.ImageProvider? logo;
    final logoFile = settings.logoPath.value;
    if (logoFile != null && File(logoFile).existsSync()) {
      try {
        logo = pw.MemoryImage(File(logoFile).readAsBytesSync());
      } catch (_) {
        logo = null;
      }
    }
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                if (logo != null) ...[
                  pw.Image(logo, height: 48),
                  pw.SizedBox(height: 4),
                ],
                pw.Text(
                  settings.storeName.value.toUpperCase(),
                  style: pw.TextStyle(
                      fontSize: 14, fontWeight: pw.FontWeight.bold),
                ),
                if (settings.storeSubtitle.value.isNotEmpty)
                  pw.Text(settings.storeSubtitle.value,
                      style: const pw.TextStyle(fontSize: 9)),
                if (settings.storeAddress.value.isNotEmpty)
                  pw.Text(settings.storeAddress.value,
                      style: const pw.TextStyle(fontSize: 9)),
                if (settings.storePhone.value.isNotEmpty)
                  pw.Text('Telp: ${settings.storePhone.value}',
                      style: const pw.TextStyle(fontSize: 9)),
                pw.SizedBox(height: 4),
                pw.Text(
                    monthly
                        ? 'Laporan Closing Bulanan'
                        : 'Laporan Closing Harian',
                    style: const pw.TextStyle(fontSize: 11)),
                pw.SizedBox(height: 4),
                pw.Text(
                  monthly
                      ? 'Periode ${DateFormat('dd/MM/yyyy').format(start)} - '
                          '${DateFormat('dd/MM/yyyy').format(day)} - '
                          'Ditutup oleh ${closing.closedBy} pada '
                          '${DateFormat('HH:mm').format(closing.closedAt)}'
                      : 'Tanggal ${DateFormat('dd/MM/yyyy').format(day)} - '
                          'Ditutup oleh ${closing.closedBy} pada '
                          '${DateFormat('HH:mm').format(closing.closedAt)}',
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
                ],
              ),
            ],
          ),
          pw.Divider(height: 16),
          ..._summaryBlock(summary, closing, target),
          pw.SizedBox(height: 16),
          _sectionTitle('Menu Terlaris (${summary.topProducts.length})'),
          _salesTable(summary.topProducts),
          pw.SizedBox(height: 16),
          _sectionTitle('Pengeluaran (${summary.expenses.length})'),
          _expenseTable(summary.expenses),
        ],
      ),
    );

    final status = await Permission.manageExternalStorage.request();
    if (!status.isGranted) {
      throw Exception('Izin akses semua file belum diberikan.');
    }
    final folder = Directory(_folderPath);
    if (!folder.existsSync()) folder.createSync(recursive: true);
    final file = File('${folder.path}/'
        '${monthly ? '${DateFormat('yyyy-MM').format(day)}_bulanan' : closing.closingDate}.pdf');
    await file.writeAsBytes(await doc.save());
    return file.path;
  }

  List<pw.Widget> _summaryBlock(
    ReportSummary s,
    DailyClosing closing,
    int? target,
  ) {
    final fmt = NumberFormat.decimalPattern('id');
    String rp(int v) => 'Rp ${fmt.format(v)}';
    String signedRp(int v) =>
        v < 0 ? '- ${rp(v.abs())}' : rp(v);
    final rincian = <pw.Widget>[
      _kv('Uang Masuk', rp(s.totalSales), bold: true),
      _kv('(-) Modal bahan', '- ${rp(s.totalHpp)}'),
      _kv('Sisa setelah bahan', rp(s.grossProfit), bold: true),
      _kv('(-) Belanja & biaya lain', '- ${rp(s.totalExpenses)}'),
      _kv('Sisa Uang (sebelum biaya tetap)', rp(s.netProfit), bold: true),
    ];
    if (target == null) {
      rincian.add(pw.Text(
        'Target biaya tetap belum diisi di Pengaturan.',
        style: const pw.TextStyle(fontSize: 9),
      ));
    } else {
      final selisih = s.netProfit - target;
      final impas = FixedCostMath.revenueToCloseGap(
        gap: s.totalExpenses + target,
        grossProfit: s.grossProfit,
        sales: s.totalSales,
      );
      rincian.addAll([
        _kv('(-) Target biaya tetap', '- ${rp(target)}'),
        _kv(
          'Selisih setelah biaya tetap',
          '${selisih < 0 ? '- ' : ''}${rp(selisih.abs())}',
          bold: true,
        ),
        _kv(
          'Penjualan impas',
          impas == null ? 'Belum bisa dihitung' : rp(impas),
          bold: true,
        ),
      ]);
    }
    rincian.addAll([
      _kv('Pembayaran tunai', rp(s.cashExpected)),
      _kv('Pembayaran QRIS', rp(s.qrisTotal)),
      if (s.unknownPaymentTotal > 0)
        _kv('Pembayaran tidak diketahui', rp(s.unknownPaymentTotal)),
      _kv(
        'Total Pembayaran',
        rp(s.cashExpected + s.qrisTotal + s.unknownPaymentTotal),
        bold: true,
      ),
      _kv(
        'Pembatalan',
        s.totalVoidCount == 0
            ? 'Tidak ada'
            : '${s.totalVoidCount} - ${rp(s.totalVoidAmount + s.totalVoidOpenOrderAmount)}',
      ),
      _kv('Cash aktual', rp(closing.cashActual)),
      _kv('Selisih kas', signedRp(closing.cashDifference)),
      if (closing.closingNote != null && closing.closingNote!.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Catatan',
                  style: const pw.TextStyle(fontSize: 10)),
              pw.Text(closing.closingNote!,
                  style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
    ]);
    return [
      pw.Row(children: [
        _box('Uang Masuk', rp(s.totalSales)),
        pw.SizedBox(width: 8),
        _box('Modal & Belanja', '- ${rp(s.totalHpp + s.totalExpenses)}'),
        pw.SizedBox(width: 8),
        _box('Sisa Uang (sebelum biaya tetap)', rp(s.netProfit)),
      ]),
      pw.SizedBox(height: 12),
      _sectionTitle('Rincian Uang'),
      ...rincian,
    ];
  }

  pw.Widget _box(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  pw.Widget _kv(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: 10,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _salesTable(List<Map<String, dynamic>> products) {
    final fmt = NumberFormat.decimalPattern('id');
    int money(Map<String, dynamic> p, String key) =>
        (p[key] as num?)?.toInt() ?? 0;
    return pw.TableHelper.fromTextArray(
      headers: const ['No', 'Menu', 'Porsi', 'Omzet', 'Untung', 'Margin'],
      cellStyle: const pw.TextStyle(fontSize: 8),
      headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      data: [
        for (int i = 0; i < products.length; i++)
          [
            '${i + 1}',
            products[i]['name'] as String,
            '${products[i]['qty_sold']}',
            'Rp ${fmt.format(money(products[i], 'revenue'))}',
            'Rp ${fmt.format(money(products[i], 'profit'))}',
            _marginLabel(products[i]),
          ],
      ],
    );
  }

  String _marginLabel(Map<String, dynamic> p) {
    final revenue = (p['revenue'] as num?)?.toInt() ?? 0;
    final profit = (p['profit'] as num?)?.toInt() ?? 0;
    final margin = revenue > 0 ? profit / revenue * 100 : 0.0;
    return '${margin.toStringAsFixed(0)}%';
  }

  pw.Widget _expenseTable(List<Expense> exps) {
    final fmt = NumberFormat.decimalPattern('id');
    final groups = <String, ({int total, int count})>{};
    for (final e in exps) {
      final g = groups[e.itemName];
      groups[e.itemName] = (
        total: (g?.total ?? 0) + e.amount,
        count: (g?.count ?? 0) + 1,
      );
    }
    final sorted = groups.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));
    return pw.TableHelper.fromTextArray(
      headers: const ['Nama', 'Jumlah Transaksi', 'Total'],
      cellStyle: const pw.TextStyle(fontSize: 8),
      headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      data: [
        for (final g in sorted)
          [
            g.key,
            '${g.value.count} transaksi',
            '- Rp ${fmt.format(g.value.total)}',
          ],
      ],
    );
  }
}
