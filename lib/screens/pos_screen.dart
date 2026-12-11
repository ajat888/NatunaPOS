import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';
import '../services/printer_service.dart';
import '../services/app_settings.dart';
import '../services/auto_sync_scheduler.dart';
import '../models/product.dart';
import '../models/category.dart';
import '../models/open_order.dart';
import '../core/local_db.dart';
import '../core/theme.dart';
import '../core/breakpoints.dart';
import '../core/tax_settings.dart';
import '../core/auto_discount_math.dart';
import '../widgets/common/main_menu_scope.dart';
import '../widgets/common/thousand_formatter.dart';

part 'pos/pos_table_view.dart';
part 'pos/pos_menu_picker.dart';
part 'pos/pos_order_detail.dart';
part 'pos/pos_payment_dialog.dart';
part 'pos/pos_save_dialog.dart';
part 'pos/pos_discount_dialog.dart';
part 'pos/pos_split_view.dart';
part 'pos/pos_void_open_order_dialog.dart';
part 'pos/pos_view.dart'; // <-- Disesuaikan dengan nama file buatanmu

enum PosView { tables, menu, orderDetail, split }

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => PosScreenState();
}

class PosScreenState extends State<PosScreen> {
  final _service = SupabaseService();
  final _localDb = LocalDb.instance;

  PosView _view = PosView.tables;
  PosView _afterMenuView = PosView.tables;
  String? _activeOrderKey;
  String? _activeOrderType;
  int? _activeTableNumber;

