part of 'sync_runner.dart';

class _SyncExpensesPusher {
  final SupabaseClient _client;
  final LocalDb _localDb;
  final SyncRunner _runner;

  _SyncExpensesPusher(SyncRunner r)
      : _client = r.client,
        _localDb = r.localDb,
        _runner = r;

  Future<int> pushAll() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;

    int failures = 0;
    failures += await pushDeletedCategories();
    failures += await pushDeletedItems();
    failures += await pushDeletedExpenses();
    final catRes = await pushCategories(userId);
    failures += catRes.failures;
    failures += await remapItems(catRes.categoryIdMap);
    final itemRes = await pushItems(userId, catRes.categoryIdMap);
    failures += itemRes.failures;
    failures += await pushExpenses(userId, catRes.categoryIdMap, itemRes.itemIdMap);
    return failures;
  }

  /// Penolakan permanen (23505 / 22*) menandai baris sebagai ditolak supaya
  /// tidak menggagalkan seluruh sync berulang-ulang. Mengembalikan true bila
  /// baris sudah ditandai.
  Future<bool> _rejectPermanently(String table, int id, Object err) async {
    if (!isPermanentSyncRejection(err)) return false;
    debugPrint('Push $table $id ditolak permanen: $err');
    await _localDb.markRejectedRow(table, id, reason: '$err', skipSync: true);
    return true;
  }

  Future<int> pushDeletedCategories() async {
    int failures = 0;
    final deleted = await _localDb.getDeletedExpenseCategories();
    for (final c in deleted) {
      try {
        if (c.id > 0) {
          await _client
              .from('expense_categories')
              .update({'is_active': false})
              .eq('id', c.id);
        }
        await _localDb.markExpenseCategorySynced(c.id, skipSync: true);
      } catch (err) {
        debugPrint('Deactivate expense category ${c.id} failed: $err');
        failures++;
      }
    }
    return failures;
  }

  Future<int> pushDeletedItems() async {
    int failures = 0;
    final deleted = await _localDb.getDeletedExpenseItems();
    for (final it in deleted) {
      try {
        if (it.id > 0) {
          await _client
              .from('expense_items')
              .update({'is_active': false})
              .eq('id', it.id);
        }
        await _localDb.markExpenseItemSynced(it.id, skipSync: true);
      } catch (err) {
        debugPrint('Deactivate expense item ${it.id} failed: $err');
        failures++;
      }
    }
    return failures;
  }

  Future<int> pushDeletedExpenses() async {
    int failures = 0;
    final deleted = await _localDb.getDeletedExpenses();
    for (final e in deleted) {
      try {
        if (e.id > 0) {
          await _client
              .from('expenses')
              .update({'is_active': false})
              .eq('id', e.id);
        }
        await _localDb.markExpenseSyncedAndDeleted(e.id, skipSync: true);
      } catch (err) {
        debugPrint('Deactivate expense ${e.id} failed: $err');
        failures++;
      }
    }
    return failures;
  }

  Future<({int failures, Map<int, int> categoryIdMap})> pushCategories(String userId) async {
    int failures = 0;
    final map = <int, int>{};
    final unsynced = await _localDb.getUnsyncedExpenseCategories();
    for (final c in unsynced) {
      try {
if (c.id < 0) {
  final uuid = c.clientUuid;
  if (uuid == null) {
    debugPrint('Expense category ${c.id} tanpa client_uuid, dilewati');
    failures++;
    continue;
  }
  int? existingId;
  try {
    final probe = await _client
        .from('expense_categories')
        .select('id')
        .eq('user_id', userId)
        .eq('client_uuid', uuid)
        .limit(1);
    if (probe.isNotEmpty) {
      existingId = (probe.first['id'] as num).toInt();
    }
  } catch (err) {
    debugPrint('Expense category idempotency probe failed: $err');
    failures++;
    continue;
  }

  int newId;
  Map<String, dynamic> response;
  if (existingId != null) {
    newId = existingId;
    await _client
        .from('expense_categories')
        .update({'is_active': true, 'is_stock': c.isStock})
        .eq('id', newId);
    response = {'id': newId, 'name': c.name, 'is_active': true, 'is_stock': c.isStock};
  } else {
    try {
      response = await _client
          .from('expense_categories')
          .insert({'user_id': userId, 'client_uuid': uuid, 'name': c.name, 'is_active': true, 'is_stock': c.isStock})
          .select()
          .single();
      newId = (response['id'] as num).toInt();
    } catch (insertErr) {
      int? recoveredId;
      try {
        final reProbe = await _client
            .from('expense_categories')
            .select('id')
            .eq('user_id', userId)
            .eq('client_uuid', uuid)
            .limit(1);
        if (reProbe.isNotEmpty) {
          recoveredId = (reProbe.first['id'] as num).toInt();
        }
      } catch (reProbeErr) {
        debugPrint('Expense category re-probe failed: $reProbeErr');
      }

      if (recoveredId != null) {
        newId = recoveredId;
        await _client
            .from('expense_categories')
            .update({'is_active': true, 'is_stock': c.isStock})
            .eq('id', newId);
        response = {'id': newId, 'name': c.name, 'is_active': true, 'is_stock': c.isStock};
      } else {
        if (await _rejectPermanently('expense_categories', c.id, insertErr)) continue;
        debugPrint('Push expense category ${c.id} insert failed: $insertErr');
        failures++;
        continue;
      }
    }
  }
  map[c.id] = newId;
  await _localDb.replaceExpenseCategoryAndCarry(oldId: c.id, snapshot: c, newCategory: ExpenseCategory.fromJson(response).copyWith(clientUuid: uuid), skipSync: true);
} else {
          final payload = <String, dynamic>{'name': c.name, 'is_stock': c.isStock};
          final res = await _client
              .from('expense_categories')
              .update(payload)
              .eq('id', c.id)
              .select();
          if ((res as List).isEmpty) {
            payload['id'] = c.id;
            payload['user_id'] = userId;
            payload['is_active'] = true;
            await _client.from('expense_categories').insert(payload);
          }
          await _localDb.markExpenseCategoryPushed(snapshot: c, skipSync: true);
        }
      } catch (err) {
        debugPrint('Push expense category ${c.id} failed: $err');
        if (!await _rejectPermanently('expense_categories', c.id, err)) failures++;
      }
    }
    return (failures: failures, categoryIdMap: map);
  }

  Future<int> remapItems(Map<int, int> categoryIdMap) async {
    int failures = 0;
    for (final entry in categoryIdMap.entries) {
      try {
        await _localDb.remapExpenseItemCategory(entry.key, entry.value, skipSync: true);
      } catch (err) {
        debugPrint('Remap expense category ${entry.key} -> ${entry.value} failed: $err');
        failures++;
      }
    }
    return failures;
  }

  Future<({int failures, Map<int, int> itemIdMap})> pushItems(String userId, Map<int, int> categoryIdMap) async {
    int failures = 0;
    final map = <int, int>{};
    final unsynced = await _localDb.getUnsyncedExpenseItems();
    for (final it in unsynced) {
      try {
        int finalCategoryId = it.categoryId;
        if (finalCategoryId < 0) {
          final mapped = categoryIdMap[finalCategoryId];
          if (mapped == null) {
            debugPrint('Defer expense item ${it.id}: category $finalCategoryId belum sync');
            _runner.skippedRows.add('item pengeluaran ${it.id}: kategori $finalCategoryId belum sinkron');
            continue;
          }
          finalCategoryId = mapped;
        }

if (it.id < 0) {
  final uuid = it.clientUuid;
  if (uuid == null) {
    debugPrint('Expense item ${it.id} tanpa client_uuid, dilewati');
    failures++;
    continue;
  }
  int? existingId;
  try {
    final probe = await _client
        .from('expense_items')
        .select('id')
        .eq('user_id', userId)
        .eq('client_uuid', uuid)
        .limit(1);
    if (probe.isNotEmpty) {
      existingId = (probe.first['id'] as num).toInt();
    }
  } catch (err) {
    debugPrint('Expense item idempotency probe failed: $err');
    failures++;
    continue;
  }

  int newId;
  Map<String, dynamic> response;
  if (existingId != null) {
    newId = existingId;
    await _client.from('expense_items').update({'is_active': true}).eq('id', newId);
    response = {
      'id': newId,
      'category_id': finalCategoryId,
      'name': it.name,
      'is_active': true,
    };
  } else {
    try {
      response = await _client
          .from('expense_items')
          .insert({
            'user_id': userId,
            'client_uuid': uuid,
            'category_id': finalCategoryId,
            'name': it.name,
            'is_active': true,
          })
          .select()
          .single();
      newId = (response['id'] as num).toInt();
    } catch (insertErr) {
      int? recoveredId;
      try {
        final reProbe = await _client
            .from('expense_items')
            .select('id')
            .eq('user_id', userId)
            .eq('client_uuid', uuid)
            .limit(1);
        if (reProbe.isNotEmpty) {
          recoveredId = (reProbe.first['id'] as num).toInt();
        }
      } catch (reProbeErr) {
        debugPrint('Expense item re-probe failed: $reProbeErr');
      }
      
      if (recoveredId != null) {
        newId = recoveredId;
        await _client.from('expense_items').update({'is_active': true}).eq('id', newId);
        response = {
          'id': newId,
          'category_id': finalCategoryId,
          'name': it.name,
          'is_active': true,
        };
      } else {
        if (await _rejectPermanently('expense_items', it.id, insertErr)) continue;
        debugPrint('Push expense item ${it.id} insert failed: $insertErr');
        failures++;
        continue;
      }
    }
  }
  map[it.id] = newId;
  await _localDb.replaceExpenseItemAndCarry(oldId: it.id, snapshot: it, newItem: ExpenseItem.fromJson(response).copyWith(clientUuid: uuid), skipSync: true);
} else {
          final payload = <String, dynamic>{
            'category_id': finalCategoryId,
            'name': it.name,
          };
          final res = await _client
              .from('expense_items')
              .update(payload)
              .eq('id', it.id)
              .select();
          if ((res as List).isEmpty) {
            payload['id'] = it.id;
            payload['user_id'] = userId;
            payload['is_active'] = true;
            await _client.from('expense_items').insert(payload);
          }
          await _localDb.markExpenseItemPushed(snapshot: it, skipSync: true);
        }
      } catch (err) {
        debugPrint('Push expense item ${it.id} failed: $err');
        if (!await _rejectPermanently('expense_items', it.id, err)) failures++;
      }
    }
    return (failures: failures, itemIdMap: map);
  }

  Future<int> pushExpenses(String userId, Map<int, int> categoryIdMap, Map<int, int> itemIdMap) async {
    int failures = 0;
    final unsynced = await _localDb.getUnsyncedExpenses();
    for (final e in unsynced) {
      try {
        if (e.id >= 0) {
          await _localDb.replaceExpenseId(oldId: e.id, newId: e.id, skipSync: true);
          continue;
        }

        int? finalItemId = e.itemId;
        int? finalCategoryId = e.categoryId;

        if (finalItemId != null && finalItemId < 0) {
          final mapped = itemIdMap[finalItemId];
          if (mapped == null) {
            debugPrint('Defer expense ${e.id}: item $finalItemId belum sync');
            _runner.skippedRows.add('pengeluaran ${e.id}: item $finalItemId belum sinkron');
            continue;
          }
          finalItemId = mapped;
        }

        if (finalCategoryId != null && finalCategoryId < 0) {
          final mapped = categoryIdMap[finalCategoryId];
          if (mapped == null) {
            debugPrint('Defer expense ${e.id}: category $finalCategoryId belum sync');
            _runner.skippedRows.add('pengeluaran ${e.id}: kategori $finalCategoryId belum sinkron');
            continue;
          }
          finalCategoryId = mapped;
        }

        final createdAtMs = e.createdAt.toUtc().millisecondsSinceEpoch;

        int? existingId;
try {
  final probe = await _client
      .from('expenses')
      .select('id, is_active')
      .eq('user_id', userId)
      .eq('created_at_local', createdAtMs)
      .eq('amount', e.amount)
      .eq('created_by', e.createdBy)
      .eq('item_name', e.itemName)
      .eq('category_name', e.categoryName)
      .eq('is_active', true)
      .limit(1);
  if (probe.isNotEmpty) {
    final row = probe.first;
    final isActive = row['is_active'] == true;
    if (isActive) {
      existingId = (row['id'] as num).toInt();
    }
  }
} catch (err) {
          debugPrint('Expense idempotency probe failed for ${e.id}: $err');
          failures++;
          continue;
        }

        int newId;
        if (existingId != null) {
          newId = existingId;
        } else {
          try {
            final response = await _client
                .from('expenses')
                .insert({
                  'user_id': userId,
                  'item_id': (finalItemId != null && finalItemId > 0) ? finalItemId : null,
                  'item_name': e.itemName,
                  'category_id': (finalCategoryId != null && finalCategoryId > 0) ? finalCategoryId : null,
                  'category_name': e.categoryName,
                  'amount': e.amount,
                  'description': e.description,
                  'created_at_local': createdAtMs,
                  'created_by': e.createdBy,
                  'is_active': true,
                })
                .select()
                .single();
            newId = (response['id'] as num).toInt();
          } catch (insertErr) {
            int? recoveredId;
try {
  final reProbe = await _client
      .from('expenses')
      .select('id, is_active')
      .eq('user_id', userId)
      .eq('created_at_local', createdAtMs)
      .eq('amount', e.amount)
      .eq('created_by', e.createdBy)
      .eq('item_name', e.itemName)
      .eq('category_name', e.categoryName)
      .eq('is_active', true)
      .limit(1);
  if (reProbe.isNotEmpty) {
    final row = reProbe.first;
    final isActive = row['is_active'] == true;
    if (isActive) {
      recoveredId = (row['id'] as num).toInt();
    }
  }
} catch (reProbeErr) {
              debugPrint('Expense re-probe after insert fail failed for ${e.id}: $reProbeErr');
            }
            if (recoveredId != null) {
              newId = recoveredId;
            } else {
              if (await _rejectPermanently('expenses', e.id, insertErr)) continue;
              debugPrint('Push expense ${e.id} insert failed: $insertErr');
              failures++;
              continue;
            }
          }
        }

        await _localDb.replaceExpenseId(
          oldId: e.id,
          newId: newId,
          newItemId: finalItemId,
          newCategoryId: finalCategoryId,
          skipSync: true,
        );
      } catch (err) {
        debugPrint('Push expense ${e.id} failed: $err');
        if (!await _rejectPermanently('expenses', e.id, err)) failures++;
      }
    }
    return failures;
  }
}