part of '../pos_screen.dart';

class _PaymentDialog extends StatefulWidget {
  final OpenOrder order;
  final SupabaseService service;
  final Future<void> Function() onSuccess;
  final Map<int, int>? splitSelection;

  const _PaymentDialog({
    required this.order,
    required this.service,
    required this.onSuccess,
    this.splitSelection,
  });

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _controller = TextEditingController();
  final _formatter = NumberFormat.decimalPattern('id');
  bool _saving = false;
  bool _paid = false;
  int? _paidTransactionId;
  bool _printFailed = false;
  static const String _printFailedMessage =
      'Pembayaran sudah tersimpan, tetapi struk gagal dicetak. Periksa printer, lalu tekan CETAK ULANG.';
  String? _error;
  bool _printReceipt = true;
  String _paymentMethod = 'CASH';

  int _billDiscount = 0;
  String _discountType = 'nominal';
  int _discountValue = 0;

  bool _applyTax = false;
  double _taxRate = 0;

  AutoDiscountResult _auto = const AutoDiscountResult(discountTotal: 0, applied: []);
  bool _autoReady = false;

  @override
  void initState() {
    super.initState();
    _applyTax = TaxSettings.instance.isEnabled;
    _taxRate = TaxSettings.instance.currentRate;
    unawaited(_loadAutoDiscount());
  }

