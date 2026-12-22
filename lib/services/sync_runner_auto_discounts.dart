part of 'sync_runner.dart';

class _SyncAutoDiscounts {
  final SupabaseClient _client;
  final LocalDb _localDb;
  final SyncRunner _runner;

  _SyncAutoDiscounts(SyncRunner r)
      : _client = r.client,
        _localDb = r.localDb,
        _runner = r;

  Future<int> pushAll() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;

    int failures = 0;
    final unsynced = await _localDb.getUnsyncedAutoDiscounts();
    for (final ad in unsynced) {
      try {
        // Catatan: updated_at TIDAK dikirim dari perangkat. Waktu diisi trigger
        // di server agar tidak bergantung pada jam HP (lihat SQL trigger).
        if (ad.isDeleted) {
          if (ad.id > 0) {
            await _client
                .from('auto_discounts')
                .update({'is_deleted': true})
                .eq('id', ad.id);
          }
          await _localDb.markAutoDiscountSynced(ad, skipSync: true);
          _runner.pushedRows++;
          continue;
        }

        // Diskon yang masih memakai ID produk lokal (negatif) ditunda, bukan
        // dianggap gagal. Produk akan dikirim dulu lalu ID-nya dipetakan ulang.
        // Menganggapnya gagal dulu membuat pull ikut terblokir selamanya.
        if (ad.productIds.any((pid) => pid < 0)) {
          debugPrint('Defer auto discount ${ad.id}: menunggu sync produk');
          continue;
        }

        if (ad.id > 0) {
          await _client.from('auto_discounts').update({
            'title': ad.title,
            'valid_until': ad.validUntil,
            'amount': ad.amount,
          }).eq('id', ad.id);
          await _client
              .from('auto_discount_items')
              .delete()
              .eq('auto_discount_id', ad.id);
          if (ad.productIds.isNotEmpty) {
            await _client.from('auto_discount_items').insert([
              for (final pid in ad.productIds)
                {
                  'user_id': userId,
                  'auto_discount_id': ad.id,
                  'product_id': pid,
                },
            ]);
          }
          await _localDb.markAutoDiscountSynced(ad, skipSync: true);
          _runner.pushedRows++;
          continue;
        }

        // Header yatim (tersimpan di server tanpa item, akibat rollback yang
        // gagal sebelumnya) dipakai ulang, supaya tidak terjadi duplikat.
        final orphanId = await _findOrphanHeader(userId, ad);
        final int newId;
        if (orphanId != null) {
          newId = orphanId;
        } else {
          final response = await _client
              .from('auto_discounts')
              .insert({
                'user_id': userId,
                'title': ad.title,
                'valid_until': ad.validUntil,
                'amount': ad.amount,
                'is_deleted': false,
              })
              .select('id')
              .single();
          newId = (response['id'] as num).toInt();
        }

        try {
          await _client.from('auto_discount_items').insert([
            for (final pid in ad.productIds)
              {
                'user_id': userId,
                'auto_discount_id': newId,
                'product_id': pid,
              },
          ]);
        } catch (_) {
          if (orphanId == null) {
            // Rollback terbaik-usaha. Kalau ini juga gagal, header tertinggal
            // dan akan dipakai ulang di percobaan berikutnya.
            try {
              await _client.from('auto_discounts').delete().eq('id', newId);
            } catch (rollbackErr) {
              debugPrint('Rollback auto discount $newId failed: $rollbackErr');
            }
          }
          rethrow;
        }

        await _localDb.replaceAutoDiscountId(
          oldId: ad.id,
          newId: newId,
          snapshot: ad,
          skipSync: true,
        );
        _runner.pushedRows++;
      } catch (err) {
        debugPrint('Push auto discount ${ad.id} failed: $err');
        failures++;
      }
    }
    return failures;
  }

  /// Header di server yang belum punya item (diskon aktif tidak pernah begitu,
  /// karena validasi mewajibkan minimal satu menu).
  Future<int?> _findOrphanHeader(String userId, AutoDiscount ad) async {
    final candidates = await _client
        .from('auto_discounts')
        .select('id')
        .eq('user_id', userId)
        .eq('title', ad.title)
        .eq('valid_until', ad.validUntil)
        .eq('amount', ad.amount)
        .eq('is_deleted', false)
        .limit(5);
    for (final row in candidates as List) {
      final id = (row['id'] as num).toInt();
      final items = await _client
          .from('auto_discount_items')
          .select('id')
          .eq('auto_discount_id', id)
          .limit(1);
      if ((items as List).isEmpty) return id;
    }
    return null;
  }
}

