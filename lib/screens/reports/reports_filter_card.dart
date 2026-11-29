part of '../reports_screen.dart';

class _ReportsFilterCard extends StatelessWidget {
  final DateTime from;
  final DateTime to;
  final ReportPreset preset;
  final void Function(ReportPreset) onPreset;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;

  const _ReportsFilterCard({
    required this.from,
    required this.to,
    required this.preset,
    required this.onPreset,
    required this.onPickFrom,
    required this.onPickTo,
  });

  String _fmt(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

  int get _days => to.difference(from).inDays + 1;

  @override
  Widget build(BuildContext context) {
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
              const Icon(Icons.date_range,
                  size: 18, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_fmt(from)} — ${_fmt(to)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
              Text(
                '$_days hari',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textLightColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Semua angka di halaman ini memakai rentang tanggal tersebut.',
            style: TextStyle(fontSize: 11, color: AppTheme.textLightColor),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('Hari Ini', ReportPreset.today),
              _chip('Kemarin', ReportPreset.yesterday),
              _chip('Bulan Ini', ReportPreset.thisMonth),
              _chip('7 Hari', ReportPreset.last7),
              _chip('30 Hari', ReportPreset.last30),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dari',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textLightColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    _dateButton(_fmt(from), onPickFrom),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sampai',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textLightColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    _dateButton(_fmt(to), onPickTo),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateButton(String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today, size: 14),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12),
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      ),
    );
  }

  Widget _chip(String label, ReportPreset value) {
    return ChoiceChip(
      label: Text(label),
      selected: preset == value,
      onSelected: (_) => onPreset(value),
    );
  }
}