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

## Keputusan cetak struk & data perangkat P1-04 — 2026-12-13 15:26

**Tujuan:** Menutup dua keputusan terbuka dari entri sebelumnya.
**Putusan:**
- Kegagalan cetak setelah pembayaran tersimpan: dialog BAYAR tetap terbuka dengan pesan ke kasir. Tombol CETAK ULANG mencoba cetak lagi; cetak berhasil langsung menutup dialog. SELESAI menutup tanpa cetak. Pembayaran tetap tidak bisa diulang (flag `_paid`).
- Repair perangkat macet P1-04: ditunda. Menunggu data perangkat dari user sebelum memilih opsi (a) kosongkan `category_id` produk yatim atau (b) lainnya.
**Belum:**
- Data perangkat untuk P1-04 belum diterima. Yang dibutuhkan: hasil query `SELECT id, name, category_id, is_synced FROM products WHERE category_id < 0;` dan `SELECT id, name FROM categories WHERE id < 0;` dari database `natunapos.db` di perangkat (lokasi lewat `_initDB('natunapos.db')`). Ditanyakan ke user, belum dijawab.
- Hasil CI untuk `658e9c9` dan `294ddbc` belum dicek.
- `LocalDb.deleteCategory` masih ada tapi tidak dipakai. Dihapus atau dibiarkan? Belum diputuskan.
**Berkas:**
- `lib/screens/pos/pos_payment_dialog.dart` (diubah, 430 baris, commit `294ddbc`)
**Langkah berikutnya:**
1. Cek hasil GitHub Actions untuk `294ddbc`.
2. Tes manual: matikan Bluetooth printer setelah BAYAR, pastikan dialog tetap terbuka dengan pesan, CETAK ULANG berfungsi setelah printer dinyalakan, dan BAYAR tidak bisa diulang.
3. Terima data perangkat dari user, lalu putuskan repair P1-04.
**Catatan:**
- `_printLastReceipt` memakai transaksi terbaru berdasarkan `created_at` (masalah P3-02). Kalau transaksi lain masuk bersamaan, struk yang tercetak bisa salah. Untuk perangkat kasir tunggal ini risikonya kecil, tapi belum nol.

## Data perangkat tidak bisa diakses — 2026-12-13 15:28

**Tujuan:** Menentukan repair P1-04 tanpa data perangkat.
**Putusan:** User tidak bisa mengakses database perangkat. Kandidat repair: opsi (a) set `category_id = NULL` untuk produk yang `category_id < 0` dan tidak punya baris kategori lokal (produk yatim). Belum dijalankan: dampaknya kehilangan pilihan kategori di setiap perangkat, dan jumlahnya tidak diketahui.
**Belum:** Owner harus mengonfirmasi opsi (a) sebelum dijalankan otomatis. Perlu juga tahu apakah sync di perangkat macet (tidak ada pull), karena itu gejala yang bisa dicek dari app.
**Berkas:** tidak ada perubahan kode.
**Langkah berikutnya:** Jika owner setuju, tulis migrasi satu kali di `LocalDbCategories` yang hanya menyentuh produk yatim, lalu catat jumlah baris yang terkena.

## Repair produk yatim P1-04 dijalankan — 2026-12-13 15:35

**Tujuan:** Membuka sinkronisasi di perangkat yang sudah macet tanpa akses ke database perangkat.
**Putusan:** User setuju kategori produk yatim dikosongkan otomatis. Sinkronisasi tidak macet kecuali tanpa internet.
**Berkas:**
- `lib/core/local_db/local_db_categories.dart` (diubah, method `clearOrphanNegativeCategoryIds`, commit `908a8ad`)
- `lib/services/sync_runner_push.dart` (diubah, dipanggil di awal `pushAll`, commit `908a8ad`)
**Belum:**
- Belum diverifikasi lewat CI.
- Jumlah produk yang terkena hanya tercatat di debugPrint, tidak tampil di layar.
**Langkah berikutnya:** Cek hasil GitHub Actions untuk `908a8ad`.
