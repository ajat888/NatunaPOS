import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/local_db.dart';
import '../core/tax_settings.dart';
import '../core/fixed_cost_settings.dart';
import '../models/product.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../models/open_order.dart';
import '../models/voided_open_order.dart';
import '../models/expense_category.dart';
import '../models/expense_item.dart';
import '../models/expense.dart';
import '../models/daily_closing.dart';
import '../models/auto_discount.dart';
import 'app_settings.dart';
import '../core/sync_error_classifier.dart';

part 'sync_runner_push.dart';
part 'sync_runner_pull.dart';
part 'sync_runner_open_orders.dart';
part 'sync_runner_settings.dart';
part 'sync_runner_expenses_push.dart';
part 'sync_runner_expenses_pull.dart';
part 'sync_runner_closings.dart';
part 'sync_runner_voids.dart';
part 'sync_runner_auto_discounts.dart';

class SyncRunner {
  final SupabaseClient client;
  final LocalDb localDb;
  final Random rng;

  /// Nama langkah yang gagal pada siklus sync terakhir, untuk pesan di layar.
  final List<String> failedSteps = [];

  /// Baris data yang dilewati karena rusak (ID + pesan error). Tidak membuat
  /// sync gagal, tetapi harus terlihat agar data yang hilang tidak diam-diam.
  final List<String> skippedRows = [];

  /// Jumlah baris yang benar-benar terkirim dan dikonfirmasi server pada siklus
  /// ini. Dipakai untuk toast, bukan selisih hitungan pending (yang meleset
  /// bila ada penjualan saat sync berjalan).
  int pushedRows = 0;

  void _mark(String name, int n) {
    if (n > 0) failedSteps.add('$name ($n)');
  }

  SyncRunner({
    required this.client,
    required this.localDb,
    Random? rng,
  }) : rng = rng ?? Random();

Future<int> run() async {
  int failures = 0;

  final openOrderSync = _SyncOpenOrder(this);
  if (!kIsWeb) {
    final pushRes = await _SyncPusher(this).pushAll();
    failures += pushRes.blocking;
    _mark('push produk', pushRes.blocking);

    final delOrders = await openOrderSync.pushDeletes();
    failures += delOrders;
    _mark('hapus order terbuka', delOrders);

    final upsOrders = await openOrderSync.pushUpserts();
    failures += upsOrders;
    _mark('simpan order terbuka', upsOrders);

    final voidOrders = await openOrderSync.pushVoids();
    failures += voidOrders;
    _mark('riwayat void order', voidOrders);

    final expPush = await _SyncExpensesPusher(this).pushAll();
    failures += expPush;
    _mark('push pengeluaran', expPush);

    final adPush = await _SyncAutoDiscounts(this).pushAll();
    failures += adPush;
    _mark('push diskon otomatis', adPush);
  }

  // Push yang gagal tidak boleh menghentikan pull dan closing: data yang
  // sudah benar di server tetap harus turun dan closing tetap tersinkron.
  int pullFailures = 0;

  final pullRes = await _SyncPuller(this).pullAll();
  pullFailures += pullRes.failures;
  _mark('tarik produk/transaksi', pullRes.failures);

  final openPullRes = await openOrderSync.pull();
  pullFailures += openPullRes.failures;
  _mark('tarik order terbuka', openPullRes.failures);

  final voidPullFailures = await openOrderSync.pullVoids();
  pullFailures += voidPullFailures;
  _mark('tarik riwayat void order', voidPullFailures);

  final expPullRes = await _SyncExpensesPuller(this).pullAll();
  pullFailures += expPullRes.failures;
  _mark('tarik pengeluaran', expPullRes.failures);

  final adPullRes = await _SyncAutoDiscountsPuller(this).pullAll();
  pullFailures += adPullRes.failures;
  _mark('tarik diskon otomatis', adPullRes.failures);

  final closingRes = await _SyncClosings(this).sync();
  pullFailures += closingRes.failures;
  _mark('closing', closingRes.failures);

  final settingsFailures = await _SyncSettings(this).sync();
  pullFailures += settingsFailures;
  _mark('pengaturan', settingsFailures);

  if (pullFailures == 0) {
    String? maxUpdatedAt = pullRes.maxUpdatedAt;
    
    if (openPullRes.maxUpdatedAt != null) {
      if (maxUpdatedAt == null || openPullRes.maxUpdatedAt!.compareTo(maxUpdatedAt) > 0) {
        maxUpdatedAt = openPullRes.maxUpdatedAt;
      }
    }
    if (expPullRes.maxUpdatedAt != null) {
      if (maxUpdatedAt == null || expPullRes.maxUpdatedAt!.compareTo(maxUpdatedAt) > 0) {
        maxUpdatedAt = expPullRes.maxUpdatedAt;
      }
    }
    if (adPullRes.maxUpdatedAt != null) {
      if (maxUpdatedAt == null || adPullRes.maxUpdatedAt!.compareTo(maxUpdatedAt) > 0) {
        maxUpdatedAt = adPullRes.maxUpdatedAt;
      }
    }
    if (closingRes.maxUpdatedAt != null) {
      if (maxUpdatedAt == null || closingRes.maxUpdatedAt!.compareTo(maxUpdatedAt) > 0) {
        maxUpdatedAt = closingRes.maxUpdatedAt;
      }
    }

    if (maxUpdatedAt != null) {
      await AppSettings.instance.setLastPullTime(maxUpdatedAt);
    }
  }

  return failures + pullFailures;
}
}