  Future<void> _loadAutoDiscount() async {
    final qty = <int, int>{};
    for (final item in widget.order.items) {
      final pid = item.productId;
      if (pid == null || item.qty <= 0) continue;
      qty[pid] = (qty[pid] ?? 0) + item.qty;
    }
    final res = await widget.service.computeAutoDiscount(
      qtyByProductId: qty,
      subtotal: widget.order.subtotal,
    );
    if (!mounted) return;
    setState(() {
      _auto = res;
      _autoReady = true;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _subtotal => widget.order.subtotal;
  int get _manualDiscountEffective {
    final cap = _subtotal - _auto.discountTotal;
    final raw = _billDiscount < cap ? _billDiscount : cap;
    return raw < 0 ? 0 : raw;
  }

  int get _dasarPajak => _subtotal - _auto.discountTotal - _manualDiscountEffective;
  int get _taxAmount => _applyTax && _taxRate > 0 ? (_dasarPajak * _taxRate / 100).round() : 0;
  int get _grandTotal => _dasarPajak + _taxAmount;

int get _cashReceived {
  if (_paymentMethod == 'QRIS') return _grandTotal;
  final clean = _controller.text.replaceAll('.', '').trim();
  return int.tryParse(clean) ?? 0;
}

int get _change {
  if (_paymentMethod == 'QRIS') return 0;
  return _cashReceived - _grandTotal;
}

bool get _canPay {
  if (!_autoReady) return false;
  if (_paymentMethod == 'QRIS') return true;
  return _cashReceived >= _grandTotal;
}

  void _setAmount(int amount) {
    setState(() {
      _controller.text = _formatter.format(amount);
    });
  }

  Future<void> _editDiscount() async {
    final result = await showDialog<DiscountResult>(
      context: context,
      builder: (_) => _DiscountDialog(
        subtotal: _subtotal,
        currentBillDiscount: _billDiscount,
        currentType: _discountType,
        currentValue: _discountValue,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _billDiscount = result.billDiscount;
        _discountType = result.discountType;
        _discountValue = result.discountValue;
      });
    }
  }

Future<bool> _printLastReceipt() async {
  try {
    final id = _paidTransactionId;
    if (id != null) {
      final tx = await widget.service.getLocalTransactionById(id);
      if (tx == null) return false;
      return await PrinterService.instance.printReceipt(tx);
    }
    final txs = await widget.service.getLocalTransactions(limit: 1);
    if (txs.isEmpty) return false;
    return await PrinterService.instance.printReceipt(txs.first);
  } catch (e) {
    debugPrint('Cetak struk gagal: $e');
    return false;
  }
}

Future<void> _reprint() async {
  setState(() {
    _saving = true;
    _error = null;
  });
  final printed = await _printLastReceipt();
  if (!mounted) return;
  if (printed) {
    await _finish();
    return;
  }
  setState(() {
    _saving = false;
    _error = _printFailedMessage;
  });
}

Future<void> _finish() async {
  if (!mounted) return;
  Navigator.of(context).pop();
  await widget.onSuccess();
}

Future<void> _pay() async {
  if (!_canPay || _saving || _paid) return;
  setState(() {
    _saving = true;
    _error = null;
  });
  try {
    if (_printReceipt) {
      final isConn = await PrinterService.instance.isConnected;
      if (!isConn) {
        final mac = AppSettings.instance.printerMac.value;
        if (mac != null && mac.isNotEmpty) {
          final success = await PrinterService.instance.connect(mac);
          if (!success) {
            throw Exception('Gagal terhubung ke printer Bluetooth. Pastikan printer menyala dan Bluetooth aktif.');
          }
        } else {
          throw Exception('Printer Bluetooth belum diatur di menu Pengaturan.');
        }
      }
    }

    if (widget.splitSelection != null) {
      _paidTransactionId = await widget.service.payPartialOpenOrder(
        orderKey: widget.order.orderKey,
        selections: widget.splitSelection!,
        cashReceived: _cashReceived,
        changeAmount: _change,
        billDiscount: _billDiscount,
        discountType: _discountType,
        discountValue: _discountValue,
        taxRate: _applyTax ? _taxRate : 0,
        paymentMethod: _paymentMethod,
        expectedTotal: _grandTotal,
      );
    } else {
      _paidTransactionId = await widget.service.payOpenOrder(
        orderKey: widget.order.orderKey,
        cashReceived: _cashReceived,
        changeAmount: _change,
        billDiscount: _billDiscount,
        discountType: _discountType,
        discountValue: _discountValue,
        taxRate: _applyTax ? _taxRate : 0,
        paymentMethod: _paymentMethod,
        expectedTotal: _grandTotal,
      );
    }

    _paid = true;
    final printed = !_printReceipt || await _printLastReceipt();
    if (!mounted) return;
    if (!printed) {
      setState(() {
        _saving = false;
        _printFailed = true;
        _error = _printFailedMessage;
      });
      return;
    }
    await _finish();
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isShort = Breakpoints.isShortHeight(context);
    final twoColumn = isShort && !Breakpoints.of(context).isCompact;
    final preferredWidth = twoColumn ? 640.0 : 440.0;
    final contentWidth = screenWidth < 528
        ? screenWidth - 88
        : (preferredWidth < screenWidth - 88 ? preferredWidth : screenWidth - 88);
    final gap = isShort ? 6.0 : 12.0;
    final sectionGap = isShort ? 8.0 : 16.0;
    final listHeight = isShort ? 110.0 : 130.0;
    final totalFont = isShort ? 18.0 : 20.0;
    final statusFont = isShort ? 16.0 : 20.0;
    final quickPadding = EdgeInsets.symmetric(horizontal: isShort ? 6 : 12, vertical: isShort ? 6 : 12);

    final leftChildren = <Widget>[
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.order.label, style: const TextStyle(color: AppTheme.textLightColor, fontSize: 12, fontWeight: FontWeight.w600)),
          Text('${widget.order.itemCount} item', style: const TextStyle(color: AppTheme.textLightColor, fontSize: 12)),
        ],
      ),
      SizedBox(height: gap),
      Container(
        constraints: BoxConstraints(maxHeight: listHeight),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.all(isShort ? 8 : 12),
          itemCount: widget.order.items.length,
          separatorBuilder: (_, __) => const Divider(height: 12, color: Color(0xFFE2E8F0)),
          itemBuilder: (context, i) {
            final item = widget.order.items[i];
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('${item.productName} x${item.qty}', style: const TextStyle(fontSize: 13, color: AppTheme.textColor), overflow: TextOverflow.ellipsis),
                ),
                Text('Rp ${_formatter.format(item.subtotal)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textColor)),
              ],
            );
          },
        ),
      ),
      SizedBox(height: sectionGap),
      _breakdownRow('Subtotal', 'Rp ${_formatter.format(_subtotal)}'),
      SizedBox(height: gap),
      for (final ad in _auto.applied) ...[
        _breakdownRow(ad.title, '−Rp ${_formatter.format(ad.amount)}'),
        SizedBox(height: gap),
      ],
      InkWell(
        onTap: _editDiscount,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(_manualDiscountEffective > 0 ? 'Diskon' : 'Tambah Diskon', style: TextStyle(fontSize: 12, color: _manualDiscountEffective > 0 ? AppTheme.dangerColor : AppTheme.primaryColor, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 4),
                  Icon(_manualDiscountEffective > 0 ? Icons.edit_outlined : Icons.add_circle_outline, size: 13, color: _manualDiscountEffective > 0 ? AppTheme.dangerColor : AppTheme.primaryColor),
                ],
              ),
              Text(_manualDiscountEffective > 0 ? '−Rp ${_formatter.format(_manualDiscountEffective)}' : 'Rp 0', style: TextStyle(fontSize: _manualDiscountEffective > 0 ? 13 : 12, fontWeight: FontWeight.w600, color: _manualDiscountEffective > 0 ? AppTheme.dangerColor : AppTheme.textLightColor)),
            ],
          ),
        ),
      ),
      if (_applyTax && _taxRate > 0) ...[
        SizedBox(height: gap),
        _breakdownRow('PPN ${_taxRate == _taxRate.roundToDouble() ? _taxRate.toInt() : _taxRate}%', 'Rp ${_formatter.format(_taxAmount)}'),
      ],
      Divider(height: isShort ? 10 : 16, color: const Color(0xFFE2E8F0)),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Total', style: TextStyle(color: AppTheme.textLightColor, fontSize: 12, fontWeight: FontWeight.w600)),
          Text('Rp ${_formatter.format(_grandTotal)}', style: TextStyle(fontSize: totalFont, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
        ],
      ),
    ];

    final rightChildren = <Widget>[
      const Text('Metode Pembayaran', style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
      SizedBox(height: gap),
      Row(
        children: [
          Expanded(
            child: ChoiceChip(
              label: const Center(child: Text('Tunai')),
              selected: _paymentMethod == 'CASH',
              onSelected: (val) {
                if (val) setState(() => _paymentMethod = 'CASH');
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ChoiceChip(
              label: const Center(child: Text('QRIS')),
              selected: _paymentMethod == 'QRIS',
              onSelected: (val) {
                if (val) setState(() => _paymentMethod = 'QRIS');
              },
            ),
          ),
        ],
      ),
      if (_paymentMethod == 'CASH') ...[
        SizedBox(height: sectionGap),
        const Text('Uang Diterima', style: TextStyle(fontSize: 12, color: AppTheme.textLightColor)),
        SizedBox(height: gap),
        TextField(
          controller: _controller,
          keyboardType: TextInputType.number,
          inputFormatters: [ThousandFormatter()],
          decoration: const InputDecoration(prefixText: 'Rp '),
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: gap),
        Row(
          children: [
            Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(padding: quickPadding), onPressed: () => _setAmount(_grandTotal), child: const Text('UANG PAS'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(padding: quickPadding), onPressed: () => _setAmount(50000), child: const Text('50.000'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(padding: quickPadding), onPressed: () => _setAmount(100000), child: const Text('100.000'))),
          ],
        ),
      ],
      SizedBox(height: sectionGap),
      Container(
        padding: EdgeInsets.all(isShort ? 8 : 12),
        decoration: BoxDecoration(
          color: _canPay ? Colors.green.shade50 : AppTheme.dangerColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _canPay ? Colors.green.shade300 : AppTheme.dangerColor.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _paymentMethod == 'QRIS' ? 'Status' : (_canPay ? 'Kembalian' : 'Kurang'),
              style: TextStyle(color: _canPay ? Colors.green.shade900 : AppTheme.dangerColor, fontWeight: FontWeight.w600),
            ),
            Text(
              _paymentMethod == 'QRIS' ? 'LUNAS' : 'Rp ${_formatter.format(_canPay ? _change : -_change)}',
              style: TextStyle(fontSize: statusFont, fontWeight: FontWeight.bold, color: _canPay ? Colors.green.shade900 : AppTheme.dangerColor),
            ),
          ],
        ),
      ),
      SizedBox(height: gap),
      CheckboxListTile(
        value: _printReceipt,
        onChanged: (val) => setState(() => _printReceipt = val ?? true),
        title: const Text('Cetak Struk Bluetooth', style: TextStyle(fontSize: 12)),
        dense: true,
        contentPadding: EdgeInsets.zero,
        activeColor: AppTheme.primaryColor,
      ),
      if (_error != null) ...[
        SizedBox(height: gap),
        Text(_error!, style: const TextStyle(color: AppTheme.dangerColor, fontSize: 12)),
      ],
    ];

    final body = twoColumn
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: leftChildren,
                ),
              ),
              SizedBox(width: sectionGap * 2),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rightChildren,
                ),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...leftChildren,
              SizedBox(height: sectionGap),
              ...rightChildren,
            ],
          );

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      insetPadding: EdgeInsets.symmetric(horizontal: 40, vertical: isShort ? 12 : 24),
      titlePadding: EdgeInsets.fromLTRB(24, isShort ? 12 : 24, 24, isShort ? 4 : 16),
      contentPadding: EdgeInsets.fromLTRB(24, isShort ? 8 : 16, 24, isShort ? 8 : 16),
      actionsPadding: EdgeInsets.fromLTRB(8, 0, 8, isShort ? 4 : 8),
      title: Text(widget.splitSelection != null
          ? 'Pembayaran Split'
          : 'Pembayaran'),
      content: SizedBox(
        width: contentWidth,
        child: SingleChildScrollView(
          child: body,
        ),
      ),
      actions: [
        if (!_paid)
          TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('BATAL')),
        if (_printFailed)
          TextButton(onPressed: _saving ? null : _reprint, child: const Text('CETAK ULANG')),
        ElevatedButton(
          onPressed: _paid ? (_saving ? null : _finish) : (_canPay && !_saving ? _pay : null),
          child: _saving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text(_paid ? 'SELESAI' : 'BAYAR'),
        ),
      ],
    );
  }

  Widget _breakdownRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textLightColor, fontSize: 12)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textColor)),
      ],
    );
  }
}