  List<Product> _products = [];
  List<Category> _categories = [];
  List<OpenOrder> _openOrders = [];
  final Map<int, int> _cart = {};
  int? _filterCategoryId;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(reloadData(showLoading: true));
  }

  Future<void> reloadData({bool showLoading = false}) async {
    if (mounted) {
      setState(() {
        if (showLoading) _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final products = await _localDb.getProducts();
      final categories = await _localDb.getCategories();
      final order = AppSettings.instance.posCategoryOrder.value;
      if (order.isNotEmpty) {
        categories.sort((a, b) {
          final idxA = order.indexOf(a.id);
          final idxB = order.indexOf(b.id);
          if (idxA == -1 && idxB == -1) return a.id.compareTo(b.id);
          if (idxA == -1) return 1;
          if (idxB == -1) return -1;
          return idxA.compareTo(idxB);
        });
      }
      final openOrders = await _localDb.getOpenOrders();
      
      if (!mounted) return;
      setState(() {
        _products = products;
        _categories = categories;
        _openOrders = openOrders;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat data lokal.';
      });
    }
  }

  Future<void> _reloadOpenOrders() async {
    final o = await _localDb.getOpenOrders();
    if (!mounted) return;
    setState(() => _openOrders = o);
  }

  OpenOrder? _findOrder(String key) {
    for (final o in _openOrders) {
      if (o.orderKey == key) return o;
    }
    return null;
  }

  Product? _findProduct(int id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  int? _getDefaultCategoryId() {
    for (final c in _categories) {
      if (_products.any((p) => p.categoryId == c.id)) {
        return c.id;
      }
    }
    if (_products.any((p) => p.categoryId == null)) {
      return -1;
    }
    return null;
  }

  void _updateFilterCategoryId(int? id) {
  setState(() {
    _filterCategoryId = id;
  });
}

void _openEmptyTable(int tableNumber) {
    setState(() {
      _afterMenuView = PosView.tables;
      _view = PosView.menu;
      _activeOrderKey = 'M-${tableNumber.toString().padLeft(2, '0')}';
      _activeOrderType = 'dine_in';
      _activeTableNumber = tableNumber;
      _cart.clear();
      _filterCategoryId = _getDefaultCategoryId();
    });
  }

  Future<void> _openTakeAway() async {
    final key = await _localDb.nextTakeAwayKey();
    if (!mounted) return;
    setState(() {
      _afterMenuView = PosView.tables;
      _view = PosView.menu;
      _activeOrderKey = key;
      _activeOrderType = 'take_away';
      _activeTableNumber = null;
      _cart.clear();
      _filterCategoryId = _getDefaultCategoryId();
    });
  }

  void _openOrderDetail(OpenOrder order) {
    setState(() {
      _view = PosView.orderDetail;
      _activeOrderKey = order.orderKey;
      _activeOrderType = order.orderType;
      _activeTableNumber = order.tableNumber;
    });
  }

  void _startAddToExisting() {
    setState(() {
      _afterMenuView = PosView.orderDetail;
      _cart.clear();
      _filterCategoryId = _getDefaultCategoryId();
      _view = PosView.menu;
    });
  }

  void _backToTables() {
    setState(() {
      _view = PosView.tables;
      _activeOrderKey = null;
      _activeOrderType = null;
      _activeTableNumber = null;
      _cart.clear();
    });
  }

  void _openSplitView() {
    setState(() => _view = PosView.split);
  }

  void _addToCart(Product product) {
    setState(() => _cart[product.id] = (_cart[product.id] ?? 0) + 1);
  }

  void _removeFromCart(Product product) {
    setState(() {
      final qty = _cart[product.id] ?? 0;
      if (qty <= 1) {
        _cart.remove(product.id);
      } else {
        _cart[product.id] = qty - 1;
      }
    });
  }

  int get _cartTotal {
    int t = 0;
    _cart.forEach((id, qty) {
      final p = _findProduct(id);
      if (p != null) t += p.price * qty;
    });
    return t;
  }

  int get _cartItemCount {
    int t = 0;
    _cart.forEach((id, qty) {
      if (_findProduct(id) != null) t += qty;
    });
    return t;
  }

  Future<void> _promptSaveOrder() async {
    if (_cart.isEmpty) return;
    final target = _activeOrderType == 'take_away'
        ? '$_activeOrderKey'
        : 'Meja $_activeTableNumber';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _SaveOrderDialog(
        cart: _cart,
        products: _products,
        targetLabel: target,
        total: _cartTotal,
        itemCount: _cartItemCount,
      ),
    );

    if (confirmed != true) return;

    try {
      await _saveOrder();
    } catch (e) {
      debugPrint('Save order failed: $e');
      if (!mounted) return;
      final msg = e.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan pesanan: $msg'),
          backgroundColor: AppTheme.dangerColor,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'COBA LAGI',
            textColor: Colors.white,
            onPressed: _promptSaveOrder,
          ),
        ),
      );
    }
  }

  Future<void> _saveOrder() async {
    if (_cart.isEmpty || _activeOrderKey == null) return;
    final lines = <OpenOrderLine>[];
    _cart.forEach((id, qty) {
      final p = _findProduct(id);
      if (p == null) return;
      lines.add(OpenOrderLine(
        productId: p.id,
        productName: p.name,
        price: p.price,
        hpp: p.hpp,
        qty: qty,
      ));
    });
    if (lines.isEmpty) return;

    final dbExisting = await _localDb.getOpenOrder(_activeOrderKey!);
    final existing = dbExisting ?? _findOrder(_activeOrderKey!);
    if (existing == null) {
      await _localDb.createOpenOrder(
        orderKey: _activeOrderKey!,
        orderType: _activeOrderType!,
        tableNumber: _activeTableNumber,
        lines: lines,
      );
    } else {
      await _localDb.appendToOpenOrder(
        orderKey: _activeOrderKey!,
        lines: lines,
      );
    }

    _cart.clear();

    await _reloadOpenOrders();
    if (!mounted) return;
    if (_afterMenuView == PosView.orderDetail) {
      final o = _findOrder(_activeOrderKey!);
      if (o != null) {
        _openOrderDetail(o);
        return;
      }
    }
    _backToTables();
  }

  void _handleReorderCategories(int oldIndex, int newIndex) {
    final availableCategories = _categories.where((c) {
      return _products.any((p) => p.categoryId == c.id);
    }).toList();
    final hasUncategorized = _products.any((p) => p.categoryId == null);

    final List<int> currentIds = availableCategories.map((c) => c.id).toList();
    if (hasUncategorized) currentIds.add(-1);

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    if (oldIndex < 0 || oldIndex >= currentIds.length) return;
    if (newIndex < 0 || newIndex >= currentIds.length) return;

    final movedId = currentIds.removeAt(oldIndex);
    currentIds.insert(newIndex, movedId);

    final Map<int, Category> categoryMap = {
      for (var c in _categories) c.id: c,
    };

    final List<Category> newCategories = [];
    for (final id in currentIds) {
      if (id != -1 && categoryMap.containsKey(id)) {
        newCategories.add(categoryMap.remove(id)!);
      }
    }
    newCategories.addAll(categoryMap.values);

    setState(() {
      _categories = newCategories;
    });

    AppSettings.instance.savePosCategoryOrder(currentIds);
  }

  Future<void> _handlePaySuccess(String orderKey) async {
    await _reloadOpenOrders();
    AutoSyncScheduler.instance.scheduleSync();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Pembayaran berhasil'),
      backgroundColor: Colors.green,
    ));
    if (_view == PosView.split) {
      final refreshed = _findOrder(orderKey);
      if (refreshed != null) {
        _openOrderDetail(refreshed);
        return;
      }
    }
    _backToTables();
  }

  void _showPaymentFor(OpenOrder order) {
    unawaited(showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaymentDialog(
        order: order,
        service: _service,
        onSuccess: () => _handlePaySuccess(order.orderKey),
      ),
    ));
  }

  Future<void> _handleSplitPay(Map<int, int> selection) async {
    final realOrder = _findOrder(_activeOrderKey ?? '');
    if (realOrder == null) return;

    final itemsById = {for (final i in realOrder.items) i.id: i};
    final virtualItems = <OpenOrderItem>[];
    for (final entry in selection.entries) {
      final item = itemsById[entry.key];
      if (item == null || entry.value <= 0) continue;
      virtualItems.add(OpenOrderItem(
        id: item.id,
        orderKey: item.orderKey,
        productId: item.productId,
        productName: item.productName,
        price: item.price,
        hpp: item.hpp,
        qty: entry.value,
      ));
    }
    if (virtualItems.isEmpty) return;

    final virtualOrder = OpenOrder(
      orderKey: realOrder.orderKey,
      orderType: realOrder.orderType,
      tableNumber: realOrder.tableNumber,
      createdAt: realOrder.createdAt,
      items: virtualItems,
    );

    unawaited(showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaymentDialog(
        order: virtualOrder,
        service: _service,
        splitSelection: selection,
        onSuccess: () => _handlePaySuccess(realOrder.orderKey),
      ),
    ));
  }

  Future<void> _adjustOpenOrderItemQty(
      OpenOrder order, OpenOrderItem item, int delta) async {
    final newQty = item.qty + delta;
    await _localDb.updateOpenOrderItemQty(item.id, newQty);
    final updated = await _localDb.getOpenOrder(order.orderKey);
    if (updated != null && updated.items.isEmpty) {
      await _localDb.deleteOpenOrder(order.orderKey);
      await _reloadOpenOrders();
      if (!mounted) return;
      _backToTables();
      return;
    }
    await _reloadOpenOrders();
    if (!mounted) return;
    final refreshed = _findOrder(order.orderKey);
    if (refreshed != null) _openOrderDetail(refreshed);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_errorMessage!,
                  style: const TextStyle(color: AppTheme.dangerColor)),
              const SizedBox(height: 16),
              TextButton(
                  onPressed: () => reloadData(showLoading: true),
                  child: const Text('Coba Lagi')),
            ],
          ),
        ),
      );
    }
    switch (_view) {
      case PosView.tables:
        return _buildTablesView();
      case PosView.menu:
        return _buildMenuView();
      case PosView.orderDetail:
        return _buildOrderDetailView();
      case PosView.split:
        return _buildSplitView();
    }
  }
}