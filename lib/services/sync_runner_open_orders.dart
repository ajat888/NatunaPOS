part of 'sync_runner.dart';

class _SyncOpenOrder {
  final SupabaseClient _client;
  final LocalDb _localDb;

  _SyncOpenOrder(SyncRunner r)
      : _client = r.client,
        _localDb = r.localDb;

  Future<int> pushDeletes() async {
  final userId = _client.auth.currentUser?.id;
  if (userId == null) return 0;

  int failures = 0;
  final keys = await _localDb.getDeletedOpenOrderKeys();
  if (keys.isEmpty) return 0;

  for (final key in keys) {
    try {
      final existing = await _client
          .from('open_orders')
          .select('id')
          .eq('user_id', userId)
          .eq('order_key', key)
          .limit(1);

      if ((existing as List).isNotEmpty) {
        final serverId = ((existing.first as Map)['id'] as num).toInt();
        final deleted = await _client
            .from('open_orders')
            .delete()
            .eq('id', serverId)
            .eq('user_id', userId)
            .select();
        if ((deleted as List).isEmpty) {
          debugPrint(
              'Push delete open order $key: 0 rows deleted (RLS block?). Akan dicoba lagi.');
          failures++;
          continue;
        }
      }

      await _localDb.removeDeletedOpenOrderKey(key, skipSync: true);
    } catch (e) {
      debugPrint('Push delete open order $key failed: $e');
      failures++;
    }
  }
  return failures;
}

  String _signature(OpenOrder o) {
    final items = o.items
        .map((i) => '${i.productId}|${i.productName}|${i.price}|${i.hpp}|${i.qty}')
        .join(';');
    return '${o.orderType}|${o.tableNumber}|$items';
  }

  Future<int> pushUpserts() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;

    int failures = 0;
    // Hanya kirim order yang berubah di perangkat ini. Order lain (misalnya
    // yang sudah dibayar di perangkat lain) jangan dibuat ulang di server.
    final pending = await _localDb.getPendingOpenOrderKeys();
    if (pending.isEmpty) return 0;
    final orders = (await _localDb.getOpenOrders())
        .where((o) => pending.contains(o.orderKey))
        .toList();
    if (orders.isEmpty) return 0;

    final Map<String, int> serverIdByKey = {};
    try {
      final serverOrders =
          await _client.from('open_orders').select('id, order_key').eq('user_id', userId);
      for (final row in (serverOrders as List)) {
        final m = row as Map<String, dynamic>;
        serverIdByKey[m['order_key'] as String] = (m['id'] as num).toInt();
      }
    } catch (e) {
      debugPrint('Fetch server open order ids failed: $e');
      return 1;
    }

    for (final order in orders) {
      try {
        final signature = _signature(order);
        final existingId = serverIdByKey[order.orderKey];
        int serverOrderId;

if (existingId != null) {
  await _client.from('open_orders').update({
    'order_type': order.orderType,
    'table_number': order.tableNumber,
  }).eq('id', existingId);
  serverOrderId = existingId;
} else {
          try {
            final response = await _client
                .from('open_orders')
                .insert({
                  'user_id': userId,
                  'order_key': order.orderKey,
                  'order_type': order.orderType,
                  'table_number': order.tableNumber,
                  'created_at_local': order.createdAt.millisecondsSinceEpoch,
                })
                .select()
                .single();
            serverOrderId = (response['id'] as num).toInt();
            await _localDb.removeDeletedOpenOrderKey(order.orderKey,
                skipSync: true);
          } on PostgrestException catch (e) {
            if (e.code == '23505') {
              final res = await _client
                  .from('open_orders')
                  .select('id')
                  .eq('user_id', userId)
                  .eq('order_key', order.orderKey)
                  .single();
              serverOrderId = (res['id'] as num).toInt();
            } else {
              rethrow;
            }
          }
        }

        await _client
            .from('open_order_items')
            .delete()
            .eq('open_order_id', serverOrderId);

        for (final item in order.items) {
          final pushProductId =
              (item.productId != null && item.productId! > 0)
                  ? item.productId
                  : null;
          try {
            await _client.from('open_order_items').insert({
              'user_id': userId,
              'open_order_id': serverOrderId,
              'product_id': pushProductId,
              'product_name': item.productName,
              'price': item.price,
              'hpp': item.hpp,
              'qty': item.qty,
            });
          } on PostgrestException catch (e) {
            if (e.code == '23503' && pushProductId != null) {
              await _client.from('open_order_items').insert({
                'user_id': userId,
                'open_order_id': serverOrderId,
                'product_id': null,
                'product_name': item.productName,
                'price': item.price,
                'hpp': item.hpp,
                'qty': item.qty,
              });
            } else {
              rethrow;
            }
          }
        }

        final latest = (await _localDb.getOpenOrders())
            .where((o) => o.orderKey == order.orderKey)
            .toList();
        if (latest.isEmpty || _signature(latest.first) == signature) {
          await _localDb.clearPendingOpenOrderKey(order.orderKey);
        }
      } catch (e) {
        debugPrint('Push open order ${order.orderKey} failed: $e');
        failures++;
      }
    }
    return failures;
  }

