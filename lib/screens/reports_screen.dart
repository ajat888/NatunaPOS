// lib/screens/reports_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/auto_discount_math.dart';
import '../core/fixed_cost_math.dart';
import '../core/fixed_cost_settings.dart';
import '../core/theme.dart';
import '../models/transaction.dart';
import '../models/expense.dart';
import '../services/break_even_math.dart';
import '../services/report_service.dart';
import '../services/ai_report_service.dart';

part 'reports/reports_filter_card.dart';
part 'reports/reports_summary_cards.dart';
part 'reports/reports_details_card.dart';
part 'reports/reports_target_rows.dart';
part 'reports/reports_row.dart';
part 'reports/reports_lists.dart';
part 'reports/reports_ai_view.dart';
part 'reports/reports_top_products.dart';
part 'reports/reports_margin_table.dart';

enum ReportPreset { today, yesterday, thisMonth, custom }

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
  bool _isLoading = true;

  bool _aiLoading = false;

  static DateTime _todayStart() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final s = await ReportService.instance.buildReport(from: _from, to: _to);
      if (!mounted) return;
      setState(() {
        _summary = s;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat laporan'),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  void _applyPreset(ReportPreset p) {
    final today = _todayStart();
    DateTime from;
    DateTime to;
    switch (p) {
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
      case ReportPreset.custom:
        return;
    }
    setState(() {
      _preset = p;
      _from = from;
      _to = to;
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
    });
    await _load();
  }

Future<void> _openAIAnalysis() async {
  final summary = _summary;
  if (summary == null || _aiLoading) return;
  setState(() => _aiLoading = true);
  try {
    final analysis = await AiReportService.instance.analyze(
      from: _from,
      to: _to,
      summary: summary,
    );
    if (!mounted) return;
    
    // Tampilkan BottomSheet sebagai ganti Navigator.push
    unawaited(showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AiAnalysisSheet(
        analysis: analysis,
        from: _from,
        to: _to,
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
                  const SizedBox(height: 16),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_summary == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text(
                          'Tidak ada data.',
                          style: TextStyle(color: AppTheme.textLightColor),
                        ),
                      ),
                    )
                  else ...[
                        _ReportsSummaryCards(
                          summary: _summary!,
                        ),
                    const SizedBox(height: 16),
                    _ReportsDetailsCard(
                      summary: _summary!,
                      isMonthlyPeriod: _preset == ReportPreset.thisMonth,
                    ),
                    const SizedBox(height: 16),
                    _ReportsTopProducts(topProducts: _summary!.topProducts),
                    const SizedBox(height: 16),
                    _ReportsMarginTable(products: _summary!.topProducts),
                    const SizedBox(height: 16),
                    _ReportsLists(summary: _summary!),
                  ],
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
                      padding: EdgeInsets.symmetric(
                          horizontal: 24, vertical: 20),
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