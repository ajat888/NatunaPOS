part of '../settings_screen.dart';

class _AutoDiscountFormPage extends StatefulWidget {
  const _AutoDiscountFormPage();

  @override
  State<_AutoDiscountFormPage> createState() => _AutoDiscountFormPageState();
}

class _AutoDiscountFormPageState extends State<_AutoDiscountFormPage> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final Set<int> _selected = {};
  List<Product> _products = [];
  DateTime? _validUntil;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProducts());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final list = await SupabaseService().getLocalProducts();
    if (!mounted) return;
    setState(() => _products = list);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _validUntil ?? today,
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
      await SupabaseService().createAutoDiscount(
        title: _titleController.text,
        validUntil: _validUntil!,
        amount: amount,
        productIds: _selected.toList(),
      );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Tambah Diskon')),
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
              if (_products.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Belum ada menu.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textLightColor),
                  ),
                ),
              for (final p in _products)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppTheme.primaryColor,
                  value: _selected.contains(p.id),
                  title: Text(p.name, style: const TextStyle(fontSize: 14)),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selected.add(p.id);
                      } else {
                        _selected.remove(p.id);
                      }
                      _error = null;
                    });
                  },
                ),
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