Future<({int failures, String? maxUpdatedAt})> pull() async {
  final userId = _client.auth.currentUser?.id;
  if (userId == null) return (failures: 0, maxUpdatedAt: null);

  try {
    final lastPull = AppSettings.instance.lastPullTime;
    final response = await _client.from('open_orders').select(
        'id, order_key, order_type, table_number, created_at_local, updated_at, '
        'open_order_items(product_id, product_name, price, hpp, qty)')
        .eq('user_id', userId)
        .gt('updated_at', lastPull)
        .order('updated_at', ascending: true);

    String? maxUpdatedAt;

    for (final raw in (response as List)) {
      final m = raw as Map<String, dynamic>;
      if (m['updated_at'] != null) {
        final u = m['updated_at'] as String;
        if (maxUpdatedAt == null || u.compareTo(maxUpdatedAt) > 0) {
          maxUpdatedAt = u;
        }
      }

      final orderKey = m['order_key'] as String;
      final rawItems = (m['open_order_items'] as List?) ?? const <dynamic>[];
      final lines = rawItems.map<OpenOrderLine>((i) {
        final im = i as Map<String, dynamic>;
        return OpenOrderLine(
          productId: (im['product_id'] as num?)?.toInt(),
          productName: im['product_name'] as String? ?? '',
          price: (im['price'] as num?)?.toInt() ?? 0,
          hpp: (im['hpp'] as num?)?.toInt() ?? 0,
          qty: (im['qty'] as num?)?.toInt() ?? 0,
        );
      }).toList();

      final createdAtMs = (m['created_at_local'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;

      await _localDb.insertPulledOpenOrder(
        orderKey: orderKey,
        orderType: m['order_type'] as String? ?? 'dine_in',
        tableNumber: (m['table_number'] as num?)?.toInt(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMs),
        lines: lines,
        skipSync: true,
      );
    }
    // Buang order lokal yang sudah tidak ada di server, misalnya karena dibayar
    // di perangkat lain. Order yang belum terkirim (pending) tidak disentuh.
    try {
      final keyRes = await _client
          .from('open_orders')
          .select('order_key')
          .eq('user_id', userId);
      final serverKeys = (keyRes as List)
          .map((r) => (r as Map)['order_key'] as String)
          .toSet();
      final pendingKeys = await _localDb.getPendingOpenOrderKeys();
      final localOrders = await _localDb.getOpenOrders();
      for (final o in localOrders) {
        if (!serverKeys.contains(o.orderKey) && !pendingKeys.contains(o.orderKey)) {
          await _localDb.removeLocalOpenOrderOnly(o.orderKey);
        }
      }
    } catch (e) {
      debugPrint('Reconcile open orders failed: $e');
    }

    return (failures: 0, maxUpdatedAt: maxUpdatedAt);
  } catch (e) {
    debugPrint('Pull open orders failed: $e');
    return (failures: 1, maxUpdatedAt: null);
    }
  }

  Future<int> pushVoids() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;

    int failures = 0;
    final unsynced = await _localDb.getUnsyncedVoidedOpenOrders();
    for (final v in unsynced) {
      try {
        await _client.from('voided_open_orders').upsert({
          'user_id': userId,
          'client_uuid': v.clientUuid,
          'order_key': v.orderKey,
          'order_type': v.orderType,
          'table_number': v.tableNumber,
          'subtotal': v.subtotal,
          'item_count': v.itemCount,
          'items_json': v.items.map((e) => e.toJson()).toList(),
          'void_reason': v.voidReason,
          'voided_by': v.voidedBy,
          'voided_at': v.voidedAt.toUtc().toIso8601String(),
          'created_at_local': v.createdAt.millisecondsSinceEpoch,
        }, onConflict: 'user_id,client_uuid');
        await _localDb.markVoidedOpenOrderSynced(v.id, skipSync: true);
      } catch (e) {
        debugPrint('Push void open order ${v.clientUuid} failed: $e');
        if (isPermanentSyncRejection(e)) {
          await _localDb.markVoidedOpenOrderRejected(v.id, skipSync: true, reason: '$e');
        } else {
          failures++;
        }
      }
    }
    return failures;
  }

  Future<int> pullVoids() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final rows = await _client
          .from('voided_open_orders')
          .select()
          .eq('user_id', userId)
          .order('voided_at', ascending: false)
          .limit(500);
      for (final raw in (rows as List)) {
        await _localDb.insertPulledVoidedOpenOrder(
          VoidedOpenOrder.fromServer(raw as Map<String, dynamic>),
          skipSync: true,
        );
      }
      return 0;
    } catch (e) {
      debugPrint('Pull void open orders failed: $e');
      return 1;
    }
  }
}
