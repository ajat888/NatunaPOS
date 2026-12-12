import 'package:supabase_flutter/supabase_flutter.dart';

/// Penolakan permanen = data itu sendiri salah bentuk atau nilainya, sehingga
/// retry tidak akan pernah berhasil. Kode 42* (skema/RLS) dan 23503 (FK) sengaja
/// TIDAK termasuk: itu masalah konfigurasi atau urutan sync, bukan data rusak,
/// sehingga harus dicoba ulang dan tampil sebagai kegagalan.
bool isPermanentSyncRejection(Object e) {
  if (e is! PostgrestException) return false;
  final code = e.code ?? '';
  return code == '23505' || code.startsWith('22');
}
