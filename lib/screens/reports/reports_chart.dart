part of '../reports_screen.dart';

class _ChartBucket {
  final String label;
  final String caption;
  final int value;

  const _ChartBucket({
    required this.label,
    required this.caption,
    required this.value,
  });
}

class _ReportsChart extends StatefulWidget {
  final List<Map<String, dynamic>> dailySales;
  final List<Map<String, dynamic>> hourlySales;
  final DateTime from;
  final DateTime to;

  const _ReportsChart({
    required this.dailySales,
    required this.hourlySales,
    required this.from,
    required this.to,
  });

  @override
  State<_ReportsChart> createState() => _ReportsChartState();
}

class _ReportsChartState extends State<_ReportsChart> {
  int? _selected;

  bool get _singleDay =>
      widget.from.year == widget.to.year &&
      widget.from.month == widget.to.month &&
      widget.from.day == widget.to.day;

  int get _days => widget.to.difference(widget.from).inDays + 1;

  bool get _weekly => !_singleDay && _days > 31;

  String get _unitLabel {
    if (_singleDay) return 'per jam';
    if (_weekly) return 'per minggu';
    return 'per hari';
  }

  @override
  void didUpdateWidget(covariant _ReportsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.from != widget.from || oldWidget.to != widget.to) {
      _selected = null;
    }
  }

  Map<String, int> get _dailyMap => {
        for (final row in widget.dailySales)
          (row['date'] as String? ?? ''): (row['sales'] as num?)?.toInt() ?? 0,
      };

  List<_ChartBucket> _buckets() {
    if (_singleDay) {
      final hourly = <String, int>{
        for (final row in widget.hourlySales)
          (row['hour'] as String? ?? '00'):
              (row['sales'] as num?)?.toInt() ?? 0,
      };
      return [
        for (var hour = 0; hour < 24; hour++)
          _ChartBucket(
            label: hour.toString().padLeft(2, '0'),
            caption: 'Jam ${hour.toString().padLeft(2, '0')}:00',
            value: hourly[hour.toString().padLeft(2, '0')] ?? 0,
          ),
      ];
    }

    final salesByDay = _dailyMap;
    final buckets = <_ChartBucket>[];
    final end = DateTime(widget.to.year, widget.to.month, widget.to.day);
    var cursor = DateTime(widget.from.year, widget.from.month, widget.from.day);

    if (!_weekly) {
      while (!cursor.isAfter(end)) {
        final key = DateFormat('yyyy-MM-dd').format(cursor);
        buckets.add(_ChartBucket(
          label: DateFormat('d/M').format(cursor),
          caption: 'Tanggal ${DateFormat('d MMM').format(cursor)}',
          value: salesByDay[key] ?? 0,
        ));
        cursor = cursor.add(const Duration(days: 1));
      }
      return buckets;
    }

    while (!cursor.isAfter(end)) {
      final weekStart = cursor;
      var day = cursor;
      var total = 0;
      for (var i = 0; i < 7; i++) {
        if (day.isAfter(end)) break;
        total += salesByDay[DateFormat('yyyy-MM-dd').format(day)] ?? 0;
        day = day.add(const Duration(days: 1));
      }
      final weekEnd = day.subtract(const Duration(days: 1));
      buckets.add(_ChartBucket(
        label: DateFormat('d/M').format(weekStart),
        caption:
            '${DateFormat('d/M').format(weekStart)}–${DateFormat('d/M').format(weekEnd)}',
        value: total,
      ));
      cursor = day;
    }
    return buckets;
  }

  double _barHeight(int value, int top) {
    if (value <= 0) return 3;
    final height = value / top * 100;
    return height < 3 ? 3 : height;
  }

  @override
  Widget build(BuildContext context) {
    final buckets = _buckets();
    if (buckets.isEmpty) return const SizedBox.shrink();

    var total = 0;
    var maxValue = 0;
    var peakIndex = 0;
    for (var i = 0; i < buckets.length; i++) {
      total += buckets[i].value;
      if (buckets[i].value > maxValue) {
        maxValue = buckets[i].value;
        peakIndex = i;
      }
    }
    final top = maxValue <= 0 ? 1 : maxValue;
    final selected =
        _selected != null && _selected! >= 0 && _selected! < buckets.length
            ? _selected
            : null;
    final readout = selected == null
        ? 'Puncak: ${buckets[peakIndex].caption} · ${_rp(buckets[peakIndex].value)}'
        : '${buckets[selected].caption} · ${_rp(buckets[selected].value)}';
    final labelStep = (buckets.length / 8).ceil();
    final showLegendNote = _weekly;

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
          Row(
            children: [
              Icon(
                _singleDay ? Icons.access_time : Icons.bar_chart,
                color: AppTheme.primaryColor,
                size: 18,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Grafik Penjualan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _unitLabel,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total ${_rp(total)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
              Text(
                'Tertinggi ${_rp(maxValue)}',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textLightColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            readout,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 46,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_rpRingkas(top),
                          style: const TextStyle(
                              fontSize: 9, color: AppTheme.textLightColor)),
                      Text(_rpRingkas(top ~/ 2),
                          style: const TextStyle(
                              fontSize: 9, color: AppTheme.textLightColor)),
                      const Text('0',
                          style: TextStyle(
                              fontSize: 9, color: AppTheme.textLightColor)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < buckets.length; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(
                              () => _selected = selected == i ? null : i,
                            ),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 1),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    height: _barHeight(buckets[i].value, top),
                                    decoration: BoxDecoration(
                                      color: buckets[i].value <= 0
                                          ? const Color(0xFFE2E8F0)
                                          : selected == i
                                              ? Colors.orange.shade800
                                              : AppTheme.primaryColor
                                                  .withOpacity(0.45),
                                      borderRadius:
                                          const BorderRadius.vertical(
                                              top: Radius.circular(2)),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 12,
                                    child: (i % labelStep == 0 ||
                                            i == buckets.length - 1)
                                        ? Text(
                                            buckets[i].label,
                                            style: const TextStyle(
                                              fontSize: 8,
                                              color:
                                                  AppTheme.textLightColor,
                                            ),
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            showLegendNote
                ? 'Rentang panjang ditampilkan per minggu supaya semua hari '
                    'tetap terwakili. Ketuk batang untuk melihat nominalnya.'
                : 'Ketuk batang untuk melihat nominalnya.',
            style: const TextStyle(
              fontSize: 10,
              color: AppTheme.textLightColor,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}