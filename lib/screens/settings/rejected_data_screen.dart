import 'package:flutter/material.dart';
import '../../core/local_db.dart';
import '../../core/local_db/local_db_rejections.dart';
import '../../core/theme.dart';

/// Daftar data yang ditolak server. Data tetap ada di HP ini; tombol
/// "Kirim ulang" mengembalikannya ke antrean sinkron.
class RejectedDataScreen extends StatefulWidget {
  const RejectedDataScreen({super.key});

  @override
  State<RejectedDataScreen> createState() => _RejectedDataScreenState();
}

class _RejectedDataScreenState extends State<RejectedDataScreen> {
  List<RejectedRow>? _rows;
  final Set<String> _busyKeys = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await LocalDb.instance.listRejectedRows();
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  String _key(RejectedRow r) => '${r.table}:${r.id}';

  Future<void> _resend(RejectedRow row) async {
    setState(() {
      _busyKeys.add(_key(row));
    });
    try {
      await LocalDb.instance.resetRejectedRow(row.table, row.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dikirim ulang ke antrean sinkron.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyKeys.remove(_key(row));
        });
      }
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Data Ditolak Server'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textColor,
        elevation: 0,
      ),
      body: rows == null
          ? const Center(child: CircularProgressIndicator())
          : rows.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Tidak ada data yang ditolak server.',
                        style: TextStyle(color: AppTheme.textLightColor)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    final busy = _busyKeys.contains(_key(row));
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.label,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textColor)),
                          const SizedBox(height: 2),
                          Text(
                            '${kRejectedTableLabels[row.table] ?? row.table}'
                            '${row.at != null ? ' • ${_fmtDate(row.at!)}' : ''}',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textLightColor),
                          ),
                          if (row.reason != null && row.reason!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text('Alasan: ${row.reason}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.dangerColor)),
                          ],
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: busy ? null : () => _resend(row),
                              icon: const Icon(Icons.replay, size: 18),
                              label: const Text('Kirim ulang'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
