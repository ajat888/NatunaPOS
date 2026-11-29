import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/fixed_cost_math.dart';
import '../core/fixed_cost_settings.dart';
import '../core/theme.dart';
import '../models/expense.dart';
import '../models/transaction.dart';
import '../services/ai_report_service.dart';
import '../services/pin_service.dart';
import '../services/report_service.dart';

part 'reports/reports_filter_card.dart';
part 'reports/reports_header.dart';
part 'reports/reports_fixed_cost.dart';
part 'reports/reports_cash_out.dart';
part 'reports/reports_profit_details.dart';
part 'reports/reports_chart.dart';
part 'reports/reports_top_products.dart';
part 'reports/reports_margin_table.dart';
part 'reports/reports_lists.dart';
part 'reports/reports_pin_gate.dart';
part 'reports/reports_ai_view.dart';
part 'reports/report_dialogs.dart';
part 'reports/reports_detail_rows.dart';

enum ReportPreset { today, yesterday, thisMonth, last7, last30, custom }

const double _kMarginTipisPct = 30;
final NumberFormat _rupiahFmt = NumberFormat.decimalPattern('id');

String _rp(int value) => 'Rp ${_rupiahFmt.format(value)}';

String _rpRingkas(int value) {
  if (value >= 1000000) {
    final juta = value / 1000000;
    final text = juta == juta.roundToDouble()
        ? juta.toStringAsFixed(0)
        : juta.toStringAsFixed(1);
    return 'Rp ${text.replaceAll('.', ',')} jt';
  }
  if (value >= 1000) return 'Rp ${(value / 1000).round()} rb';
  return 'Rp $value';
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _from = _todayStart();
  DateTime _to = _todayStart();
  ReportPreset _preset = ReportPreset.today;
  ReportSummary? _summary;
  ReportSummary? _previous;
  ReportSummary? _monthToDate;
  bool _isLoading = true;
  bool _showAnalysis = false;

  bool _pinGateLoading = true;
  String? _pinGateError;
  String? _verifiedPin;
  bool _aiLoading = false;

  static DateTime _todayStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _isToToday {
    final now = DateTime.now();
    return _to.year == now.year && _to.month == now.month && _to.day == now.day;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_checkPinStatus());
  }

  Future<void> _checkPinStatus() async {
    setState(() {
      _pinGateLoading = true;
      _pinGateError = null;
    });
    try {
      final isUnlocked = await PinService.instance.checkUnlocked();
      if (isUnlocked) {
        final activePin = await PinService.instance.getActivePin();
        if (!mounted) return;
        setState(() {
          _pinGateLoading = false;
          _verifiedPin = activePin;
        });
        unawaited(_load());
        return;
      }

      final status = await PinService.instance.getStatus();
      if (!mounted) return;
      setState(() {
        _pinGateLoading = false;
      });
      unawaited(_showPinDialog(isSetup: !status.hasPin));
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceAll('Exception: ', '');
      setState(() {
        _pinGateLoading = false;
        _pinGateError = msg.isEmpty
            ? 'Halaman Laporan memerlukan koneksi internet. Periksa jaringan Anda.'
            : msg;
      });
    }
  }

  Future<void> _showPinDialog({required bool isSetup}) async {
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PinGateDialog(
        isSetup: isSetup,
        onVerify: PinService.instance.verifyPin,
        onSetup: PinService.instance.setPin,
        onReset: PinService.instance.resetPin,
      ),
    );
    if (!mounted) return;
    if (result == null) {
      Navigator.pop(context);
      return;
    }
    setState(() => _verifiedPin = result);
    unawaited(_load());
  }

  Future<ReportSummary?> _safeLoad(Future<ReportSummary?> Function() task) async {
    try {
      return await task();
    } catch (_) {
      return null;
    }
  }

  Future<ReportSummary?> _loadPrevious() {
    final days = _to.difference(_from).inDays + 1;
    final prevTo = _from.subtract(const Duration(days: 1));
    final prevFrom = prevTo.subtract(Duration(days: days - 1));
    return ReportService.instance.buildReport(from: prevFrom, to: prevTo);
  }

  Future<ReportSummary> _loadMonthToDate() {
    final now = DateTime.now();
    return ReportService.instance.buildReport(
      from: DateTime(now.year, now.month, 1),
      to: DateTime(now.year, now.month, now.day),
    );
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final current =
          await ReportService.instance.buildReport(from: _from, to: _to);
      final previous = await _safeLoad(_loadPrevious);
      final monthToDate = _isToToday ? await _safeLoad(_loadMonthToDate) : null;
      if (!mounted) return;
      setState(() {
        _summary = current;
        _previous = previous;
        _monthToDate = monthToDate;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat laporan: $e'),
          backgroundColor: AppTheme.dangerColor,
          duration: const Duration(seconds: 10),
        ),
      );
    }
  }

  void _applyPreset(ReportPreset preset) {
    final today = _todayStart();
    DateTime from;
    DateTime to;
    switch (preset) {
      case ReportPreset.today:
        from = today;
        to = today;
        break;
      case ReportPreset.yesterday:
        from = today.subtract(const Duration(days: 1));
        to = from;
        break;
      case ReportPreset.thisMonth:
        from = DateTime(today.year, today.month, 1);
        to = today;
        break;
      case ReportPreset.last7:
        from = today.subtract(const Duration(days: 6));
        to = today;
        break;
      case ReportPreset.last30:
        from = today.subtract(const Duration(days: 29));
        to = today;
        break;
      case ReportPreset.custom:
        return;
    }
    setState(() {
      _preset = preset;
      _from = from;
      _to = to;
      _showAnalysis = false;
    });
    unawaited(_load());
  }

  Future<void> _pickFrom() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    final newFrom = DateTime(picked.year, picked.month, picked.day);
    var newTo = _to;
    if (newFrom.isAfter(newTo)) newTo = newFrom;
    setState(() {
      _from = newFrom;
      _to = newTo;
      _preset = ReportPreset.custom;
      _showAnalysis = false;
    });
    await _load();
  }

  Future<void> _pickTo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _to,
      firstDate: _from,
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _to = DateTime(picked.year, picked.month, picked.day);
      _preset = ReportPreset.custom;
      _showAnalysis = false;
    });
    await _load();
  }

  Future<void> _openAIAnalysis() async {
    final summary = _summary;
    final pin = _verifiedPin;
    if (summary == null || pin == null || _aiLoading) return;
    setState(() => _aiLoading = true);
    try {
      final analysis = await AiReportService.instance.analyze(
        pin: pin,
        from: _from,
        to: _to,
        summary: summary,
      );
      if (!mounted) return;
      unawaited(showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _AiAnalysisSheet(
          analysis: analysis,
          from: _from,
          to: _to,
          transactionCount: summary.totalTransactions,
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg.isEmpty ? 'Gagal menganalisis laporan' : msg),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Widget _sectionToggle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Material(
      color: AppTheme.surfaceColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _showAnalysis = !_showAnalysis),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.primaryColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textLightColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                _showAnalysis ? Icons.expand_less : Icons.expand_more,
                color: AppTheme.textLightColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _contentWidgets() {
    if (_isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final summary = _summary;
    if (summary == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Text(
              'Belum ada data untuk periode ini.',
              style: TextStyle(color: AppTheme.textLightColor),
            ),
          ),
        ),
      ];
    }
    final hasChart =
        summary.dailySales.isNotEmpty || summary.hourlySales.isNotEmpty;
    final hasMenu = summary.topProducts.isNotEmpty;
    return [
      _ReportsHeader(summary: summary, previous: _previous),
      const SizedBox(height: 12),
      _ReportsFixedCost(
        summary: summary,
        monthToDate: _isToToday ? _monthToDate : null,
      ),
      const SizedBox(height: 12),
      _ReportsCashOut(summary: summary),
      const SizedBox(height: 12),
      _sectionToggle(
        icon: Icons.bar_chart,
        title: 'Grafik & menu',
        subtitle: hasChart || hasMenu
            ? 'Grafik penjualan, menu paling laku, dan untung per menu'
            : 'Belum ada penjualan untuk digambarkan',
      ),
      if (_showAnalysis) ...[
        const SizedBox(height: 12),
        if (hasChart) ...[
          _ReportsChart(
            dailySales: summary.dailySales,
            hourlySales: summary.hourlySales,
            from: _from,
            to: _to,
          ),
          const SizedBox(height: 12),
        ],
        _ReportsTopProducts(topProducts: summary.topProducts),
        if (hasMenu) const SizedBox(height: 12),
        _ReportsMarginTable(products: summary.topProducts),
      ],
      const SizedBox(height: 12),
      _ReportsProfitDetails(summary: summary),
      const SizedBox(height: 12),
      _ReportsLists(summary: summary),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_pinGateLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(title: const Text('Laporan')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_pinGateError != null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Kembali',
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Laporan'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off,
                    size: 48, color: AppTheme.dangerColor),
                const SizedBox(height: 16),
                Text(
                  _pinGateError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textColor),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _checkPinStatus,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_verifiedPin == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(title: const Text('Laporan')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Laporan'),
        actions: [
          if (_summary != null && !_isLoading)
            IconButton(
              icon: _aiLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              tooltip: 'Analisis AI',
              onPressed: _aiLoading ? null : _openAIAnalysis,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _load,
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ReportsFilterCard(
                    from: _from,
                    to: _to,
                    preset: _preset,
                    onPreset: _applyPreset,
                    onPickFrom: _pickFrom,
                    onPickTo: _pickTo,
                  ),
                  const SizedBox(height: 12),
                  ..._contentWidgets(),
                ],
              ),
            ),
          ),
          if (_aiLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.35),
                child: const Center(
                  child: Card(
                    elevation: 4,
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text(
                            'AI sedang menganalisis laporan...',
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.textColor),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}