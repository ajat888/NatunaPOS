part of 'sync_runner.dart';

class _SyncPusher {
  final SupabaseClient _client;
  final LocalDb _localDb;
  final Random _rng;
  final SyncRunner _runner;
  int _rejected = 0;
  _SyncPusher(SyncRunner r)
      : _client = r.client,
        _localDb = r.localDb,
        _rng = r.rng,
        _runner = r;

  Future<({int blocking, int products})> pushAll() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return (blocking: 0, products: 0);

    int failures = 0;
    int productFailures = 0;
    final orphans = await _localDb.clearOrphanNegativeCategoryIds(skipSync: true);
    if (orphans > 0) debugPrint('Kategori yatim dikosongkan: $orphans produk');
    productFailures += await _pushDeletedProducts();
    failures += await _pushDeletedCategories();
    final catRes = await _pushCategories(userId);
    failures += catRes.failures;
    failures += await _remapProductCategories(catRes.categoryIdMap);
    productFailures += await _pushProducts(userId, catRes.categoryIdMap);
    failures += await _pushTransactions(userId);
    final voidRes = await _pushVoidedTransactions(
      client: _client,
      localDb: _localDb,
      isPermanentRejection: _isPermanentRejection,
    );
    failures += voidRes.failures;
    _rejected += voidRes.rejected;
    return (blocking: failures, products: productFailures + _rejected);
  }

  bool _isPermanentRejection(Object e) => isPermanentSyncRejection(e);

  Future<int> _pushDeletedCategories() async {
    int failures = 0;
    final deleted = await _localDb.getDeletedCategories();
    for (final c in deleted) {
      try {
        if (c.id > 0) {
          await _client
              .from('categories')
              .update({'is_active': false})
              .eq('id', c.id);
        }
        await _localDb.markCategorySyncedAndDeleted(c.id, skipSync: true);
        _runner.pushedRows++;
      } catch (e) {
        debugPrint('Sync deactivate category ${c.id} failed: $e');
        failures++;
      }
    }
    return failures;
  }

  Future<int> _pushDeletedProducts() async {
    int failures = 0;
    final deleted = await _localDb.getDeletedProducts();
    for (final p in deleted) {
      try {
        if (p.id > 0) {
          await _client
              .from('products')
              .update({'is_active': false})
              .eq('id', p.id);
        }
        await _localDb.markProductSyncedAndDeleted(p.id, skipSync: true);
        _runner.pushedRows++;
      } catch (e) {
        debugPrint('Sync deactivate product ${p.id} failed: $e');
        failures++;
      }
    }
    return failures;
  }

  Future<({int failures, Map<int, int> categoryIdMap})> _pushCategories(
      String userId) async {
    int failures = 0;
    final map = <int, int>{};
    final unsynced = await _localDb.getUnsyncedCategories();
    for (final c in unsynced) {
      try {
        if (c.id < 0) {
          final uuid = c.clientUuid;
          if (uuid == null) {
            debugPrint('Category ${c.id} tanpa client_uuid, dilewati');
            failures++;
            continue;
          }
          int? existingId;
          try {
            final probe = await _client
                .from('categories')
                .select('id')
                .eq('user_id', userId)
                .eq('client_uuid', uuid)
                .limit(1);
            if ((probe as List).isNotEmpty) {
              existingId = (probe.first['id'] as num).toInt();
            }
          } catch (e) {
            debugPrint('Category idempotency probe failed: $e');
          }

          int newId;
          Map<String, dynamic> response;
          if (existingId != null) {
            newId = existingId;
            await _client.from('categories').update({'is_active': true}).eq('id', newId);
            response = {'id': newId, 'name': c.name, 'is_active': true};
          } else {
            response = await _client
                .from('categories')
                .insert({'user_id': userId, 'client_uuid': uuid, 'name': c.name, 'is_active': true})
                .select()
                .single();
            newId = response['id'] as int;
          }
          map[c.id] = newId;
          await _localDb.replaceCategoryAndRemapProducts(
            oldId: c.id,
            snapshot: c,
            newCategory: Category.fromJson(response).copyWith(clientUuid: uuid),
            skipSync: true,
          );
        } else {
          final payload = <String, dynamic>{
            'name': c.name,
            'is_active': true,
          };
          final res = await _client
              .from('categories')
              .update(payload)
              .eq('id', c.id)
              .select();
          if ((res as List).isEmpty) {
            payload['id'] = c.id;
            payload['user_id'] = userId;
            payload['is_active'] = true;
            await _client.from('categories').insert(payload);
          }
          await _localDb.markCategoryPushed(snapshot: c, skipSync: true);
        }
        _runner.pushedRows++;
      } catch (e) {
        debugPrint('Sync category ${c.id} failed: $e');
        if (_isPermanentRejection(e)) {
          _rejected++;
          await _localDb.markCategoryRejected(c.id, skipSync: true, reason: '$e');
        } else {
          failures++;
        }
      }
    }
    return (failures: failures, categoryIdMap: map);
  }

  Future<int> _remapProductCategories(Map<int, int> map) async {
    int failures = 0;
    for (final entry in map.entries) {
      try {
        await _localDb.remapProductCategory(entry.key, entry.value, skipSync: true);
      } catch (e) {
        debugPrint('Remap category ${entry.key} -> ${entry.value} failed: $e');
        failures++;
      }
    }
    return failures;
  }

  // Tidak ada lagi fallback "kosongkan category_id" saat error FK. Dulu itu
  // membuang pilihan kategori pengguna tanpa jejak. Sekarang error FK dicoba
  // ulang sampai kategori tersinkron, dan tampil sebagai kegagalan sync.
  Future<Map<String, dynamic>> _sendProductInsert(
      String userId, Map<String, dynamic> payload) async {
    payload['user_id'] = userId;
    return await _client.from('products').insert(payload).select().single();
  }

  Future<void> _sendProductUpdate(String userId, int id, Map<String, dynamic> payload) async {
    final res = await _client.from('products').update(payload).eq('id', id).select();
    if ((res as List).isEmpty) {
      await _client.from('products').insert({
        ...payload,
        'id': id,
        'user_id': userId,
        'is_active': true,
      });
    }
  }

  Future<int> _pushProducts(
      String userId, Map<int, int> categoryIdMap) async {
    int failures = 0;
    final unsynced = await _localDb.getUnsyncedProducts();
    for (final p in unsynced) {
      String? uploadedStoragePath;
      bool serverConfirmed = false;

      try {
        String? finalImageUrl = p.imageUrl;
        String? remainingLocal = p.localImagePath;

        if (remainingLocal != null && !File(remainingLocal).existsSync()) {
          debugPrint(
              'WARNING: Local image missing for product "${p.name}" (${p.id})');
          remainingLocal = null;
        }

        if (remainingLocal != null && (p.imageUrl == null || p.imageUrl!.isEmpty)) {
          final fileName =
              'product_${DateTime.now().microsecondsSinceEpoch}_${_rng.nextInt(999999)}.jpg';
          await _client
              .storage
              .from('product_images')
              .upload(fileName, File(remainingLocal));
          uploadedStoragePath = fileName;
          finalImageUrl =
              _client.storage.from('product_images').getPublicUrl(fileName);
        }

        int? finalCategoryId = p.categoryId;
        if (finalCategoryId != null &&
            categoryIdMap.containsKey(finalCategoryId)) {
          finalCategoryId = categoryIdMap[finalCategoryId];
        }

        if (p.id < 0) {
          int? existingId;
          final clientUuid = p.clientUuid;
          if (clientUuid != null) {
            final probe = await _client
                .from('products')
                .select('id')
                .eq('user_id', userId)
                .eq('client_uuid', clientUuid)
                .limit(1);
            if ((probe as List).isNotEmpty) {
              existingId = (probe.first['id'] as num).toInt();
            }
          }

          int newId;
          Product serverProduct;
          if (existingId != null) {
            newId = existingId;
            await _sendProductUpdate(userId, newId, <String, dynamic>{
              'name': p.name,
              'price': p.price,
              'hpp': p.hpp,
              'category_id': finalCategoryId,
              'image_url': finalImageUrl,
              'is_active': true,
            });
            serverProduct = Product(
              id: newId,
              name: p.name,
              price: p.price,
              hpp: p.hpp,
              categoryId: finalCategoryId,
              imageUrl: finalImageUrl,
              localImagePath: remainingLocal,
              isSynced: true,
            );
          } else {
            final payload = <String, dynamic>{
              'name': p.name,
              'price': p.price,
              'hpp': p.hpp,
              'category_id': finalCategoryId,
              'image_url': finalImageUrl,
              'is_active': true,
              'client_uuid': p.clientUuid,
            };
            final response = await _sendProductInsert(userId, payload);
            newId = (response['id'] as num).toInt();
            serverProduct = Product.fromJson(response)
                .copyWith(localImagePath: remainingLocal);
          }
          serverConfirmed = true;

          await _localDb.transactionalReplaceProduct(
            oldId: p.id,
            snapshot: p,
            newProduct: serverProduct,
            newServerId: newId,
            skipSync: true,
          );
          _runner.pushedRows++;
        } else {
          final payload = <String, dynamic>{
            'name': p.name,
            'price': p.price,
            'hpp': p.hpp,
            'category_id': finalCategoryId,
            'image_url': finalImageUrl,
            'is_active': true,
          };
          await _sendProductUpdate(userId, p.id, payload);
          serverConfirmed = true;

          await _localDb.markProductPushed(
            snapshot: p,
            categoryId: finalCategoryId,
            imageUrl: finalImageUrl,
            localImagePath: remainingLocal,
            skipSync: true,
          );
          _runner.pushedRows++;
        }
      } catch (e) {
        debugPrint('Sync product ${p.id} failed: $e');
        if (!serverConfirmed && uploadedStoragePath != null) {
          try {
            await _client
                .storage
                .from('product_images')
                .remove([uploadedStoragePath]);
          } catch (cleanupErr) {
            debugPrint('Failed to cleanup orphan upload: $cleanupErr');
          }
        }
        if (_isPermanentRejection(e)) {
          _rejected++;
          await _localDb.markProductRejected(p.id, skipSync: true, reason: '$e');
        } else {
          failures++;
        }
      }
    }
    return failures;
  }

  /// Nomor nota berikutnya untuk prefix hari yang sama, dihitung dari server.
  /// Dipakai saat nota lokal bentrok dengan transaksi lama (reinstall).
  Future<String> _serverNextNota(String userId, String notaNo) async {
    final prefix = notaNo.substring(0, notaNo.lastIndexOf('-') + 1);
    final rows = await _client
        .from('transactions')
        .select('nota_no')
        .eq('user_id', userId)
        .like('nota_no', '$prefix%');
    var maxSeq = 0;
    for (final r in (rows as List)) {
      final raw = ((r as Map)['nota_no'] as String?) ?? '';
      final seq = int.tryParse(raw.substring(prefix.length)) ?? 0;
      if (seq > maxSeq) maxSeq = seq;
    }
    return '$prefix${maxSeq + 1}';
  }

  Future<int> _pushTransactions(String userId) async {
    int failures = 0;

    final pendingProductIds = <int>{};
    try {
      final unsyncedProducts = await _localDb.getUnsyncedProducts();
      for (final p in unsyncedProducts) {
        if (p.id < 0) pendingProductIds.add(p.id);
      }
    } catch (e) {
      debugPrint('Build pending product ids failed: $e');
    }

    final unsynced = await _localDb.getUnsyncedTransactions();
    for (final tx in unsynced) {
      try {
        if (tx.id >= 0) continue;

        bool mustDefer = false;
        for (final item in tx.items) {
          if (item.productId != null &&
              pendingProductIds.contains(item.productId)) {
            mustDefer = true;
            break;
          }
        }
        if (mustDefer) {
          debugPrint('Defer transaction ${tx.id}: menunggu sync produk lokal');
          continue;
        }

        final localCreatedMs = tx.createdAt.millisecondsSinceEpoch;

        final Map<String, dynamic> payload = {
          'user_id': userId,
          'total': tx.total,
          'subtotal': tx.subtotal,
          'bill_discount': tx.billDiscount,
          'discount_type': tx.discountType,
          'discount_value': tx.discountValue,
          'auto_discount': tx.autoDiscount,
          'auto_discount_name': tx.autoDiscountName,
          'nota_no': tx.notaNo,
          'tax_rate': tx.taxRate,
          'tax_amount': tx.taxAmount,
          'created_at_local': localCreatedMs,
          'cash_received': tx.cashReceived,
          'change_amount': tx.changeAmount,
          'table_number': tx.tableNumber,
          'order_type': tx.orderType,
          'payment_method': tx.paymentMethod,
        };
        if (tx.parentOrderKey != null) {
          payload['parent_order_key'] = tx.parentOrderKey;
        }
        if (tx.isVoided) {
          payload['is_voided'] = true;
          payload['void_reason'] = tx.voidReason;
          payload['voided_by'] = tx.voidedBy;
          payload['voided_at'] =
              (tx.voidedAt ?? DateTime.now()).toUtc().toIso8601String();
        }

        int? existingId;
        var notaNo = tx.notaNo;
        // ponytail: 2 percobaan cukup; tabrakan beruntun hanya mungkin bila
        // dua perangkat memakai nota yang sama bersamaan, dan unique index
        // server tetap menjadi penjaga terakhir.
        for (var attempt = 0; attempt < 2; attempt++) {
          if (notaNo != null) {
            final probe = await _client
                .from('transactions')
                .select('id, created_at_local')
                .eq('user_id', userId)
                .eq('nota_no', notaNo)
                .limit(1);
            final rows = probe as List;
            if (rows.isNotEmpty) {
              final row = rows.first as Map;
              final serverMs = (row['created_at_local'] as num?)?.toInt();
              if (serverMs == localCreatedMs) {
                existingId = (row['id'] as num).toInt();
              } else {
                // Nota sama tapi waktu beda: reinstall lalu jual lagi di hari
                // yang sama. Jangan timpa transaksi lama, pakai nota baru.
                notaNo = await _serverNextNota(userId, notaNo);
                payload['nota_no'] = notaNo;
                await _localDb.updateTransactionNotaNo(tx.id, notaNo);
                continue;
              }
            }
          } else {
            final probe = await _client
                .from('transactions')
                .select('id, total')
                .eq('user_id', userId)
                .eq('created_at_local', localCreatedMs)
                .limit(5);
            final matches = (probe as List).where((e) {
              final t = ((e as Map)['total'] as num?)?.toInt();
              return t == tx.total;
            }).toList();
            if (matches.isNotEmpty) {
              existingId = ((matches.first as Map)['id'] as num).toInt();
            }
          }
          break;
        }

        final items = tx.items
            .map((item) => <String, dynamic>{
                  'user_id': userId,
                  'product_id': (item.productId != null && item.productId! > 0)
                      ? item.productId
                      : null,
                  'product_name': item.productName,
                  'price': item.price,
                  'hpp': item.hpp,
                  'qty': item.qty,
                })
            .toList();
        final serverTxId = (await _client.rpc('upsert_transaction_with_items', params: {
          'p_header': payload,
          'p_items': items,
          'p_existing_id': existingId,
        }) as num)
            .toInt();

        await _localDb.replaceTransactionId(
          oldId: tx.id,
          newId: serverTxId,
          snapshotVoided: tx.isVoided,
          skipSync: true,
        );
        _runner.pushedRows++;
      } catch (e) {
        debugPrint('Sync transaction ${tx.id} failed: $e');
        if (_isPermanentRejection(e)) {
          _rejected++;
          await _localDb.markTransactionRejected(tx.id, skipSync: true, reason: '$e');
        } else {
          failures++;
        }
      }
    }
    return failures;
  }
}
