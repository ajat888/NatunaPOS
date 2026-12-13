# Catatan Diskusi — NatunaPOS

## Push BUG_TRACKER ke repo — 2026-12-13 14:59

**Tujuan:** Menyimpan daftar bug audit data integrity ke repo.
**Putusan:** File `BUG_TRACKER.md` di-push ke `main` (commit `41bfc33`). Remote memakai `ajat888/natunapos`; GitHub tidak case-sensitive, jadi sama dengan `NatunaPOS`.
**Berkas:** `BUG_TRACKER.md` (dibuat, commit `41bfc33`).
**Catatan:** Git memberi peringatan "repository moved" ke `NatunaPOS.git`. Push tetap berhasil.

## Perbaikan P1-03 dan P1-04 — 2026-12-13 15:30

**Tujuan:** Mengerjakan dua bug P1 yang disarankan tracker.
**Putusan:**
- P1-04: transaksi atomik (`replaceCategoryAndRemapProducts`) menggantikan `deleteCategory` + `upsertCategory` yang terpisah. Remap produk ikut di transaksi yang sama. Commit `658e9c9`.
- P1-03: flag `_paid` mencegah pembayaran kedua di dialog yang sama. Error baca/cetak struk setelah simpan hanya dicatat di log. Commit `658e9c9`.
- Koreksi tracker: mekanisme P1-03 di tracker salah. `printReceipt` tidak pernah melempar error, jadi "cetak error → BAYAR aktif" tidak terjadi. Commit `657ddcd`.
**Belum:**
- Repair perangkat yang sudah macet di P1-04 (produk dengan `category_id` negatif yatim). Opsi: (a) set null, kehilangan pilihan kategori; (b) minta data perangkat dulu. Keputusan ada di owner.
- Kegagalan cetak struk tidak diberitahu ke kasir (temuan baru). Perlu keputusan: tampilkan pesan, atau tawarkan cetak ulang.
- Validasi qty split di DB (`payPartialOpenOrderAtomic` belum memeriksa `paidQty <= currentQty`).
- `LocalDb.deleteCategory` sekarang tidak dipakai (kode mati). Dihapus atau dibiarkan? Belum diputuskan.
**Berkas:**
- `lib/core/local_db/local_db_categories.dart` (diubah, method baru)
- `lib/services/sync_runner_push.dart` (diubah, 482 baris)
- `lib/screens/pos/pos_payment_dialog.dart` (diubah, 393 baris)
- `BUG_TRACKER.md` (diubah, koreksi P1-03 dan status P1-04)
- `point.md` (dibuat, tidak di-commit)
**Langkah berikutnya:**
1. Cek hasil GitHub Actions untuk commit `658e9c9` (`flutter analyze` dan `flutter test`). Kode belum pernah dikompilasi.
2. Tes manual P1-03: buat pesanan split, lalu uji BAYAR dua kali. Pastikan yang kedua tidak membuat transaksi.
3. Owner memutuskan repair P1-04 (opsi a atau b).
4. Owner memutuskan penanganan kegagalan cetak struk.
**Catatan:**
- Verifikasi di sesi ini hanya statis (baca kode, grep, diff). Flutter tidak dipasang, sesuai AI_RULES §14.
- Status P1-03 dan P1-04 di tracker: PERLU VERIFIKASI, bukan SELESAI. Jangan ubah ke SELESAI tanpa hasil CI atau tes.
- Jangan terjemahkan "cetak error → BAYAR aktif" dari tracker lama. Itu sudah dikoreksi.