class _SyncAutoDiscountsPuller {
  final SupabaseClient _client;
  final LocalDb _localDb;
  final SyncRunner _runner;

  _SyncAutoDiscountsPuller(SyncRunner r)
      : _client = r.client,
        _localDb = r.localDb,
        _runner = r;

  Future<({int failures, String? maxUpdatedAt})> pullAll() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return (failures: 0, maxUpdatedAt: null);

    try {
      final lastPull = AppSettings.instance.lastPullTime;
      final unsyncedIds =
          (await _localDb.getUnsyncedAutoDiscounts()).map((e) => e.id).toSet();

      final rows = <Map<String, dynamic>>[];
      int offset = 0;
      const pageSize = 500;
      while (true) {
        final response = await _client
            .from('auto_discounts')
            .select()
            .eq('user_id', userId)
            .gt('updated_at', lastPull)
            .order('updated_at', ascending: true)
            .range(offset, offset + pageSize - 1);
        final list = (response as List).cast<Map<String, dynamic>>();
        rows.addAll(list);
        if (list.length < pageSize) break;
        offset += pageSize;
      }
      if (rows.isEmpty) return (failures: 0, maxUpdatedAt: null);

      final itemsByAd = <int, List<int>>{};
      int itemOffset = 0;
      while (true) {
        final response = await _client
            .from('auto_discount_items')
            .select('auto_discount_id, product_id')
            .eq('user_id', userId)
            .order('id', ascending: true)
            .range(itemOffset, itemOffset + pageSize - 1);
        final list = (response as List).cast<Map<String, dynamic>>();
        for (final m in list) {
          itemsByAd
              .putIfAbsent((m['auto_discount_id'] as num).toInt(), () => [])
              .add((m['product_id'] as num).toInt());
        }
        if (list.length < pageSize) break;
        itemOffset += pageSize;
      }

      String? maxUpdatedAt;
      for (final m in rows) {
        final updated = m['updated_at'] as String?;
        if (updated != null &&
            (maxUpdatedAt == null || updated.compareTo(maxUpdatedAt) > 0)) {
          maxUpdatedAt = updated;
        }

        final id = (m['id'] as num).toInt();
        if (unsyncedIds.contains(id)) continue;

        // Satu baris rusak tidak boleh menggagalkan seluruh puller (yang
        // sebelumnya menahan penanda waktu semua entitas).
        try {
          final rawDate = m['valid_until'] as String;
          await _localDb.upsertPulledAutoDiscount(
            AutoDiscount(
              id: id,
              title: m['title'] as String,
              validUntil: rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate,
              amount: (m['amount'] as num).toInt(),
              productIds: itemsByAd[id] ?? const [],
              isSynced: true,
              isDeleted: m['is_deleted'] == true,
            ),
            skipSync: true,
          );
        } catch (e) {
          _runner.skippedRows.add('diskon otomatis $id: $e');
          debugPrint('Pull auto discount $id skipped: $e');
        }
      }
      return (failures: 0, maxUpdatedAt: maxUpdatedAt);
    } catch (e) {
      debugPrint('Pull auto discounts failed: $e');
      return (failures: 1, maxUpdatedAt: null);
    }
  }
}
