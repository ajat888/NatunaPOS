// lib/screens/closing_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/local_db.dart';
import '../models/daily_closing.dart';
import '../core/fixed_cost_math.dart';
import '../core/fixed_cost_settings.dart';
import '../services/app_settings.dart';
import '../services/closing_pdf_service.dart';
import '../services/printer_service.dart';
import '../services/report_service.dart';
import '../services/supabase_service.dart';
import '../services/auto_sync_scheduler.dart';
import '../services/sync_status_service.dart';
import '../widgets/common/rejected_sync_dialog.dart';
import 'login_screen.dart';

part 'closing/already_closed_view.dart';
part 'closing/closing_summary_section.dart';
part 'closing/closing_cash_section.dart';
part 'closing/closing_confirmation_dialog.dart';

class ClosingScreen extends StatefulWidget {
  const ClosingScreen({super.key});

  @override
  State<ClosingScreen> createState() => _ClosingScreenState();
}

class _ClosingScreenState extends State<ClosingScreen> {
  final _formatter = NumberFormat.decimalPattern('id');
  bool _cashChecked = false;
  bool _isSaving = false;
  bool _isLoading = true;
  DailyClosing? _existingClosing;
  ReportSummary? _todaySummary;
  int _pendingSync = 0;
  String? _loadedDateKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _isSaving = false;
        _cashChecked = false;
      });
    }
    try {
      final dateKey = _todayKey();
      _loadedDateKey = dateKey;
      final existing = await LocalDb.instance.getDailyClosingByDate(dateKey);
      if (existing != null) {
        if (!mounted) return;
        setState(() {
          _existingClosing = existing;
          _isLoading = false;
        });
        return;
      }
      final now = DateTime.parse(dateKey);
      final todayStart = DateTime(now.year, now.month, now.day);
      final summary = await ReportService.instance.buildReport(
        from: todayStart,
        to: todayStart,
      );
      await SyncStatusService.instance.refreshPendingCount();
      final pending = SyncStatusService.instance.pendingCount.value;
      if (!mounted) return;
      setState(() {
        _todaySummary = summary;
        _pendingSync = pending;
        _existingClosing = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat data closing'),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  int? _targetFor(DailyClosing closing, {DateTime? from}) {
    final monthly = FixedCostSettings.instance.currentMonthly;
    if (monthly <= 0) return null;
    final day = DateTime.parse(closing.closingDate);
    return FixedCostMath.share(monthly: monthly, from: from ?? day, to: day);
  }

  List<DateTime?> _periodsFor(DailyClosing closing) {
    final day = DateTime.parse(closing.closingDate);
    final monthStart = DateTime(day.year, day.month, 1);
    final isLastDay = day.month != day.add(const Duration(days: 1)).month;
    return [null, if (isLastDay) monthStart];
  }

  Future<void> _savePdf(
    DailyClosing closing,
    ScaffoldMessengerState messenger,
  ) async {
    for (final from in _periodsFor(closing)) {
      try {
        final path = await ClosingPdfService.instance.generate(closing,
            target: _targetFor(closing, from: from), from: from);
        messenger.showSnackBar(
          SnackBar(
            content: Text(from == null
                ? 'PDF closing tersimpan di: $path'
                : 'PDF closing bulanan tersimpan di: $path'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (_) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(from == null
                ? 'PDF closing gagal dibuat. Closing tetap tersimpan.'
                : 'PDF closing bulanan gagal dibuat. Closing tetap tersimpan.'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    }
  }

  Future<void> _reprintPdf() async {
    final closing = _existingClosing;
    if (closing == null) return;
    await _savePdf(closing, ScaffoldMessenger.of(context));
  }

  Future<void> _reprintClosing() async {
    final closing = _existingClosing;
    if (closing == null) return;
    await _printClosing(closing, ScaffoldMessenger.of(context));
  }

  Future<void> _cancelClosing() async {
    final closing = _existingClosing;
    if (closing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Closing'),
        content: Text(
            'Closing tanggal ${closing.closingDate} akan dihapus di HP ini dan hari itu bisa dijual serta closing lagi. '
            'Data server ditimpa saat closing ulang. Lanjutkan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('TIDAK'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('YA, BATALKAN'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await LocalDb.instance.deleteDailyClosingByDate(closing.closingDate);
    if (!mounted) return;
    setState(() => _existingClosing = null);
    await _load();
  }

  Future<DailyClosing> _monthlyClosing(
    DailyClosing closing,
    DateTime from,
  ) async {
    final day = DateTime.parse(closing.closingDate);
    final s = await ReportService.instance.buildReport(from: from, to: day);
    return closing.copyWith(
      totalSales: s.totalSales,
      totalTransactions: s.totalTransactions,
      totalHpp: s.totalHpp,
      totalExpenses: s.totalExpenses,
      totalVoidAmount: s.totalVoidAmount + s.totalVoidOpenOrderAmount,
      voidCount: s.totalVoidCount,
      cashExpected: s.cashExpected,
      cashActual: s.cashExpected,
      cashDifference: 0,
    );
  }

  Future<void> _printClosing(
    DailyClosing closing,
    ScaffoldMessengerState messenger,
  ) async {
    if ((AppSettings.instance.printerMac.value ?? '').isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Printer belum dipasang. Struk tidak dicetak.'),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
      return;
    }
    var printed = true;
    for (final from in _periodsFor(closing)) {
      try {
        final data =
            from == null ? closing : await _monthlyClosing(closing, from);
        final ok = await PrinterService.instance
            .printClosing(data,
                target: _targetFor(closing, from: from), from: from)
            .timeout(const Duration(seconds: 15), onTimeout: () => false);
        printed = printed && ok;
      } catch (_) {
        printed = false;
      }
    }
    if (!printed) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Struk closing gagal dicetak. Closing tetap tersimpan.'),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  Future<void> _submit() async {
  if (_isSaving) return;
  final summary = _todaySummary;
  if (summary == null) return;

  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ClosingConfirmationDialog(
      totalSales: summary.totalSales,
      cashExpected: summary.cashExpected,
    ),
  );
  if (confirmed != true) return;
  if (!mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  setState(() => _isSaving = true);

  try {
    final cashier = AppSettings.instance.cashierName.value.trim();
    final closedBy = cashier.isEmpty ? 'Kasir' : cashier;
    final closing = DailyClosing(
      id: 0,
      closingDate: _loadedDateKey ?? _todayKey(),
      totalSales: summary.totalSales,
      totalTransactions: summary.totalTransactions,
      totalHpp: summary.totalHpp,
      totalExpenses: summary.totalExpenses,
      totalVoidAmount:
          summary.totalVoidAmount + summary.totalVoidOpenOrderAmount,
      voidCount: summary.totalVoidCount,
      cashExpected: summary.cashExpected,
      cashActual: summary.cashExpected,
      cashDifference: 0,
      closingNote: null,
      closedBy: closedBy,
      closedAt: DateTime.now(),
    );

    await LocalDb.instance.insertDailyClosing(closing);
    await _printClosing(closing, messenger);
    await _savePdf(closing, messenger);
AutoSyncScheduler.instance
    .scheduleSync(delay: const Duration(seconds: 1));

if (!mounted) return;
if (!await confirmRejectedLogout(context)) {
  if (!mounted) return;
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Closing berhasil disimpan. Logout dibatalkan.'),
      backgroundColor: Colors.green,
    ),
  );
  await _load();
  return;
}
final pending = await SupabaseService().logout();
messenger.showSnackBar(
  SnackBar(
    content: Text(pending > 0
        ? 'Closing berhasil disimpan. Anda telah logout. $pending data menunggu sync, akan dikirim saat login berikutnya.'
        : 'Closing berhasil disimpan. Anda telah logout.'),
    backgroundColor: Colors.green,
    duration: const Duration(seconds: 3),
  ),
);
await navigator.pushAndRemoveUntil(
  MaterialPageRoute(builder: (_) => const LoginScreen()),
  (route) => false,
);
  } catch (e) {
    if (!mounted) return;
    setState(() => _isSaving = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
            'Gagal menyimpan closing: ${e.toString().replaceAll('Exception: ', '')}'),
        backgroundColor: AppTheme.dangerColor,
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Closing Harian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _load,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : (_existingClosing != null
              ? _AlreadyClosedView(
                  closing: _existingClosing!,
                  formatter: _formatter,
                  onReprint: _reprintClosing,
                  onReprintPdf: _reprintPdf,
                  onCancel: _cancelClosing,
                )
              : _buildForm()),
    );
  }

  Widget _buildForm() {
    final summary = _todaySummary;
    if (summary == null) {
      return const Center(
        child: Text('Data hari ini tidak tersedia.',
            style: TextStyle(color: AppTheme.textLightColor)),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ClosingSummarySection(summary: summary, pendingSync: _pendingSync),
          const SizedBox(height: 16),
          _ClosingCashSection(
            cashChecked: _cashChecked,
            onCheckedChanged: (v) => setState(() => _cashChecked = v),
            onSubmit: _cashChecked ? _submit : null,
            isSaving: _isSaving,
          ),
        ],
      ),
    );
  }
}