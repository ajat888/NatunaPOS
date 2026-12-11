part of '../settings_screen.dart';

class _MenuGroup {
  final String name;
  final List<Product> items;

  const _MenuGroup({required this.name, required this.items});
}

class _AutoDiscountFormPage extends StatefulWidget {
  final AutoDiscount? existing;

  const _AutoDiscountFormPage({this.existing});

  @override
  State<_AutoDiscountFormPage> createState() => _AutoDiscountFormPageState();
}

class _AutoDiscountFormPageState extends State<_AutoDiscountFormPage> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final Set<int> _selected = {};
  List<_MenuGroup> _groups = [];
  DateTime? _validUntil;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _titleController.text = ex.title;
      _amountController.text = _formatThousands(ex.amount);
      _validUntil = DateTime.tryParse(ex.validUntil);
      _selected.addAll(ex.productIds);
    }
    unawaited(_loadMenu());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadMenu() async {
    final service = SupabaseService();
    final products = await service.getLocalProducts();
    final categories = await service.getLocalCategories();
    final inactive = await service.getLocalInactiveCategories();
    final categoryNames = {
      for (final c in [...categories, ...inactive]) c.id: c.name,
    };

    final byCategory = <int?, List<Product>>{};
    for (final p in products) {
      byCategory.putIfAbsent(p.categoryId, () => []).add(p);
    }

    final groups = <_MenuGroup>[];
    for (final entry in byCategory.entries) {
      final name = entry.key == null
          ? 'Tanpa Kategori'
          : (categoryNames[entry.key] ?? 'Lainnya');
      final items = [...entry.value]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      groups.add(_MenuGroup(name: name, items: items));
    }
    groups.sort((a, b) {
      if (a.name == 'Tanpa Kategori') return 1;
      if (b.name == 'Tanpa Kategori') return -1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    if (!mounted) return;
    setState(() => _groups = groups);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _validUntil ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() {
        _validUntil = picked;
        _error = null;
      });
    }
  }

  String _formatDisplayDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  String _formatThousands(int value) {
    final digits = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount =
        int.tryParse(_amountController.text.replaceAll('.', '').trim()) ?? 0;
    if (_validUntil == null) {
      setState(() => _error = 'Pilih tanggal berakhir');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final service = SupabaseService();
      if (_isEdit) {
        await service.updateAutoDiscount(
          id: widget.existing!.id,
          title: _titleController.text,
          validUntil: _validUntil!,
          amount: amount,
          productIds: _selected.toList(),
        );
      } else {
        await service.createAutoDiscount(
          title: _titleController.text,
          validUntil: _validUntil!,
          amount: amount,
          productIds: _selected.toList(),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _toggle(Product p, bool? val) {
    setState(() {
      if (val == true) {
        _selected.add(p.id);
      } else {
        _selected.remove(p.id);
      }
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasMenu = _groups.any((g) => g.items.isNotEmpty);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: Text(_isEdit ? 'Edit Diskon' : 'Tambah Diskon')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  hintText: 'mis. Jumat Berkah',
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Berlaku sampai'),
                  child: Text(
                    _validUntil == null
                        ? 'Pilih tanggal'
                        : _formatDisplayDate(_validUntil!),
                    style: const TextStyle(fontSize: 14, color: AppTheme.textColor),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih menu (semua harus ada di pesanan)',
                style: TextStyle(fontSize: 12, color: AppTheme.textLightColor),
              ),
              const SizedBox(height: 4),
              if (!hasMenu)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Belum ada menu.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textLightColor),
                  ),
                ),
              for (final group in _groups) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Text(
                    group.name.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                for (final p in group.items)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppTheme.primaryColor,
                    value: _selected.contains(p.id),
                    title: Text(p.name, style: const TextStyle(fontSize: 14)),
                    onChanged: (val) => _toggle(p, val),
                  ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Potongan',
                  prefixText: 'Rp ',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: AppTheme.dangerColor, fontSize: 12),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('SIMPAN'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
