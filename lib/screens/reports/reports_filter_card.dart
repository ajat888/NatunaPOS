part of '../reports_screen.dart';

class _ReportsFilterCard extends StatelessWidget {
  final DateTime from;
  final DateTime to;
  final ReportPreset preset;
  final void Function(ReportPreset) onPreset;
  final VoidCallback onPickRange;

  const _ReportsFilterCard({
    required this.from,
    required this.to,
    required this.preset,
    required this.onPreset,
    required this.onPickRange,
  });

  String _fmt(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('Hari ini', ReportPreset.today),
              _chip('Kemarin', ReportPreset.yesterday),
              _chip('Bulan ini', ReportPreset.thisMonth),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onPickRange,
            icon: const Icon(Icons.date_range, size: 16),
            label: Text(
              '${_fmt(from)} — ${_fmt(to)}',
              style: const TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, ReportPreset p) {
    final selected = preset == p;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onPreset(p),
    );
  }
}