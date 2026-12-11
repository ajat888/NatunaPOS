part of '../settings_screen.dart';

class _AutoDiscountSection extends StatefulWidget {
  const _AutoDiscountSection();

  @override
  State<_AutoDiscountSection> createState() => _AutoDiscountSectionState();
}

class _AutoDiscountSectionState extends State<_AutoDiscountSection> {
  List<AutoDiscount> _items = [];
  Map<int, String> _productNames = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  Future<void> _reload() async {
    final service = SupabaseService();
    final all = await service.getLocalAutoDiscounts();
    final products = await service.getLocalProducts();
    final today = DateTime.now();
    if (!mounted) return;
    setState(() {
      _items = all.where((r) => r.isActiveOn(today)).toList();
      _productNames = {for (final p in products) p.id: p.name};
      _loading = false;
    });
  }

  Future<void> _openForm({AutoDiscount? existing}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AutoDiscountFormPage(existing: existing),
      ),
    );
    if (saved == true) await _reload();
  }

  Future<void> _confirmDelete(AutoDiscount ad) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Hapus Diskon'),
        content: Text(
          'Hapus diskon "${ad.title}"? Transaksi yang sudah dibayar tidak berubah.',
          style: const TextStyle(fontSize: 13, color: AppTheme.textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await SupabaseService().deleteAutoDiscount(ad.id);
    await _reload();
  }

  String _formatDate(String yyyyMmDd) {
    final parts = yyyyMmDd.split('-');
    if (parts.length != 3) return yyyyMmDd;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String _formatRupiah(int value) {
    final digits = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ElevatedButton.icon(
          onPressed: _openForm,
          icon: const Icon(Icons.add),
          label: const Text('Tambah Diskon'),
        ),
        const SizedBox(height: 16),
        if (_items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Belum ada diskon otomatis yang aktif.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textLightColor),
            ),
          ),
        for (final ad in _items) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ad.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Berlaku s/d ${_formatDate(ad.validUntil)} · Rp ${_formatRupiah(ad.amount)}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textLightColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ad.productIds
                            .map((id) => _productNames[id] ?? '(menu dihapus)')
                            .join(' + '),
                        style: const TextStyle(fontSize: 12, color: AppTheme.textColor),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: AppTheme.primaryColor),
                  tooltip: 'Edit',
                  onPressed: () => _openForm(existing: ad),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppTheme.dangerColor),
                  tooltip: 'Hapus',
                  onPressed: () => _confirmDelete(ad),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
