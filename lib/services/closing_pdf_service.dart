import 'dart:io';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/fixed_cost_math.dart';
import '../core/local_db.dart';
import '../models/daily_closing.dart';
import '../models/expense.dart';
import '../models/transaction.dart';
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
    final end = day.add(const Duration(days: 1));
    final monthly = from != null;
    final summary =
        await ReportService.instance.buildReport(from: start, to: day);
    final transactions = await LocalDb.instance
        .getTransactionsBetween(start, end, limit: null);
    transactions.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final expenses =
        await LocalDb.instance.getExpensesBetween(start, end, limit: null);
    expenses.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Text(
            AppSettings.instance.storeName.value.toUpperCase(),
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(monthly ? 'Laporan Closing Bulanan' : 'Laporan Closing Harian',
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
          ),
          pw.SizedBox(height: 12),
          ..._summaryBlock(summary, closing, target, monthly: monthly),
          pw.SizedBox(height: 16),
          _sectionTitle('Penjualan (${transactions.where((t) => !t.isVoided).length} transaksi)'),
          _salesTable(transactions),
          pw.SizedBox(height: 16),
          _sectionTitle('Pengeluaran (${expenses.length})'),
          _expenseTable(expenses),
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
    int? target, {
    bool monthly = false,
  }) {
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
      if (!monthly) ...[
        _kv('Cash aktual', rp(closing.cashActual)),
        _kv('Selisih kas', signedRp(closing.cashDifference)),
      ],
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

  pw.Widget _salesTable(List<Transaction> txs) {
    final fmt = NumberFormat.decimalPattern('id');
    final timeFmt = DateFormat('HH:mm');
    return pw.TableHelper.fromTextArray(
      headers: const ['Jam', 'Nota', 'Metode', 'Item', 'Total', 'Status'],
      cellStyle: const pw.TextStyle(fontSize: 8),
      headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      data: [
        for (final t in txs)
          [
            timeFmt.format(t.createdAt),
            t.notaNo ?? '#${t.id}',
            t.paymentMethod ?? '-',
            _itemSummary(t),
            fmt.format(t.total),
            t.isVoided ? 'VOID' : 'OK',
          ],
      ],
    );
  }

  String _itemSummary(Transaction t) {
    final text = t.items.take(2).map((i) => '${i.qty}x ${i.productName}').join(', ');
    return t.items.length > 2 ? '$text, ...' : text;
  }

  pw.Widget _expenseTable(List<Expense> exps) {
    final fmt = NumberFormat.decimalPattern('id');
    final timeFmt = DateFormat('HH:mm');
    return pw.TableHelper.fromTextArray(
      headers: const ['Jam', 'Nama', 'Kategori', 'Jumlah'],
      cellStyle: const pw.TextStyle(fontSize: 8),
      headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
      data: [
        for (final e in exps)
          [
            timeFmt.format(e.createdAt),
            e.itemName,
            e.categoryName,
            fmt.format(e.amount),
          ],
      ],
    );
  }
}
