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

## Serah terima sesi — 2026-12-13 17:47

**Tujuan:** Melanjutkan perbaikan bug P1 di sesi baru tanpa kehabisan context window.
**Putusan:**
- Selesai dan SELESAI di tracker (bukti: commit, CI hijau, konfirmasi owner tes lolos): P1-02 (`06eee20`), P1-03 (`658e9c9`, `294ddbc`), P1-04 (`658e9c9`, `908a8ad`).
- Tambahan di luar tracker: timeout 8 detik di panggilan Bluetooth printer (`b908473`). Pemindaian printer di pengaturan (`getBondedDevices`) belum diberi timeout dan belum pernah dilaporkan macet.
- Urutan berikutnya yang direkomendasikan: P1-01 (edit tertimpa saat sync; paling besar dampaknya). Menyentuh beberapa file, jadi scope harus dikonfirmasi ke owner dulu (AI_RULES §9).
- P1-05 dan P1-07 butuh persetujuan owner karena perlu perubahan skema Supabase (RPC atau tabel baru).
- P1-06, P1-08, dan P3-05 butuh kode terkait dari owner sebelum diperbaiki (caller belum diketahui).
**Belum:**
- P1-01 belum dikerjakan.
- Verifikasi tes manual tidak tercatat terpisah. Owner hanya menyebut "semua tes lolos".
- Cara menjalankan repair produk yatim di HP yang sudah macet: sudah dijalankan otomatis di `pushAll` (`908a8ad`), tapi belum ada cara mengecek jumlah produk yang terkena selain debugPrint.
**Berkas:**
- `point.md` (diubah, entri ini).
- `BUG_TRACKER.md` (diubah sebelumnya, status terakhir `5d79b61`).
**Langkah berikutnya:**
1. Baca `point.md` (entri terakhir), `BUG_TRACKER.md`, `AI_RULES.md`, `AGENTS.md`, dan `CLAUDE.md`.
2. Tanyakan ke owner: lanjut P1-01 dengan scope yang diusulkan, atau pilih bug lain.
3. Setelah scope disetujui, kerjakan satu bug per sesi. Jangan ubah status ke SELESAI tanpa bukti.
**Catatan:**
- Verifikasi di sesi ini statis (baca kode, grep, diff). Flutter tidak dipasang, sesuai AI_RULES §14. Hasil CI dan tes manual dari owner adalah satu-satunya bukti.
- CI hijau tidak mencakup perilaku printer. Jangan anggap jalur printer teruji hanya karena CI lulus.
- `printReceipt` tidak melempar error (mengembalikan false). Jangan pakai asumsi itu sebagai dasar perbaikan lain.
- Commit ini hanya menambah `point.md`, tidak mencampur kode.

## Perbaikan P1-01 bagian produk — 2026-12-13 17:55

**Tujuan:** Mencegah edit produk hilang saat sync (lost update) pada cabang update dan insert produk.
**Putusan:**
- Owner menyetujui scope: `lib/core/local_db/local_db_products.dart` dan `lib/services/sync_runner_push.dart`, produk saja.
- Dipilih compare-and-set: tandai synced hanya jika baris lokal belum berubah sejak snapshot (satu transaksi SQLite). Jika berubah, `is_synced` tetap 0 dan dikirim ulang siklus berikutnya.
- Ditemukan dan ikut diperbaiki: cabang update menulis ulang baris dengan `replace`, sehingga `client_uuid` jadi NULL dan penghapusan saat push (`is_deleted = 1`) ditimpa menjadi aktif kembali.
- Ditolak: menulis ulang seluruh baris dari snapshot (menyebabkan dua masalah di atas). Ditolak juga: menambah kolom versi/updated_at, karena butuh migrasi skema dan tidak diperlukan untuk kasus ini.
**Belum:**
- Duplikasi saat retry: `client_uuid` di server NULL untuk 82/82 produk. Perlu cek skema Supabase: apakah kolom ada dan apakah nilai dari payload insert tersimpan. Tanpa itu, probe idempotensi tidak berguna.
- Jika edit terjadi saat insert produk negatif, baris lokal dipindah ke ID server dengan `is_synced = 0`. Foto yang sudah terunggah bisa dobel jika `image_url` belum tercatat lokal (kemungkinan kecil, belum diukur).
- `_pushCategories`, `sync_runner_expenses_push.dart` (kategori, item, pengeluaran) masih pola lama.
- Belum ada CI atau tes manual untuk commit `9daced0`.
**Berkas:**
- `lib/core/local_db/local_db_products.dart` (diubah, 350 baris, commit `9daced0`)
- `lib/services/sync_runner_push.dart` (diubah, 482 baris, commit `9daced0`)
- `BUG_TRACKER.md` (diubah, status P1-01 jadi PERLU VERIFIKASI)
**Langkah berikutnya:**
1. Cek hasil CI untuk `9daced0`.
2. Owner tes manual: edit produk saat sync berjalan (jaringan lambat), pastikan edit tidak hilang di lokal dan server.
3. Owner tes manual: hapus produk saat sync berjalan, pastikan penghapusan tetap ada.
4. Owner cek skema Supabase `products.client_uuid` (kolom ada? terisi setelah insert?).
**Catatan:**
- Verifikasi sesi ini hanya statis. Flutter tidak dijalankan (AI_RULES §14).
- Repo sempat ditolak proxy saat push. Diselesaikan dengan menambahkan repo ke sesi dengan akses push.
- Peringatan "repository moved" ke `NatunaPOS` tidak mengubah push.

## Perbaikan jalur edit produk (duplikat dari edit) — 2026-12-13 18:55

**Tujuan:** Mencegah produk yang diedit sebelum sync selesai kehilangan `client_uuid`, yang membuat retry menghasilkan duplikat.
**Putusan:**
- Owner menyetujui: ubah `lib/services/supabase_service_data.dart` (fungsi `updateProduct`) dan tambah satu metode di `lib/core/local_db/local_db_products.dart`.
- Ditolak: memperbaiki lewat `upsertProduct` dengan menambah `clientUuid` dari baris lama. Alasan: harus membaca baris dulu dan rawan race; metode baru yang hanya menyentuh kolom yang diedit lebih sederhana.
- Perubahan perilaku: `is_deleted` dan `sync_rejected` tetap direset ke 0 (sama seperti replace lama). Hanya `client_uuid` yang kini dipertahankan.
**Bukti:**
- Server: id 171 "Natuna Tes 321" dengan `client_uuid` NULL, dibuat dari produk yang sudah ada.
- Server: id 170 bernama "Natuna Tes 2" saat dibuat, kemudian diubah namanya menjadi "Natuna Tes 23" dan `client_uuid`-nya tetap terisi.
- Kode lama: `updateProduct` memanggil `upsertProduct` (replace) tanpa `clientUuid`.
**Belum:**
- Duplikat di server (id 171) belum dihapus. Keputusan menghapus atau mempertahankan baris ada di owner.
- Tes manual belum dilakukan: edit produk yang baru dibuat sebelum sync, lalu tutup aplikasi, lalu cek server.
- Jalur retry setelah gagal di tengah jalan belum diuji.
**Berkas:**
- `lib/core/local_db/local_db_products.dart` (diubah, 380 baris, commit `545f7ed`)
- `lib/services/supabase_service_data.dart` (diubah, 256 baris, commit `545f7ed`)
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Cek hasil CI untuk `545f7ed`.
2. Owner tes manual: buat produk, edit sebelum sync selesai, tutup aplikasi, cek server; pastikan tidak ada baris baru dengan NULL.
3. Owner putuskan nasib id 171 di Supabase: hapus atau pertahankan.
**Catatan:**
- Verifikasi di sesi ini statis. Flutter tidak dijalankan (AI_RULES §14).
- Tes kedua di perangkat (edit produk yang sudah synced) belum dilakukan; jalurnya berbeda dan tidak dicakup perubahan ini.

## P1-01 jalur produk ditutup — 2026-12-13 19:03

**Tujuan:** Mencatat hasil uji owner dan status P1-01.
**Putusan:**
- Owner konfirmasi 2026-12-13 19:02: semua tes lolos dan CI hijau. Daftar tes tidak dicatat terpisah.
- P1-01 ditutup untuk jalur produk (update, insert, dan edit). Status SELESAI dengan bukti commit `9daced0` dan `545f7ed`.
- Sisa P1-01 belum ditutup: kategori (`_pushCategories`) dan pengeluaran (`sync_runner_expenses_push.dart`) masih pola lama.
**Belum:**
- Duplikat lama di server (id 171, "Natuna Tes 321", `client_uuid` NULL). Hapus atau pertahankan: keputusan owner.
- Kategori dan pengeluaran: butuh persetujuan owner untuk scope berikutnya.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P1-01 jadi SELESAI untuk jalur produk; ringkasan P1 jadi 4 belum, 4 selesai.
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Owner putuskan id 171 di Supabase.
2. Owner putuskan apakah kategori dan pengeluaran dikerjakan sebagai bug berikutnya.
**Catatan:**
- Tes yang dijalankan owner tidak tercatat per nama. Jika butuh bukti terpisah untuk audit, owner perlu menulis daftar tesnya.

## Lost-update kategori + catatan penghapusan id 171 — 2026-12-13 19:20

**Tujuan:** Menutup lost-update di sync kategori, sesuai persetujuan owner (tanpa skema Supabase, tanpa pengeluaran).
**Putusan:**
- Owner: id 171 di Supabase sudah dihapus (dikerjakan owner, bukan dari sesi ini).
- Disetujui: ubah `_pushCategories` (`lib/services/sync_runner_push.dart`) dan tambah `markCategoryPushed` serta parameter `snapshot` di `replaceCategoryAndRemapProducts` (`lib/core/local_db/local_db_categories.dart`).
- Ditolak: menambah kolom `client_uuid` untuk kategori dalam sesi ini. Alasan: butuh perubahan skema Supabase dan persetujuan terpisah.
- Pengeluaran (`sync_runner_expenses_push.dart`) belum disentuh. Perlu persetujuan scope sendiri, dan file itu sudah 447 baris.
**Belum:**
- Kategori: duplikat saat retry belum ditangani. Tanpa `client_uuid` dan tanpa unique `(user_id, name)`, probe hanya berdasarkan nama.
- Kategori: edit (`updateCategory` di `supabase_service_data.dart` baris 70) masih memakai `upsertCategory`, yang mereset `is_deleted`. Tidak menyebabkan duplikat, tapi belum diperbaiki.
- Pengeluaran: tiga jalur push masih pola lama.
- Tes manual untuk kategori belum dilakukan. Commit `7137075` belum punya hasil CI.
**Berkas:**
- `lib/core/local_db/local_db_categories.dart` (diubah, 211 baris, commit `7137075`)
- `lib/services/sync_runner_push.dart` (diubah, 483 baris, commit `7137075`)
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Cek hasil CI untuk `7137075`.
2. Owner tes manual kategori: ubah nama kategori saat sync berjalan, pastikan nama baru tidak hilang.
3. Owner putuskan apakah pengeluaran dikerjakan sebagai sesi berikutnya, dengan scope yang disetujui.
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## CI kategori hijau, temuan pengeluaran, usulan scope — 2026-12-13 19:15

**Tujuan:** Mencatat hasil CI kategori, dan menyiapkan scope pengeluaran untuk persetujuan.
**Putusan:**
- Owner: CI hijau untuk `7137075`. Tes manual kategori dan pengeluaran dijadwalkan setelah pengeluaran selesai.
- Owner menjawab "Ya" untuk mengerjakan pengeluaran. Scope pengeluaran belum disetujui. Lihat usulan di bawah.
- P1-06 diturunkan menjadi TIDAK TERJANGKAU: tidak ada jalur edit pengeluaran di `expense_service.dart` (hanya buat dan void).
- Temuan baru P1-09: void pengeluaran yang masuk saat insert sync bisa hilang di server (`replaceExpenseId` menandai synced tanpa memeriksa `is_deleted`).
**Usulan scope (belum disetujui):**
- Tahap A: lost-update untuk `expense_categories` dan `expense_items` (pola sama seperti kategori), plus P1-09 lewat compare-and-set di `replaceExpenseId`. Berkas: `lib/services/sync_runner_expenses_push.dart` (447 baris, perubahan sekitar 30 baris, masih di bawah 500), `lib/core/local_db/local_db_expense_categories.dart` (144), `lib/core/local_db/local_db_expense_items.dart` (161), `lib/core/local_db/local_db_expenses.dart` (133).
- Tahap B: tidak diusulkan sekarang. Tidak ada jalur edit pengeluaran, jadi tidak ada yang perlu diperbaiki di sisi edit.
- Tidak mengubah skema Supabase. Probe pengeluaran berbasis kombinasi field, tidak ada `client_uuid`; kelemahan itu dicatat, tidak diubah di tahap ini.
**Belum:**
- Persetujuan owner untuk scope tahap A.
- Hasil CI untuk tahap A nanti.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P1-06 jadi TIDAK TERJANGKAU, P1-09 ditambahkan, ringkasan P1 jadi 9 total, 5 belum, 4 selesai.
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Owner setuju atau ubah scope tahap A.
2. Setelah disetujui, kerjakan tahap A, commit, push, lalu tunggu CI.
3. Owner tes: ubah nama kategori dan item saat sync, buat pengeluaran lalu void saat sync.
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## Tahap A pengeluaran selesai (kode) — 2026-12-13 19:25

**Tujuan:** Menutup lost-update kategori dan item pengeluaran, dan P1-09 (void hilang), sesuai persetujuan owner.
**Putusan:**
- Owner menyetujui tahap A: `local_db_expense_categories.dart`, `local_db_expense_items.dart`, `local_db_expenses.dart`, `sync_runner_expenses_push.dart`. Tanpa skema Supabase.
- Dipilih: compare-and-set untuk kategori dan item; untuk `replaceExpenseId`, cukup cek `is_deleted` saat itu juga (dalam satu transaksi), karena pengeluaran tidak bisa diedit.
- Ditolak: menambah `client_uuid` untuk pengeluaran, kategori, atau item dalam sesi ini. Butuh perubahan skema dan persetujuan terpisah.
- Dihapus: `deleteExpenseCategoryLocal` dan `deleteExpenseItemLocal`, karena tidak dipakai lagi setelah perubahan.
- P1-06 tetap TIDAK TERJANGKAU. Tidak ada jalur edit pengeluaran, jadi tidak diubah.
**Belum:**
- Tes manual dan CI untuk `a840444`. Hasil CI akan diminta owner.
- Duplikat saat retry untuk kategori, item, dan pengeluaran: probe masih berbasis nama atau kombinasi field. Belum ditangani.
- Tes yang diusulkan owner: ubah nama kategori dan item saat sync, buat pengeluaran lalu void saat sync.
**Berkas:**
- `lib/core/local_db/local_db_expense_categories.dart` (diubah, 179 baris, `a840444`)
- `lib/core/local_db/local_db_expense_items.dart` (diubah, 196 baris, `a840444`)
- `lib/core/local_db/local_db_expenses.dart` (diubah, 138 baris, `a840444`)
- `lib/services/sync_runner_expenses_push.dart` (diubah, 445 baris, `a840444`)
- `BUG_TRACKER.md` (diubah): P1-09 PERLU VERIFIKASI, P1-01 sisa diperbarui.
**Langkah berikutnya:**
1. Cek CI untuk `a840444`.
2. Owner tes manual (lihat daftar di atas).
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## Tahap A pengeluaran ditutup; P1-10 dibuka — 2026-12-13 19:40

**Tujuan:** Mencatat hasil CI dan tes manual untuk `a840444`, dan memisahkan sisa duplikat dari P1-01.
**Putusan:**
- Owner: CI hijau dan tes manual lolos untuk `a840444` (19:38).
- P1-09 (void pengeluaran hilang) ditutup: SELESAI dengan bukti `a840444`.
- P1-01 ditutup untuk lost-update di produk, kategori, item, dan pengeluaran. Bukti: `9daced0`, `545f7ed`, `7137075`, `a840444`; CI hijau dan tes lolos.
- Sisa duplikat saat retry untuk kategori, item, dan pengeluaran (tanpa `client_uuid`) dipindah ke P1-10 dan berstatus BELUM. Perbaikannya butuh perubahan skema Supabase, jadi butuh persetujuan owner.
- Ditolak: memasukkan perbaikan skema ke sesi ini tanpa persetujuan.
**Belum:**
- P1-10: keputusan owner apakah kolom `client_uuid` ditambahkan untuk kategori, item, dan pengeluaran.
- P1-05, P1-06 (tidak terjangkau), P1-07, P1-08 tetap BELUM.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P1-09 SELESAI, P1-01 SELESAI (lost-update), P1-10 ditambahkan, ringkasan P1 jadi 10 total, 5 belum, 5 selesai.
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Owner putuskan apakah P1-10 (skema `client_uuid` untuk kategori, item, pengeluaran) dikerjakan.
2. Jika ya, ajukan scope skema dan file sebelum mengedit.
**Catatan:**
- Hasil CI dan tes manual berasal dari konfirmasi owner. Daftar tes tidak dicatat per nama.

## P1-06 ditutup, P1-08 dikerjakan — 2026-12-13 20:22

**Tujuan:** Menjalankan persetujuan owner (20:20): P1-06 ditutup tanpa kode, P1-08 dihapus dari kode.
**Putusan:**
- P1-06 DITUTUP sebagai tidak terjangkau. Tidak ada jalur edit pengeluaran di `expense_service.dart`. Tanpa perubahan kode.
- P1-08: metode `clearAllData` dihapus di `lib/core/local_db.dart`, commit `2536ca0`. Pencarian di `lib` dan `test` tidak menemukan pemanggil. Tracker mencatat "caller belum diketahui", dan sekarang sudah dijawab: tidak ada pemanggil.
- Alasan menghapus: metode ini kode mati. Menghapusnya tidak mengubah perilaku aplikasi.
- Ditolak: memperbaiki P1-08 dengan memeriksa `countPendingSync` dan mereset watermark. Tidak dilakukan karena tidak ada yang memanggil metodenya.
**Belum:**
- Hasil CI untuk `2536ca0`. P1-08 tetap PERLU VERIFIKASI sampai ada.
- P1-05, P1-07, P1-10: butuh perubahan skema Supabase, menunggu persetujuan owner. Urutan yang disetujui: P1-05 setelah P1-06 dan P1-08.
**Berkas:**
- `lib/core/local_db.dart` (diubah, 244 baris, commit `2536ca0`)
- `BUG_TRACKER.md` (diubah): P1-06 DITUTUP, P1-08 PERLU VERIFIKASI
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Cek CI untuk `2536ca0`.
2. Ajukan scope untuk P1-05 (RPC di Supabase dan perubahan `_pushTransactions`) sebelum mengedit.
**Catatan:**
- `local_db.dart` masih punya satu baris kosong berlebih sebelum penutup kelas. Tidak mengubah perilaku, belum dirapikan.

## P1-08 ditutup — 2026-12-13 20:23

**Tujuan:** Mencatat hasil CI untuk `2536ca0`.
**Putusan:**
- Owner: CI hijau untuk `2536ca0` (20:22).
- P1-08 SELESAI dengan bukti commit `2536ca0`, CI hijau, dan pencarian pemanggil yang kosong di `lib` dan `test`.
- Ringkasan P1: 10 total, 4 belum (P1-05, P1-06 tidak terjangkau, P1-07, P1-10), 6 selesai.
**Belum:**
- P1-05: scope belum disetujui. Akan dibahas dulu setelah pembacaan kode.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P1-08 SELESAI, ringkasan P1 diperbarui.
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Baca kode P1-05 (read-only) dan ajukan scope untuk persetujuan.

## P1-05: transaksi atomik lewat RPC — 2026-12-13 20:30

**Tujuan:** Mencegah header transaksi tersimpan di server tanpa item (partial write).
**Putusan:**
- Owner setuju scope: `_pushTransactions` memakai RPC atomik; fallback FK dihapus.
- Owner menjalankan SQL fungsi `upsert_transaction_with_items` di Supabase (20:26). Dibuat dengan `SECURITY INVOKER` supaya RLS berlaku. Fungsi menolak transaksi tanpa item dengan kode `22000`.
- Ditolak: membuat tabel terpisah atau mengubah struktur transaksi. Tidak perlu, cukup satu fungsi.
- Dihapus: `_isFkError`, karena tidak ada FK dari `transaction_items` ke `products` (tercatat di tracker).
**Belum:**
- CI untuk `9060fa3`.
- Tes manual: transaksi normal dan void, lalu cek server bahwa header dan item muncul bersamaan.
- Asumsi kolom: fungsi menganggap semua kolom payload ada di `transactions` dan `transaction_items`. SQL sudah berjalan tanpa error, tapi jalur insert belum dibuktikan dari app.
- Probe transaksi lama (waktu dan total, P2-08) belum diperbaiki.
**Berkas:**
- `lib/services/sync_runner_push.dart` (diubah, 445 baris, commit `9060fa3`)
- `BUG_TRACKER.md` (diubah): P1-05 PERLU VERIFIKASI
- `point.md` (diubah, entri ini)
- Supabase: fungsi `upsert_transaction_with_items` (dibuat oleh owner, di luar repo)
**Langkah berikutnya:**
1. Cek CI untuk `9060fa3`.
2. Tes manual: buat transaksi, sync, cek server. Jalankan cek item-kosong di SQL (0 baris).

## P1-05 ditutup — 2026-12-13 20:45

**Tujuan:** Mencatat hasil CI dan tes untuk `9060fa3`.
**Putusan:**
- Owner: CI hijau dan tes lolos untuk `9060fa3` (20:43).
- P1-05 SELESAI dengan bukti commit `9060fa3`, CI hijau, dan konfirmasi owner.
- Ringkasan P1: 10 total, 3 belum (P1-06 tidak terjangkau, P1-07, P1-10), 7 selesai.
**Belum:**
- P1-07 (riwayat void): butuh tabel baru di Supabase dan persetujuan scope.
- P1-10 (duplikat saat retry): butuh kolom `client_uuid` di tiga tabel dan persetujuan scope.
- Probe transaksi lama (P2-08) belum diperbaiki.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P1-05 SELESAI, ringkasan P1 diperbarui.
- `point.md` (diubah, entri ini)
**Langkah berikutnya:**
1. Owner pilih: P1-07 atau P1-10 berikutnya.
2. Ajukan scope dan SQL untuk persetujuan sebelum mengedit.

## P1-10 dipersempit; pengeluaran tahap 1 dihentikan — 2026-12-13 20:50

**Tujuan:** Memutuskan apakah tahap pengeluaran P1-10 dilanjutkan, dan seberapa lebar P1-10 seharusnya.
**Putusan:**
- Owner setuju: berhenti di tahap ini. Kode pengeluaran tidak diubah, versi database lokal tetap 26.
- Alasan: `pushExpenses` sudah punya probe kombinasi field (created_at_local, amount, created_by, item_name, category_name, is_active). Nama item dan kategori pengeluaran tidak bisa diedit, jadi probe itu stabil. `client_uuid` untuk pengeluaran hanya menambah sedikit perlindungan.
- Ditolak: menambah `client_uuid` ke pengeluaran sekarang. Butuh migrasi SQLite 26 ke 27 di semua perangkat kasir, dan migrasi itu belum pernah diuji di perangkat.
- P1-10 dipersempit ke kasus edit nama saat retry untuk kategori dan item. Pengeluaran dikeluarkan dari bug ini.
**Belum:**
- Owner belum memutuskan kapan (atau apakah) kategori dan item mendapat `client_uuid`. Itu perubahan skema dan butuh persetujuan scope.
- Probe transaksi (P2-08) belum disentuh.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P1-10 dipersempit, status tetap BELUM, catatan tentang kolom `expenses.client_uuid`.
- `point.md` (diubah, entri ini).
- Supabase: `expenses.client_uuid uuid` dan index unik `expenses_user_client_uuid_key` sudah dibuat owner (di luar repo). Tidak dipakai kode.
- Kode pengeluaran (`lib/models/expense.dart`, `lib/core/local_db.dart`, `lib/core/local_db/local_db_expenses.dart`, `lib/services/expense_service.dart`, `lib/services/sync_runner_expenses_push.dart`): belum disentuh.
**Langkah berikutnya:**
1. Owner memutuskan apakah P1-10 untuk kategori dan item dikerjakan sekarang atau ditunda. Jika dikerjakan, ajukan scope dulu, termasuk SQL untuk kolom `client_uuid` pada `product_categories` dan item (nama tabel perlu dicek ulang di Supabase sebelum SQL dibuat).
2. Pilihan lain yang belum dibahas: P1-07 (riwayat void) atau P2-08.
**Catatan:** Kolom `expenses.client_uuid` di Supabase bukan bukti bahwa pengeluaran sudah punya perlindungan `client_uuid`. Kode belum memakainya. Jangan menganggap P1-10 untuk pengeluaran sudah ditutup. Statusnya ditutup dari bug ini karena probe kombinasi field, bukan karena `client_uuid`.

## Serah terima: P1-07 di sesi baru — 2026-12-13 20:53

**Tujuan:** Mengerjakan P1-07 (riwayat void hilang) di sesi chat baru.
**Putusan:**
- Owner meminta P1-07 dikerjakan di sesi baru. Sesi ini tidak bisa membuka sesi baru, jadi catatan ini adalah serah terimanya.
- Belum ada scope yang disetujui. Sesi baru harus mengajukan scope dan menunggu persetujuan owner sebelum mengedit (AI_RULES §9). P1-07 menyentuh lebih dari satu file dan butuh tabel baru di Supabase.
- Ditolak: langsung mengedit kode di sesi baru tanpa scope yang disetujui, karena butuh tabel Supabase yang harus dijalankan owner lebih dulu.
**Belum:**
- Scope P1-07 belum diajukan.
- SQL tabel Supabase untuk `voided_open_orders` belum dibuat. Nama kolom dan tipe harus dicek ulang dari `lib/core/local_db*` sebelum SQL dibuat.
- Owner belum menjalankan SQL apa pun untuk P1-07.
**Berkas:**
- `BUG_TRACKER.md` (P1-07 BELUM, baca bagian P1-07).
- `lib/core/local_db*` untuk tabel `voided_open_orders` (belum dibaca di sesi ini).
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Baca `point.md` (entri terakhir), `BUG_TRACKER.md` (P1-07), `AI_RULES.md`, `AGENTS.md`, `CLAUDE.md`.
2. Baca `voided_open_orders` di `lib/core/` dan semua pemakainya (riwayat, laporan, `countPendingSync`).
3. Ajukan scope P1-07 ke owner: tabel Supabase, berkas yang diubah, dan cara tes manual. Tunggu persetujuan.
4. Setelah disetujui, minta owner menjalankan SQL tabel dulu, baru edit kode.
**Catatan:** P1-07 memakai pola pengiriman yang berbeda dari produk dan kategori. Jangan menyalin pola itu tanpa membaca kodenya dulu. Flutter tidak bisa dijalankan di sandbox, jadi bukti hanya dari CI dan tes owner.

## Implementasi P1-07 — 2026-12-13 21:45

**Tujuan:** Riwayat void order terbuka tersinkron ke server dan kembali setelah reinstall (P1-07).
**Putusan:** Owner menyetujui rekomendasi: (1) `client_uuid` untuk riwayat void, (2) pull ikut P1-07, (3) baris yang ditolak server ditandai `sync_rejected` dan tidak dihitung di pending.
**Deviasi dari scope:** Pull memakai batas 500 baris terbaru per siklus (`order voided_at desc`), bukan watermark. Alasan: tabel server tidak punya `updated_at`, dan insert-ignore berbasis `client_uuid` membuat pull ulang aman. Biaya: 500 insert per siklus sync.
**Berkas:**
- `lib/core/local_db/local_db_voided_open_orders.dart` (diubah): migrasi v27, sync methods, `skipSync`.
- `lib/core/local_db.dart` (diubah): versi 27, `_createDB` dan `_upgradeDB`, `countPendingSync`.
- `lib/core/local_db/local_db_open_orders.dart` (diubah): `client_uuid` di void.
- `lib/models/voided_open_order.dart` (diubah): `clientUuid`, `fromServer`.
- `lib/services/sync_runner.dart` (diubah): push dan pull void order.
- `lib/services/sync_runner_open_orders.dart` (diubah): `pushVoids`, `pullVoids`.
- `BUG_TRACKER.md` (diubah): P1-07 jadi PERLU VERIFIKASI.
**Belum:** CI belum dicek. Tes manual belum dijalankan. `flutter analyze` tidak bisa dijalankan di sandbox.
**Langkah berikutnya:**
1. Cek hasil GitHub Actions untuk commit ini.
2. Tes manual: void pesanan, sync, cek satu baris di Supabase dengan `select client_uuid, count(*) from voided_open_orders group by client_uuid having count(*) > 1;` (harus kosong).
3. Tes reinstall: riwayat void harus kembali setelah login.
4. Jika lolos, owner mengubah P1-07 jadi SELESAI dengan bukti commit dan hasil tes.
**Catatan:** Policy Supabase dibuat dengan pola `users_own_data` dari `open_orders` (`for all to authenticated`, `auth.uid() = user_id`). RLS aktif. Tanpa policy, semua push ditolak.

## P1-07 selesai — 2026-12-14 13:10

**Putusan:** P1-07 ditandai SELESAI (konfirmasi owner 2026-12-14). Bukti: commit `c7181e4`, CI hijau, query duplikat `client_uuid` di Supabase kosong, dan riwayat void kembali setelah reinstall.
**Belum:** Pull hanya mengambil 500 void terbaru. Void yang lebih lama dari itu tidak kembali setelah reinstall. Keputusan untuk mengatasinya belum diambil; ini bukan bagian P1-07.
**Berkas:** `BUG_TRACKER.md` (diubah, P1-07 jadi SELESAI), `point.md` (diubah, entri ini).
**Langkah berikutnya:** Owner memutuskan apakah batas 500 perlu dinaikkan atau diganti pull berbasis watermark (perlu kolom `updated_at` di server). Sampai diputuskan, tidak ada pekerjaan lanjutan untuk P1-07.
**Catatan:** Remote `origin` sudah pindah ke `https://github.com/ajat888/NatunaPOS.git` (huruf besar). Push berhasil ke URL lama, tetapi origin sebaiknya diperbarui.

## P1-10: scope disetujui — 2026-12-14 13:30

**Tujuan:** Menghapus duplikasi saat retry untuk kategori dan item (P1-10).
**Putusan:** Owner memilih (1) kerjakan scope penuh, bukan tutup dengan risiko; (2) probe berbasis nama dihapus seluruhnya, diganti `client_uuid`. Pengeluaran sebagai transaksi tetap di luar bug ini.
**Scope tabel server:** `categories` (kategori produk), `expense_categories`, `expense_items`. Ketiganya dapat kolom `client_uuid` dan unique `(user_id, client_uuid)`.
**Belum:** SQL server belum dijalankan owner. Kode belum diubah. Migrasi lokal v28 belum dibuat.
**Berkas (belum disentuh):** `lib/core/local_db.dart` (v28), `lib/core/local_db/local_db_categories.dart`, `local_db_expense_categories.dart`, `local_db_expense_items.dart`, `lib/models/category.dart`, `lib/models/expense_category.dart`, `lib/models/expense_item.dart`, `lib/services/sync_runner_push.dart` (probe kategori produk, baris ~97), `lib/services/sync_runner_expenses_push.dart` (probe kategori dan item, baris ~100, 135, 219, 262), `test/models_test.dart`.
**Langkah berikutnya:**
1. Owner menjalankan SQL di Supabase: `alter table categories add column if not exists client_uuid text;` dan sama untuk `expense_categories`, `expense_items`; lalu `create unique index ... on <tabel>(user_id, client_uuid);` untuk ketiganya. Verifikasi tipe `user_id` dulu.
2. Owner konfirmasi SQL berhasil.
3. Baru migrasi v28 lokal dan perubahan kode.
4. Tes manual: buat kategori offline, ubah nama sebelum sync, sync, cek di server hanya satu baris. Ini tidak mereproduksi crash di tengah sync; catat sebagai keterbatasan.
**Catatan:** Crash di antara insert server dan penandaan lokal tidak bisa direproduksi di HP. Tes manual hanya membuktikan jalur ganti nama tidak menduplikasi.

## P1-10 kode ditulis — 2026-12-14 13:55

**Putusan:** Scope penuh, probe nama dihapus (owner, 2026-12-14). SQL server sudah dijalankan owner dan berhasil (`Success. No rows returned`).
**Belum:** CI belum dicek. Tes manual belum dijalankan. Status tetap PERLU VERIFIKASI sampai ada bukti.
**Berkas (diubah):**
- `lib/core/local_db/local_db_client_uuid.dart` (dibuat): `addClientUuidColumns` (migrasi dan backfill), `resolveClientUuid` (upsert membawa UUID dari baris yang ada).
- `lib/core/local_db.dart`: versi 28, panggilan di `_createDB` dan `_upgradeDB`.
- `lib/core/local_db/local_db_categories.dart`, `local_db_expense_categories.dart`, `local_db_expense_items.dart`: upsert memakai `resolveClientUuid`.
- `lib/models/category.dart`, `expense_category.dart`, `expense_item.dart`: field `clientUuid` (opsional), `fromDb`, `toDb`, `copyWith`.
- `lib/services/sync_runner_push.dart` (kategori produk): probe `client_uuid`, insert menyertakan UUID, swap membawa UUID.
- `lib/services/sync_runner_expenses_push.dart` (kategori dan item pengeluaran): probe `client_uuid` di probe awal dan recovery, insert menyertakan UUID, swap membawa UUID.
- `test/models_test.dart`: tes round trip `clientUuid` dan `copyWith`.
- `BUG_TRACKER.md`: P1-10 jadi PERLU VERIFIKASI.
**Langkah berikutnya:**
1. Cek CI untuk commit ini.
2. Tes manual A: buat kategori produk baru offline, ubah namanya, sync. Di Supabase: `select client_uuid, name from categories where client_uuid is not null order by id desc limit 5;` harus satu baris per kategori.
3. Tes manual B: sama untuk kategori pengeluaran dan item pengeluaran.
4. Tes manual C: buka aplikasi dengan versi lama terpasang lalu update. Migrasi v28 harus berjalan tanpa error dan data lama tetap ada.
5. Jika lolos, owner mengubah P1-10 jadi SELESAI dengan bukti commit dan tes.
**Catatan:**
- Crash di antara insert server dan penandaan lokal tidak bisa direproduksi di HP. Tes A hanya membuktikan jalur ganti nama tidak menduplikasi.
- Kode tidak bisa dikompilasi di sandbox. Error compile kemungkinan ada dan akan terlihat di CI.
- Probe kategori produk sebelumnya menelan error probe dan tetap insert. Sekarang aman karena UNIQUE `(user_id, client_uuid)`: insert duplikat gagal, dan sync berikutnya memakai probe UUID.

## P1-10 selesai — 2026-12-14 20:35

**Putusan:** P1-10 SELESAI (konfirmasi owner 2026-12-14: semua tes lolos). Bukti: commit `85144bd`.
**Belum:** Semua P1 sudah tertutup. Tersisa P2-01..P2-11 dan P3-01..P3-05 (lihat BUG_TRACKER.md). Batas 500 void di P1-07 belum masuk tracker sebagai bug terpisah.
**Berkas:** `BUG_TRACKER.md` (diubah: P1-10 jadi SELESAI).
**Langkah berikutnya:** Owner memutuskan urutan P2. Rekomendasi sebelumnya: P2-02, P2-05, lalu P2-01, P2-06, P2-04.
**Catatan:** Belum ada bukti CI untuk `85144bd` dari sisi Claude; konfirmasi owner hanya menyebut tes lolos.

## Lanjut P2 utama: scope diajukan — 2026-12-14 20:40

**Putusan:** CI `85144bd` hijau (konfirmasi owner). Owner ingin perbaikan utama dulu agar aplikasi bisa dipakai. Scope belum disetujui; belum ada perubahan kode.
**Belum:** (1) P2-04 disetujui atau belum. (2) P2-10: pilihan strategi nota belum diputuskan.
**Temuan P2-04:** `pos_payment_dialog.dart` menghitung `_grandTotal` dari snapshot `widget.order` dan `_auto`. `supabase_service_data.dart` `payOpenOrder` dan `payPartialOpenOrder` menghitung ulang dari DB. Kalau pesanan berubah antara dialog dibuka dan BAYAR ditekan, total tersimpan berbeda dari total yang dilihat kasir. `cashReceived` dan `changeAmount` dari UI tidak divalidasi terhadap total baru.
**Temuan P2-10:** `nextNotaNo` hanya membaca transaksi lokal di perangkat. Dua perangkat offline bisa menghasilkan nomor yang sama. Unique di server hanya mendeteksi, belum mencegah. Struk yang sudah tercetak tidak bisa diubah. Pilihan format nota adalah keputusan bisnis.
**Langkah berikutnya:** Setelah owner menyetujui scope P2-04, kirim total UI dan subtotal ke service, hitung ulang, dan tolak jika berbeda tanpa menulis apa pun ke DB. Setelah owner memutuskan strategi nota, susun scope P2-10 dan SQL unique index.

## P2-04 kode ditulis — 2026-12-14 21:05

**Putusan:** Owner menyetujui scope P2-04 (20:45). Owner juga memilih P2-10 dengan format nota lama + unique server (20:45).
**Belum:** CI belum dicek untuk commit P2-04. Tes manual belum dijalankan. Risiko P2-10 (lihat di bawah) belum diterima secara tertulis oleh owner.
**Berkas (diubah):** `lib/services/supabase_service_data.dart` (`payOpenOrder` dan `payPartialOpenOrder`: parameter `expectedTotal`, cek sebelum penulisan DB), `lib/screens/pos/pos_payment_dialog.dart` (kirim `_grandTotal`), `BUG_TRACKER.md` (P2-04 jadi PERLU VERIFIKASI).
**Verifikasi yang sudah dilakukan:** Split bill memakai `virtualOrder` dari item terpilih, jadi total dialog sama dengan total service. Input diskon otomatis di dialog dan service sama (`qtyByProductFromLines`).
**Langkah berikutnya:** (1) Cek CI untuk commit P2-04. (2) Tes manual: buka pembayaran, lalu tambah atau ubah item dari perangkat lain atau dengan cara lain, lalu tekan BAYAR. Harus muncul pesan "Pesanan berubah sejak pembayaran dibuka" dan tidak ada transaksi baru. (3) Tes normal dan split bill harus tetap berhasil. (4) Setelah lolos, P2-04 jadi SELESAI.
**Risiko P2-10 yang belum diterima tertulis:** Opsi "format lama + unique server" tidak mencegah dua perangkat offline memakai nomor yang sama. Saat sync, transaksi kedua ditolak oleh unique constraint. Struk sudah tercetak dengan nomor itu, dan transaksi itu bisa tidak pernah masuk ke server. Ini kehilangan data, bukan hanya tampilan. Keputusan ini perlu konfirmasi eksplisit dari owner sebelum SQL dijalankan.

## P2-10: keputusan owner dan celah yang masih ada — 2026-12-14 21:15

**Putusan:** Owner memilih format nota lama, karena kasir hanya satu perangkat. Alternatif prefix perangkat tidak dipilih.
**Temuan baru:** Satu perangkat tetap bisa bentrok. `nextNotaNo` membaca transaksi lokal. Kalau aplikasi di-reinstall lalu dipakai saat offline, data lokal kosong, nomor mulai dari awal, dan saat sync nomor itu bisa sama dengan nota server dari hari yang sama. Transaksi kedua ditolak unique constraint dan bisa hilang. Pull transaksi memakai watermark, jadi data baru kembali setelah online dan pull selesai.
**Belum:** Owner belum memilih mitigasi untuk celah reinstall-offline. Unique server belum dijalankan.
**Pilihan yang sedang diajukan:** (a) blokir pembayaran sampai pull transaksi awal selesai, plus unique server sebagai deteksi; (b) ganti ke prefix perangkat.
**Langkah berikutnya:** Setelah owner memilih, susun scope P2-10 dan SQL unique `(user_id, nota_no)` di `transactions`. Cek dulu duplikat yang sudah ada.

## P2-10: format nota baru dipilih — 2026-12-14 21:30

**Putusan:** Owner memilih format `NTN-YYYYMMDD-ID-NNNN` dengan ID acak sekali saat instalasi (21:25). Alternatif kode tetap yang diketik ditolak karena tidak aman saat reinstall atau dua perangkat.
**Belum:** (1) Owner belum memutuskan soal Android backup. `AndroidManifest.xml` tidak mengatur `allowBackup`, sehingga default-nya true. SharedPreferences (tempat AppSettings) bisa dipulihkan setelah reinstall, sehingga ID lama kembali dan bentrok lagi. Pilihan: (a) `allowBackup="false"` di manifest, akibatnya pengaturan toko dan MAC printer tidak ikut pulih; (b) backup rules yang mengecualikan file ID, lebih banyak kode. (2) Scope belum disetujui. (3) SQL unique belum dijalankan.
**Temuan kode:** `nextNotaNo` di `local_db_transactions.dart` (baris ~50-70) membaca prefix `NTN-tanggal-` dan memakai `substring`; format baru akan merusak parsing. `printer_receipt.dart` baris ~103 punya fallback `NTN-$dateFmt-$seq` yang harus ikut diubah. Pencarian lain: `supabase_service_data.dart` (dua pemanggilan `nextNotaNo`), `sync_runner_push.dart` (kirim `nota_no`), `sync_runner_pull.dart` (baca `nota_no`).
**Langkah berikutnya:** Owner memilih opsi backup. Lalu saya ajukan scope lengkap: ID acak di AppSettings, nextNotaNo baru, fallback struk, SQL unique, dan tes reinstall dengan cloud backup aktif.

## P2-10 kode ditulis — 2026-12-14 21:50

**Putusan:** Scope disetujui owner (21:45). Format `NTN-YYYYMMDD-<ID>-NNNN`, ID acak 6 karakter per instalasi, `allowBackup=false`.
**Belum:** CI belum dicek. SQL unique belum dijalankan. Tes manual belum dijalankan.
**Berkas (diubah):** `lib/services/app_settings.dart` (`installId()`, kunci `natunapos_install_id`), `lib/core/local_db/local_db_transactions.dart` (`nextNotaNo(day, installId)`), `lib/services/supabase_service_data.dart` (dua pemanggilan), `android/app/src/main/AndroidManifest.xml` (`allowBackup="false"`), `BUG_TRACKER.md` (P2-10 jadi PERLU VERIFIKASI).
**Belum disentuh:** `printer_receipt.dart` fallback sengaja dibiarkan (hanya untuk transaksi lama tanpa nomor).
**Langkah berikutnya:**
1. Owner jalankan `select user_id, nota_no, count(*) from transactions group by 1, 2 having count(*) > 1;`. Kalau kosong, jalankan `create unique index if not exists transactions_user_nota_no on public.transactions (user_id, nota_no);`. Kalau tidak kosong, berhenti dan kirim hasilnya.
2. Cek CI untuk commit P2-10.
3. Tes manual: (a) jual satu pesanan, nomor harus `NTN-...-<ID>-0001`; (b) uninstall, install ulang, jual saat offline, ID harus berbeda dan nomor 0001; (c) sync, kedua transaksi masuk server; (d) pengaturan toko kosong setelah reinstall (diharapkan).
4. Jika lolos, P2-10 jadi SELESAI.
**Catatan:** Tidak ada test unit untuk `installId` dan `nextNotaNo` karena butuh SharedPreferences dan SQLite. Verifikasi hanya lewat CI dan tes manual.

## P2-10 format dibatalkan — 2026-12-14 21:55

**Putusan:** Owner membatalkan format `NTN-YYYYMMDD-<ID>-NNNN` dan mengusulkan `NTN-<kode acak 6 karakter>`. Commit `b471d93` sudah di-revert dengan `ccf7b34`. Status P2-10 di tracker kembali TERKONFIRMASI.
**Belum:** Owner belum memilih apakah nomor urut tetap dipakai.
**Risiko kode acak tanpa nomor urut:** dengan 6 karakter alfanumerik ada sekitar 2,2 miliar kemungkinan. Peluang tabrakan sekitar 2% untuk 10.000 transaksi dan sekitar 230% (kira-kira 2 tabrakan diharapkan) untuk 100.000 transaksi. Tabrakan berarti unique server menolak transaksi. Dengan 8 karakter, 100.000 transaksi masih sekitar 0,2%.
**Langkah berikutnya:** Owner memilih (a) kode acak per instalasi + nomor urut, yang risikonya paling kecil, atau (b) kode acak per transaksi, dengan risiko di atas.

## P2-10 format dipilih: kode per instalasi + nomor urut — 2026-12-14 22:00

**Putusan:** Owner memilih kode acak per instalasi + nomor urut. Format yang diusulkan: `NTN-<ID 6 karakter>-NNNN`, tanpa tanggal.
**Keputusan turunan:** Nomor urut tidak boleh reset harian, karena tanpa tanggal, `NTN-ID-0001` hari kedua akan bentrok dengan hari pertama. Nomor urut naik terus per instalasi.
**Belum:** Scope baru belum disetujui. Scope lama (ID per instalasi, `allowBackup=false`, SQL unique setelah cek duplikat) tetap berlaku.
**Langkah berikutnya:** Setelah persetujuan, ubah `nextNotaNo` menjadi prefix `NTN-<ID>-` tanpa tanggal, dan nomor urut dihitung dari semua nota dengan prefix itu.

## P2-10 kode ditulis (format tanpa tanggal) — 2026-12-14 22:15

**Putusan:** Scope disetujui owner (22:10). Format `NTN-<ID 6 karakter>-NNNN`, nomor urut naik terus per instalasi.
**Commit:** `081ef2f` (revert dari revert `ccf7b34`, lalu prefix tanpa tanggal). Commit `ccf7b34` dan `4e1adde` tetap di riwayat.
**Belum:** CI belum dicek. SQL unique belum dijalankan. Tes manual belum dijalankan.
**Berkas:** `lib/core/local_db/local_db_transactions.dart` (`nextNotaNo(installId)`), `lib/services/supabase_service_data.dart` (dua pemanggilan), `lib/services/app_settings.dart` (`installId()`), `android/app/src/main/AndroidManifest.xml` (`allowBackup=false`), `BUG_TRACKER.md` (P2-10 PERLU VERIFIKASI).
**Langkah berikutnya:**
1. Owner: `select user_id, nota_no, count(*) from transactions group by 1, 2 having count(*) > 1;` Kalau kosong, `create unique index if not exists transactions_user_nota_no on public.transactions (user_id, nota_no);`
2. Cek CI untuk `081ef2f`.
3. Tes: jual; nomor harus `NTN-<ID>-0001`. Reinstall, jual offline: ID baru, nomor kembali 0001, sync sukses.
**Catatan:** Nota lama format `NTN-YYYYMMDD-NNNN` tidak bentrok dengan prefix baru. Nomor urut kontinu bisa dicari dengan `LIKE` di SQLite tanpa indeks; untuk volume toko kecil ini diterima.

## P2-10 bukti dari data — 2026-12-14 21:10

**Bukti:** CI `081ef2f` hijau (konfirmasi owner). Di server terlihat `NTN-XUTTPT-0001/0002` dan `NTN-T7KZMM-0001/0002`: dua ID berbeda, masing-masing mulai 0001, sesuai harapan setelah reinstall. Cek duplikat nota non-null: tidak ada baris ganda (hanya 84 baris `nota_no` NULL dari transaksi lama, dan unique index mengizinkan NULL ganda).
**Belum:** SQL unique `(user_id, nota_no)` belum dijalankan. Konfirmasi eksplisit owner bahwa tes reinstall (ID baru, sync sukses, pengaturan kosong) lolos belum diterima dalam bentuk tertulis. Hasil tes P2-04 juga belum dikonfirmasi.
**Langkah berikutnya:** Owner menjalankan `create unique index if not exists transactions_user_nota_no on public.transactions (user_id, nota_no);` lalu konfirmasi hasil tes reinstall dan P2-04.

## P2-10 SELESAI — 2026-12-14 21:12

**Putusan:** P2-10 SELESAI. Bukti: CI `081ef2f` hijau; unique index `transactions_user_nota_no` berhasil dibuat owner (21:11); data menunjukkan ID `XUTTPT` sebelum reinstall dan `T7KZMM` sesudah reinstall, masing-masing dengan nomor urut dari 0001, dan keduanya tersinkron.
**Belum:** P2-04 belum dikonfirmasi tesnya. Pengaturan toko kosong dan struk tercetak setelah reinstall belum dikonfirmasi tertulis (tidak menghalangi status P2-10).
**Langkah berikutnya:** Owner mengirim hasil tes P2-04 (perubahan total dari perangkat lain harus menolak pembayaran).

## P2-04 ditutup, P2-10 catatan toko — 2026-12-14 21:20

**Putusan:** Owner menutup P2-04 sebagai SELESAI dengan kode pengaman tetap (commit `304388d`). Alasan: bug hanya terpicu jika pesanan berubah dari perangkat lain, dan AI_RULES §17 menetapkan satu perangkat kasir. Tes tidak bisa dilakukan.
**Koreksi prioritas:** Sebelumnya P2-04 dinilai tinggi. Itu keliru di model satu perangkat. Catat untuk pertimbangan P2 lain: bug yang butuh penulis kedua tidak prioritas di model ini.
**Konfirmasi owner:** Pengaturan toko TIDAK kosong setelah reinstall, karena sudah tersimpan di database dan dipulihkan dari server. Yang hilang hanya data lokal (misalnya MAC printer). Struk belum dicoba setelah perubahan nota.
**Langkah berikutnya:** Owner mencoba mencetak struk dan konfirmasi bahwa nomor nota tampil dengan benar. Setelah itu lanjut ke P2 berikutnya; urutan rekomendasi dicek ulang dengan model satu perangkat.

## Struk P2-10 terkonfirmasi — 2026-12-14 21:28

**Bukti:** Owner mencetak struk: `No. Nota: NTN-JMJXDL-0001`, tampil benar. Format baru berfungsi di printer.
**Status:** P2-10 tetap SELESAI. Tidak ada pekerjaan lanjutan untuk P2-10.
**Langkah berikutnya:** Susun ulang urutan P2 sesuai model satu perangkat (AI_RULES §17).

## P2-02 scope diajukan — 2026-12-14 21:35

**Masalah:** `_pushVoidedTransactions` (`lib/services/sync_runner_voids.dart`) mengirim `update ... eq('id', tx.id)` tanpa `.select()`. Kalau baris tidak ada di server, update tidak mengembalikan error, jadi void ditandai sinkron padahal server tidak berubah.
**Perubahan yang diusulkan:** tambah `.select()`. Jika hasil kosong, anggap gagal: tetap `is_synced = 0` dan tercatat di debugPrint.
**Keputusan yang dibutuhkan owner:** Kalau baris server hilang, apakah void tetap diulang sampai berhasil (sticky, akan terus gagal dan memengaruhi sync) atau ditandai ditolak (`sync_rejected`, tidak terlihat sampai P2-11)?
**Tes manual yang mungkin dilakukan di satu perangkat:** void satu transaksi saat offline, lalu di Supabase hapus baris transaksi itu, lalu sync. Sebelum perbaikan: void tampak sinkron. Sesudah: sync harus menunjukkan kegagalan dan void tetap belum sinkron.
**Berkas:** `lib/services/sync_runner_voids.dart` (satu fungsi). Tidak ada SQL.

## P2-02 kode ditulis — 2026-12-14 21:45

**Putusan:** Owner memilih: baris server hilang diulang sampai berhasil (bukan ditandai ditolak).
**Berkas (diubah):** `lib/services/sync_runner_voids.dart` (commit `c33e608`). `BUG_TRACKER.md` (P2-02 PERLU VERIFIKASI).
**Belum:** CI belum dicek. Tes manual belum dilakukan.
**Langkah berikutnya:**
1. Cek CI untuk `c33e608`.
2. Tes: void satu transaksi saat offline. Di Supabase: `delete from transactions where id = <id transaksi>;`. Lalu sync. Harapannya: sync menunjukkan kegagalan dan void tetap belum sinkron (cek di debugPrint atau status sync).
3. Pulihkan baris itu atau abaikan karena test. Setelah lolos, P2-02 jadi SELESAI.

## P2-02 SELESAI — 2026-12-15 15:58

**Bukti:** CI `c33e608` hijau. Tes manual (void offline, hapus baris server, sync) menunjukkan sync gagal dan void tetap belum sinkron.
**Langkah berikutnya:** Scope P2-06 (satu transaksi gagal menahan sync dan closing).

## P2-06 analisis — 2026-12-15 16:05

**Temuan:** `run()` di `sync_runner.dart`: jika ada kegagalan di fase push mana pun (transaksi, void, produk, kategori, pengeluaran, order terbuka, diskon otomatis), `if (failures > 0) return` melewati pull dan closing. Permanent rejection tidak dihitung sebagai failure, jadi yang memblokir hanya kegagalan non-permanen yang berulang.
**Koreksi:** Tracker meminta kegagalan transaksi tidak boleh memblokir push closing. Itu berisiko: closing dikirim saat transaksinya belum di server, laporan closing jadi tidak lengkap. Gate ini sebaiknya dipertahankan untuk closing.
**Belum:** Belum ada bukti bahwa kegagalan non-permanen berulang pernah terjadi di perangkat ini. P2-06 masih berupa kemungkinan dari kode.
**Pilihan yang diajukan:** (A) Verifikasi dulu: cek status sync di aplikasi dan closing terakhir di Supabase. (B) Jika terbukti, tambah batas percobaan: baris yang gagal non-permanen N kali ditandai ditolak, supaya tidak memblokir selamanya. Dampaknya: kegagalan berulang tersembunyi sampai P2-11. (C) Lepas gate untuk pull saja; manfaatnya kecil di satu perangkat.

## P2-06 verifikasi — 2026-12-15 16:10

**Putusan:** Owner memilih verifikasi dulu sebelum perubahan kode.
**Langkah verifikasi:**
1. Di aplikasi: catat pesan sync yang muncul berulang (gagal, nama langkah, dan jumlah). Tanyakan apakah pesan yang sama muncul beberapa kali tanpa berubah.
2. Di Supabase: `select id, closing_date, created_at from daily_closings order by created_at desc limit 5;` (nama kolom perlu dicek; tabelnya `daily_closings`). Bandingkan dengan tanggal closing yang dilakukan di aplikasi. Kalau ada closing yang belum muncul di server, itu bukti P2-06 terjadi.
3. Di Supabase: `select count(*) from transactions where created_at_local > extract(epoch from now() - interval '1 day') * 1000;` (perkiraan; sesuaikan). Tujuan: memastikan jumlah transaksi server sesuai dengan yang di aplikasi.
**Keputusan setelah hasil:**
- Tidak pernah macet: P2-06 dicatat sebagai risiko kode, tanpa perubahan.
- Macet dan terbukti: tambah batas percobaan (opsi B), dengan scope baru.

## P2-06 bukti live — 2026-12-15 16:05

**Bukti (layar Tentang Aplikasi, versi 1.0.3+4):** Menunggu Sinkron: 1 perubahan. Percobaan Otomatis: gagal 2 dari 5. Error Sync Terakhir: "Sinkronisasi gagal (1 operasi: push produk (1)). Akan dicoba lagi otomatis." Data Ditolak Server: 0. Baris Dilewati: -.
**Owner:** Closing tidak macet, tetapi belum ada closing baru yang tertahan.
**Temuan:** Ada satu produk yang push-nya gagal berulang (non-permanen). Selama itu, sesuai gate di `run()`, pull dan closing tidak berjalan. Ini bukti live bahwa mekanisme P2-06 bisa terjadi, dengan produk, bukan transaksi.
**Belum:** Nama produk dan pesan error detail belum diketahui. Setelah 5 percobaan otomatis, perilakunya belum dipastikan.
**Langkah berikutnya:** Owner mengidentifikasi produk: produk apa yang terakhir dibuat atau diubah sebelum error mulai. Di Supabase: `select id, name, client_uuid, updated_at from products order by updated_at desc limit 5;`. Setelah itu diagnosis penyebab error, baru scope perbaikan.

## Penyebab macet live: void tes P2-02 — 2026-12-15 16:12

**Temuan:** Label "push produk (1)" di UI berasal dari `_mark('push produk', pushRes.blocking)` di `run()`. `pushRes.blocking` mencakup semua langkah di `pushAll()`, termasuk `_pushVoidedTransactions`. Jadi kegagalan void transaksi ditampilkan sebagai "push produk". Owner memastikan produk tidak bermasalah.
**Penyebab:** Void transaksi uji dari P2-02 (baris server sengaja dihapus) gagal terus. Sesuai pilihan owner "diulang sampai berhasil", void ini tidak pernah lolos, sehingga `failures > 0` setiap sync, dan pull serta closing ikut terblokir.
**Koreksi saya:** Instruksi tes P2-02 tidak memperingatkan bahwa void yang gagal akan memblokir pull dan closing. Keputusan "diulang sampai berhasil" juga punya biaya nyata, bukan hanya teoretis. Ini harus dibahas ulang.
**Temuan lain:** Di CSV produk (74, 26, 6, 58, 42), `client_uuid` di server NULL. Belum terkait macet ini; dicatat untuk pemeriksaan terpisah.
**Belum:** ID transaksi uji yang dihapus, kolom wajib tabel `transactions`, dan apakah owner bisa mengembalikan baris itu di Supabase.
**Langkah berikutnya:** (1) Owner mengirim ID transaksi uji. (2) Owner mengembalikan baris itu ke server (insert dengan ID yang sama) supaya void bisa tersinkron dan macet hilang. (3) Setelah itu baru keputusan: tetap "diulang" atau ganti ke "ditolak" untuk baris yang hilang.

## Pemulihan baris uji 133 — 2026-12-15 16:15

**Putusan:** Owner memilih opsi 1: kembalikan baris transaksi uji ID 133 ke server supaya void tersinkron dan macet hilang.
**Sumber kolom:** `_pushTransactions` di `sync_runner_push.dart` (payload). User ID: `a3b52232-5829-4a01-a6ce-0736b201ad02` dari CSV sebelumnya (satu-satunya akun dengan transaksi).
**Batasan:** Data asli baris 133 tidak tersedia. Baris pemulihan diisi nilai placeholder (total 0, nota `NTN-RESTORE-133`). Void akan menandainya `is_voided = true`, jadi tidak dihitung sebagai penjualan.
**Belum:** Hasil perintah insert belum diketahui (kendala NOT NULL atau identity belum dicek).
**Langkah berikutnya:**
1. Owner menjalankan insert, lalu kirim hasilnya (berhasil atau pesan error).
2. Cek: `select id, is_voided, void_reason from transactions where id = 133;`
3. Di HP: "Sinkron Sekarang". Harapannya "Menunggu Sinkron" menjadi 0 dan "Error Sync Terakhir" kosong.
4. Setelah itu, putuskan opsi 2 (baris hilang di server: diulang atau ditolak).

## Macet live teratasi — 2026-12-15 16:16

**Bukti:** Owner mengonfirmasi "Menunggu Sinkron" kembali 0 dan error terakhir hilang setelah baris 133 dikembalikan ke server.
**Kesimpulan:** Macet live disebabkan void uji P2-02 yang baris serveranya hilang. Sekarang teratasi lewat pemulihan data, bukan perubahan kode.
**Belum:** Opsi 2 (baris hilang di server: diulang atau ditolak) belum diputuskan. Itu perlu sebelum tes P2-02 berikutnya.
**Catatan:** Baris 133 di server memakai nota placeholder `NTN-RESTORE-133` dan total 0. Tidak mengubah laporan karena sudah void.

## Baris server hilang ditandai ditolak — 2026-12-15 16:20

**Putusan:** Owner memilih "tandai ditolak" (16:18). Void yang baris serveranya hilang berhenti dicoba dan tidak memblokir pull maupun closing.
**Berkas:** `lib/services/sync_runner_voids.dart` (hasil kosong: `markTransactionRejected`, tidak dihitung sebagai failure).
**Konsekuensi:** Void seperti itu tidak sampai ke server tanpa tanda terlihat di aplikasi sampai P2-11 dikerjakan.
**Belum:** CI belum dicek untuk commit ini. Tes ulang belum dilakukan.
**Langkah berikutnya:** Cek CI. Setelah itu P2-11 (data ditolak tidak terlihat) jadi prioritas berikutnya.

## CI 8119478 hijau — 2026-12-15 16:20

**Bukti:** Konfirmasi owner, CI `8119478` hijau.
**Kondisi P2-11 saat ini:** Hitungan "Data Ditolak Server" sudah ada (`SyncStatusService.rejectedCount`, dihitung dari `countRejectedSync`). Daftar baris dan alasan penolakan belum ada. Kolom `sync_rejected` tidak menyimpan alasan.
**Usulan scope:** (1) Migrasi lokal: tambah kolom `rejected_reason` (teks) di `transactions`. (2) Saat penolakan permanen di push transaksi dan void, simpan pesan error ke `rejected_reason`. (3) Layar "Data Ditolak" dari Tentang Aplikasi: daftar nota, tanggal, dan alasan. (4) Opsi kirim ulang: set `is_synced = 0` dan `sync_rejected = 0`.
**Keputusan owner yang dibutuhkan:** Cakupan tabel: transaksi saja dulu, atau semua tabel (kategori, produk, pengeluaran, order terbuka, diskon otomatis)? Apakah opsi kirim ulang ada?

## P2-11 scope lengkap diajukan — 2026-12-15 16:30

**Keputusan owner:** Cakupan semua tabel. Ada tombol kirim ulang.
**Temuan kritis:** Push pengeluaran (`sync_runner_expenses_push.dart`) tidak memakai `isPermanentSyncRejection`. Semua error pengeluaran dihitung sebagai `failures`. Penolakan permanen pada pengeluaran akan memblokir pull dan closing selamanya, dan tidak ada daftar yang bisa dilihat. Tabel `expense_categories`, `expense_items`, dan `expenses` tidak punya kolom `sync_rejected` sama sekali.
**Tabel dengan penanda penolakan sekarang:** `transactions`, `categories`, `products`, `voided_open_orders`, `auto_discounts`. Hitungan di `countRejectedSync` hanya mencakup `products`, `categories`, `transactions`.
**Scope yang diusulkan:**
1. Migrasi lokal v29: tambah `rejected_reason TEXT` di lima tabel yang sudah punya penanda. Tambah `is_synced`, `sync_rejected`, `rejected_reason` di `expense_categories`, `expense_items`, `expenses` (cek dulu kolom yang sudah ada).
2. Pengeluaran: push memakai `isPermanentSyncRejection` seperti produk dan transaksi. Penolakan permanen ditandai, tidak lagi dihitung failure.
3. Semua `markXRejected` menerima dan menyimpan alasan (`e.toString()`).
4. `countRejectedSync` mencakup semua tabel.
5. Layar "Data Ditolak" dari Tentang Aplikasi: daftar baris, jenis, label, tanggal, alasan. Tombol "Kirim ulang" per baris: set `is_synced = 0` dan `sync_rejected = 0`, lalu notifikasi.
**Tes yang bisa dilakukan owner:** Void transaksi uji, hapus baris server, sync. Harapannya baris muncul di Data Ditolak dengan alasan. Pulihkan baris di Supabase, lalu tekan Kirim ulang. Void harus tersinkron.
**Risiko:** Scope besar, banyak berkas, dan tidak bisa dikompilasi di sandbox. Setiap tabel perlu migrasi yang aman untuk HP yang sudah terpasang.
**Belum:** Owner belum menyetujui scope rinci di atas.

## P2-11 diimplementasi (kode) — 2026-12-15 16:22

**Tujuan:** Data yang ditolak server terlihat di aplikasi, lengkap dengan alasan dan tombol kirim ulang, untuk semua tabel. Pengeluaran ikut diklasifikasi seperti produk dan transaksi.
**Putusan:** Owner menyetujui scope rinci (semua tabel, ada tombol kirim ulang, pengeluaran diklasifikasi permanen). Dikerjakan sesuai scope dengan tambahan di bawah.
- Migrasi lokal v29 (`upgradeRejectionsV29`) menambah `sync_rejected` dan `rejected_reason` di delapan tabel: transactions, products, categories, voided_open_orders, auto_discounts, expense_categories, expense_items, expenses. Penambahan kolom memeriksa `PRAGMA table_info` dulu, jadi aman di HP yang sudah terpasang dan di fresh install.
- Alasan penolakan disimpan (`'$e'`, dipotong 500 karakter). Void yang baris serveranya hilang memakai alasan tetap.
- Push pengeluaran memakai `isPermanentSyncRejection` lewat helper `_rejectPermanently`. Hanya penolakan permanen (23505 dan 22*) yang ditandai. Error lain tetap dihitung failure.
- Layar baru "Data Ditolak Server" dengan daftar, label, tanggal, alasan, dan tombol Kirim ulang. Diakses dari Tentang Aplikasi.
- **Temuan tambahan yang diperbaiki:** `replaceAllProducts`, `replaceAllCategories`, `replaceAllExpenseCategories`, dan `replaceAllExpenseItems` menghapus semua baris `is_synced = 1`. Baris yang ditolak juga bertanda `is_synced = 1`, jadi hilang pada pull berikutnya. Sekarang baris ditolak dikecualikan dari hapus dan timpa. `markMissing*AsDeleted` juga tidak lagi menyentuhnya.
- **Belum:** Tes owner belum dilakukan, dan CI belum dicek. Kode tidak bisa dikompilasi di sandbox (tidak ada Flutter), jadi CI adalah satu-satunya pemeriksa.
**Berkas:**
- `lib/core/local_db/local_db_rejections.dart` (dibuat): migrasi v29, `markRejectedRow`, `resetRejectedRow`, `listRejectedRows`, `countRejectedSync`, `clipRejectedReason`, `kRejectableTables`, `kRejectedTableLabels`.
- `lib/core/local_db.dart` (diubah): versi 29, `_createDB` dan `_upgradeDB` memanggil migrasi v29, mixin `LocalDbRejections` ditambahkan, `countRejectedSync` lama dihapus.
- `lib/core/local_db/local_db_transactions.dart`, `local_db_categories.dart`, `local_db_products.dart`, `local_db_voided_open_orders.dart` (diubah): mark menerima `reason`.
- `lib/core/local_db/local_db_categories.dart`, `local_db_products.dart`, `local_db_expense_categories.dart`, `local_db_expense_items.dart`, `local_db_expenses.dart` (diubah): pull tidak menghapus atau menimpa baris ditolak.
- `lib/services/sync_runner_expenses_push.dart` (diubah): `_rejectPermanently`, klasifikasi pada insert dan catch.
- `lib/services/sync_runner_push.dart`, `sync_runner_open_orders.dart`, `sync_runner_voids.dart` (diubah): meneruskan alasan.
- `lib/screens/settings/rejected_data_screen.dart` (dibuat): layar Data Ditolak.
- `lib/screens/settings/settings_about_section.dart`, `lib/screens/settings_screen.dart` (diubah): tile "Lihat Data Ditolak".
- `lib/widgets/common/rejected_sync_dialog.dart` (diubah): label memakai `kRejectedTableLabels`.
- `BUG_TRACKER.md` (diubah): P2-11 jadi PERLU VERIFIKASI.
- `test/` belum disentuh.
**Langkah berikutnya:**
1. Cek CI untuk commit ini. Kalau merah, perbaiki dulu sebelum tes owner.
2. Owner tes: void transaksi uji, hapus baris servernya di Supabase, sync. Harapan: muncul di Data Ditolak dengan alasan.
3. Owner sync sekali lagi. Harapan: baris ditolak tetap ada (tidak terhapus pull).
4. Owner pulihkan baris di Supabase, tekan Kirim ulang. Harapan: void tersinkron, baris hilang dari daftar.
5. Setelah tes lolos, P2-11 jadi SELESAI.
**Catatan:**
- Kirim ulang transaksi mengembalikan `is_synced = 0`, sehingga transaksi juga masuk jalur push transaksi biasa (`getUnsyncedTransactions`). Bagaimana jalur itu menangani transaksi yang sudah ada di server belum diverifikasi. Kalau tes langkah 4 gagal di sini, itu sebabnya.
- `pushDeleted*` (deaktivasi kategori, item, dan pengeluaran) masih menghitung error sebagai failure. Penolakan permanen di sana bisa memblokir sync. Belum disentuh karena di luar scope yang disetujui.
- Dialog "Data Ditolak Server" lama ikut menampilkan semua tabel, tapi tidak punya tombol kirim ulang. Tombol ada di layar baru.

## P2-11 SELESAI — 2026-12-15 16:33

**Putusan:** Owner konfirmasi CI hijau dan tiga tes lolos: (1) void dengan baris server hilang muncul di Data Ditolak dengan alasan, (2) sync ulang tidak menghapus baris ditolak, (3) setelah baris dipulihkan di Supabase, Kirim ulang membuat void tersinkron.
**Berkas:** `BUG_TRACKER.md` (diubah): P2-11 jadi SELESAI.
**Belum:** `pushDeleted*` pengeluaran masih menghitung error sebagai failure (catatan di P2-11, belum dijadwalkan). Pembersihan pesan "push produk" yang menyesatkan juga belum dijadwalkan.
**Langkah berikutnya:** Pilih bug P2 berikutnya sesuai urutan prioritas (P2-07 atau P2-01), lalu ajukan scope-nya dulu.

## Tabel ringkasan BUG_TRACKER diperbarui — 2026-12-15 16:40

**Sebab:** Tabel ringkasan tidak ikut diperbarui setiap kali status bug berubah, jadi angkanya salah (menulis P2 "0 selesai" padahal empat sudah selesai).
**Perubahan:** P1: 10 tertutup (9 SELESAI, 1 DITUTUP). P2: 7 belum, 4 selesai (P2-02, 04, 10, 11). P3: 5 belum. Catatan sesi yang menyarankan P1-03 dan P1-04 dihapus karena sudah tidak relevan.
**Berkas:** `BUG_TRACKER.md` (diubah).
**Langkah berikutnya:** Setiap kali status bug berubah, perbarui tabel ringkasan di commit yang sama.

## Serah terima: menuju siap produksi — 2026-12-15 16:42

**Tujuan:** Aplikasi siap dipakai nyata (produksi) di satu perangkat kasir. Belum tercapai.
**Putusan:**
- Semua P1 tertutup. P2-02, 04, 10, 11 selesai. P2-03 perlu verifikasi.
- Urutan kerja yang disepakati: P2-05 (hitungan pending tidak mencakup pesanan) → P2-01 (produk gagal parse dilewati diam-diam) → P2-07 (pengeluaran kategori negatif ditunda diam-diam) → P2-09 (payOpenOrder menghapus semua item) → P2-08 (idempotensi transaksi lemah, tambah unique constraint) → P2-03 (verifikasi produk ID 26, tanpa ubah kode) → P2-06 (keputusan desain gerbang sync).
- Setelah P2 selesai: uji coba 1–2 minggu di satu perangkat, dicocokkan dengan catatan manual harian.
- P3-03 (password di secure storage) dan P3-05 (`replaceAllProducts` destruktif) perlu keputusan owner sebelum produksi.
**Belum:** Belum ada scope yang disetujui untuk P2-05. Owner belum memutuskan P2-06 dan P3-03.
**Berkas:** `BUG_TRACKER.md` (tabel ringkasan sudah akurat), `point.md` (ini).
**Langkah berikutnya (sesi baru):**
1. Baca `point.md` (entri paling bawah), `BUG_TRACKER.md`, `AI_RULES.md`, `AGENTS.md`, `CLAUDE.md`.
2. Ajukan scope P2-05 ke owner (tabel Supabase, berkas, tes manual), tunggu persetujuan, baru ubah kode.
3. Jangan commit kode sebelum owner menyetujui scope.
**Catatan:** Kode tidak bisa dikompilasi di sandbox (tidak ada Flutter). CI adalah satu-satunya pemeriksa. Remote `origin` masih nama repo lama; URL sudah pindah ke `ajat888/NatunaPOS`.

## P2-05 dikerjakan (kode) — 2026-12-15 17:30

**Tujuan:** Order terbuka yang belum terkirim ikut masuk "Menunggu Sinkron" dan pemblokir login lintas akun.
**Putusan:** Owner menyetujui: (1) hitungan per order, bukan per perubahan; (2) login akun lain diblokir saat ada order belum terkirim; (3) key yatim dikerjakan juga (P2-12, commit terpisah).
**Belum:** CI belum dicek. Tes T1–T4 belum dijalankan owner. Label di layar masih "perubahan" meskipun satuannya order (catat, belum diubah).
**Berkas:**
- `lib/core/local_db.dart` (diubah): satu suku di `countPendingSync` untuk `pending_open_order_keys` yang order-nya masih ada di `open_orders`.
- `BUG_TRACKER.md` (diubah): P2-05 jadi PERLU VERIFIKASI, dengan keputusan owner dan hipotesis T4.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit P2-05.
2. Owner tes T1: buat order, tambah item sebelum sync, angka "Menunggu Sinkron" harus 1.
3. Owner tes T2: edit order lalu bayar penuh sebelum sync, angka harus 0 (ini kasus utama, dan key yatim ditutup di P2-12).
4. Owner tes T3: "Sinkron Sekarang" setelah T1, angka kembali 0.
5. Owner tes T4: ada order pending, coba login akun lain, harus ditolak dengan pesan. Hasil ini juga menjawab hipotesis lintas akun.
**Catatan:** Verifikasi statis, Flutter tidak dijalankan (AI_RULES §14). Sumber angka "Menunggu Sinkron" sudah dikonfirmasi: `sync_status_service.dart` memanggil `countPendingSync`.

## P2-12 dikerjakan (kode) — 2026-12-15 17:45

**Tujuan:** Key pending order tidak tertinggal saat order dibayar atau di-void (key yatim).
**Putusan:** Owner menyetujui P2-12 sebagai bagian dari scope P2-05. Penghapusan key dilakukan di transaksi yang sama dengan penghapusan order.
**Belum:** CI belum dicek. Tes owner belum dilakukan. Jalur `removeLocalOpenOrderOnly` tidak diubah karena hanya menghapus order yang tidak pending (sudah aman).
**Berkas:**
- `lib/core/local_db/local_db_transactions_pay.dart` (diubah): `payOpenOrderAtomic`, dan `payPartialOpenOrderAtomic` saat order habis.
- `lib/core/local_db/local_db_open_orders.dart` (diubah): `voidOpenOrderWithArchive`.
- `BUG_TRACKER.md` (diubah): P2-12 ditambahkan, ringkasan P2 jadi 12 total, 8 belum.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit P2-12.
2. Owner tes T2 (dari P2-05): edit order, bayar penuh sebelum sync. "Menunggu Sinkron" harus 0.
3. Owner cek key yatim: tidak ada cara dari layar, jadi cek lewat dampak (angka dan login). Tidak ada query SQL yang bisa dijalankan dari perangkat.
**Catatan:** Key yatim yang sudah ada di perangkat sebelum perbaikan ini tidak dibersihkan otomatis. Angkanya tetap tidak ikut dihitung karena join di P2-05. Pembersihan retroaktif belum diputuskan.

## P2-05 dan P2-12 SELESAI — 2026-12-15 20:20

**Putusan:** Owner konfirmasi semua tes lolos dan CI hijau untuk `74c0e01` (P2-05) dan `050c975` (P2-12). Keduanya ditutup SELESAI di tracker.
**Belum:** Daftar tes yang dijalankan owner tidak dicatat per nama. Dari scope: T1–T4 (P2-05) dan T2 (P2-12). Kalau dibutuhkan bukti terpisah, owner perlu menulis daftarnya. Pembersihan key yatim lama yang sudah ada di perangkat belum diputuskan.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P2-05 dan P2-12 jadi SELESAI; ringkasan P2 jadi 12 total, 6 belum, 6 selesai.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Owner pilih P2 berikutnya. Urutan di `point.md`: P2-01, lalu P2-07. Scope harus diajukan dan disetujui dulu.
2. Owner putuskan apakah key yatim lama dibersihkan (migrasi satu kali) atau dibiarkan.
**Catatan:** Hipotesis lintas akun (order pending akun A terdorong dengan `user_id` akun B) tercakup oleh T4. Hasil T4 sudah lolos per konfirmasi owner, sehingga hipotesis tertutup sebagai risiko yang diperbaiki, tetapi tidak ada catatan terpisah bahwa T4 dijalankan secara spesifik.

## Keputusan: key yatim dibiarkan; P2-08 berikutnya — 2026-12-15 20:55

**Putusan:**
- Owner mengikuti rekomendasi: key yatim (`pending_open_order_keys` tanpa order induk) TIDAK dibersihkan. Alasan: ukurannya tidak berarti dan tidak memengaruhi angka atau login. Tidak ada `DELETE` di migrasi.
- Urutan P2 berikutnya: P2-08 (bukan P2-01). Alasan: transaksi adalah data keuangan dan dampaknya langsung ke laporan; P2-01 frekuensinya sangat kecil.
- Tujuan owner: aplikasi berjalan normal tanpa kehilangan data penting di lokal maupun server.

**Belum:**
- Scope P2-08 belum disetujui. Usulan saya: ganti probe dari `created_at_local + total` ke `nota_no` (unik per instalasi sejak P2-10, dan sudah dijaga unique index `transactions_user_nota_no` di server). Ini menyimpang dari saran tracker (UUID + unique constraint) dan perlu persetujuan eksplisit.
- Alasan menolak unique `(user_id, created_at_local, total)` yang disarankan tracker: dua penjualan sah dengan milidetik dan total sama bisa ditolak server dan hilang. Itu justru kehilangan data.
- Tidak ada perubahan skema Supabase dan tidak ada migrasi lokal pada usulan ini.

**Berkas:** `lib/services/sync_runner_push.dart` (`_pushTransactions`, belum disentuh).

**Langkah berikutnya:**
1. Owner setujui atau tolak usulan probe-by-nota.
2. Kalau disetujui: ubah probe di `_pushTransactions`, dengan fallback ke probe lama untuk transaksi `nota_no` NULL (data lama). Commit, CI.
3. Tes manual: penjualan normal dan void tersinkron tanpa baris ganda di server.

**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## P2-08 kode ditulis (probe lewat nota_no) — 2026-12-15 21:00

**Putusan:** Owner menyetujui rekomendasi (probe lewat `nota_no`, bukan UUID dan bukan unique `(user_id, created_at_local, total)`). Alasan unique ditolak: dua penjualan sah dengan milidetik dan total sama bisa ditolak server dan hilang.
**Belum:** CI belum dicek. Tes manual belum dilakukan. Transaksi lama dengan `nota_no` NULL masih memakai probe lama (sudah tersinkron semua, risiko rendah).
**Berkas:**
- `lib/services/sync_runner_push.dart` (diubah, `_pushTransactions`, 457 baris): probe `nota_no` bila ada; fallback ke probe lama bila NULL.
- `BUG_TRACKER.md` (diubah): P2-08 jadi PERLU VERIFIKASI.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit ini.
2. Tes manual: jual satu transaksi normal, sync, cek server: satu baris, `nota_no` cocok.
3. Tes manual: void transaksi, sync, cek server: `is_voided` true, tidak ada baris ganda.
4. Cek server: `select user_id, nota_no, count(*) from transactions where nota_no is not null group by 1,2 having count(*)>1;` harus kosong.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## P2-03 kode ditulis (kategori) — 2026-12-15 21:15

**Putusan:** Owner menyetujui scope P2-03, P2-07, dan P2-09. Dikerjakan satu per satu, satu commit per bug.
**Temuan:** Jalur update produk sudah mengirim `is_active: true` sebelum perubahan ini, jadi produk aman. Hanya jalur update kategori yang tidak mengirim `is_active`, sehingga kategori yang direstore tetap nonaktif di server.
**Belum:** CI belum dicek. Tes owner belum dilakukan (ditunda sampai seluruh P2 selesai, sesuai permintaan owner).
**Berkas:**
- `lib/services/sync_runner_push.dart` (diubah): payload update kategori ditambah `'is_active': true`.
- `BUG_TRACKER.md` (diubah): P2-03 PERLU VERIFIKASI dengan temuan di atas.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit ini.
2. Tes owner: nonaktifkan satu kategori, sync, lalu restore, sync, cek server `is_active` harus true. Produk ID 26: restore, sync, cek server.
3. Lanjut P2-07.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## P2-07 kode ditulis (penundaan terlihat) — 2026-12-15 21:25

**Putusan:** Penundaan pengeluaran tidak dihitung sebagai kegagalan, tetapi dicatat ke "Baris Dilewati" (`skippedRows`). Alasan: penundaan yang tidak pernah selesai (dependensi tidak pernah sinkron) akan memblokir pull dan closing selamanya, persis masalah P2-06. Ini menyimpang dari saran awal tracker.
**Belum:** CI belum dicek. Tes owner belum dilakukan. P2-06 masih menunggu keputusan owner.
**Berkas:**
- `lib/services/sync_runner_expenses_push.dart` (diubah): field `_runner`, tiga titik penundaan mencatat ke `skippedRows`.
- `BUG_TRACKER.md` (diubah): P2-07 PERLU VERIFIKASI dengan penyimpangan dicatat.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit ini.
2. Tes owner: buat kategori pengeluaran baru offline, buat item di kategori itu, lalu buat pengeluaran. Sebelum sync, "Baris Dilewati" tidak harus kosong. Setelah sync berhasil, "Baris Dilewati" harus kembali kosong.
3. Lanjut P2-09.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## P2-09 kode ditulis (validasi item di dalam transaksi) — 2026-12-15 21:40

**Putusan:** Item order yang ada di database, dibaca di dalam transaksi `payOpenOrderAtomic`, dibandingkan dengan item yang dibayar. Kalau berbeda, pembayaran ditolak sebelum ada penulisan apa pun.
**Alasan:** Ada jeda `await` (`computeAutoDiscount`, `nextNotaNo`) antara pembacaan order dan penulisan atomik. Item yang ditambahkan di jeda itu akan terhapus tanpa tercatat di transaksi. Validasi di dalam transaksi menutup jeda itu.
**Belum:** CI belum dicek. Tes owner belum dilakukan. Kasus yang ditolak sulit direproduksi di perangkat (jeda sangat singkat). Tes realistis hanya pembayaran normal dan split bill (`payPartialOpenOrderAtomic` tidak diubah).
**Berkas:**
- `lib/core/local_db/local_db_transactions_pay.dart` (diubah): helper `_itemKey` dan `_sameOrderItems`, validasi di awal transaksi `payOpenOrderAtomic`.
- `BUG_TRACKER.md` (diubah): P2-09 PERLU VERIFIKASI.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit ini.
2. Tes owner: pembayaran penuh normal berhasil, transaksi tercatat, order hilang dari daftar.
3. Tes owner: split bill tetap berhasil.
4. Setelah itu, P2 tersisa: P2-01, P2-06 (menunggu keputusan), dan verifikasi P2-03.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## P2-06: pilihan (A) disetujui, scope rinci belum — 2026-12-15 21:12

**Putusan:** Owner menyetujui pilihan (A): data yang gagal non-permanen terus-menerus setelah 5 percobaan ditandai ditolak (masuk Data Ditolak, bisa dikirim ulang), sehingga tidak lagi menahan pull dan closing. Batas 5 mengikuti `_maxRetryAttempts` yang sudah ada di `auto_sync_scheduler.dart`.
**Belum:** Scope rinci belum disetujui. Ukuran perubahan: sekitar 28 titik `failures++` di lima berkas (push 7, open_orders 4, expenses_push 15, voids 1, closings 1), ditambah tabel lokal baru dan migrasi versi 30. Ini lebih besar dari yang tersirat saat memilih (A).
**Risiko yang harus dibatasi:** Kegagalan jaringan (internet mati) tidak boleh dihitung sebagai percobaan rusak. Kalau dihitung, data yang benar bisa ditolak hanya karena offline 5 kali. Usulan: hanya kesalahan dari server yang dihitung, kesalahan jaringan tidak.
**Berkas:** belum disentuh.
**Langkah berikutnya:** Owner setujui scope rinci (tabel `sync_attempts`, helper tunggal, pengecualian kesalahan jaringan). Setelah itu kerjakan dalam dua commit: helper + tabel dulu, lalu pemakaian di setiap titik.

## P2-06: scope dihentikan sementara, perlu keputusan ulang — 2026-12-15 21:20

**Temuan sebelum edit:**
- Insiden 15 Des (void uji, baris server hilang) sudah tertutup di kode oleh P2-02: `_pushVoidedTransactions` menandai baris ditolak langsung saat update tidak mengenai baris server (`sync_runner_voids.dart`). Jadi pemicu nyata sudah tidak lagi memblokir pull dan closing.
- Penghitung percobaan per baris (usulan 28 titik di lima berkas) hanya menutup kasus lain: error server non-permanen yang berulang. Frekuensinya belum terbukti terjadi di perangkat ini.
- Penghitung juga berisiko: error 42* (RLS atau skema) dan 23503 (FK) harus dikecualikan. Kalau tidak, masalah konfigurasi menolak data yang benar. Kesalahan jaringan dan respons gateway tanpa kode juga harus dikecualikan.
- Error dari kode lokal (bukan dari server) tidak dicakup oleh penghitung mana pun.

**Putusan:** Belum ada perubahan kode P2-06. Keputusan (A) yang disetujui owner 21:08 dan scope 21:12 didasarkan pada anggapan bahwa pemicunya belum tertangani. Anggapan itu salah untuk pemicu utama.
**Belum:** Owner memilih: (1) tutup P2-06 sebagai sebagian selesai, penghitung ditunda sampai ada bukti kejadian berulang; atau (2) tetap kerjakan penghitung penuh dengan pengecualian di atas.
**Berkas:** tidak ada yang disentuh.
**Langkah berikutnya:** Tunggu pilihan owner.

## PDF closing otomatis + cetak ulang — 2026-12-16 00:00

**Tujuan:** Owner punya salinan closing (PDF) kalau struk gagal atau printer rusak. Isi PDF berbeda dari struk: atas seperti Laporan (Uang Masuk, Modal & Belanja, Sisa Uang sebelum biaya tetap, Rincian Uang), bawah tabel penjualan per transaksi dan tabel pengeluaran.
**Putusan:** PDF dibuat otomatis setelah tutup buku dan bisa dicetak ulang lewat tombol "CETAK ULANG PDF". Disimpan di folder aplikasi `<penyimpanan eksternal>/Closing/closing_YYYY-MM-DD.pdf`, menimpa jika dicetak ulang. Data cetak ulang diambil ulang dari data hari itu. Pengiriman: hanya simpan di HP (tanpa kirim otomatis). Ditolak: kirim ke Download publik (butuh izin storage, menyentuh area Android yang dilarang §2).
**Belum:** (1) CI belum terverifikasi: `pdf` transitive dependency (archive/bidi/xml) kompatibel Dart 3.5 atau tidak, dan API `pw.Table.fromTextArray` / `pw.BorderRadius` / `const` pada widget pw. (2) pubspec.lock belum diregenerasi. (3) Owner mungkin tidak bisa menemukan PDF di folder aplikasi tanpa file manager khusus; dan file hilang bila app di-uninstall.
**Berkas:** `pubspec.yaml` (diubah, +pdf ^3.11.1), `lib/services/closing_pdf_service.dart` (dibuat, 228 baris), `lib/screens/closing_screen.dart` (diubah, `_savePdf`/`_reprintPdf`), `lib/screens/closing/already_closed_view.dart` (diubah, tombol CETAK ULANG PDF), `lib/core/local_db/local_db_reports.dart` (diubah, parameter `limit` opsional). Commit `ab2e49c`, sudah push ke main.
**Langkah berikutnya:** (1) Lihat hasil CI (analyze lalu test). (2) Jika gagal di resolusi `pdf`, turunkan versi atau pilih paket lain. (3) Jika API pw salah, perbaiki di closing_pdf_service.dart. (4) Di HP, cek PDF muncul di folder Closing dan bisa dibuka. (5) Putuskan lokasi file untuk owner (folder yang terlihat di file manager atau tetap di folder aplikasi).
**Catatan:** Belum ada compile lokal (§14). Cetak ulang PDF memakai data terkini, jadi void setelah closing bisa mengubah angka PDF dibanding struk asli. Dashboard "Uang Keluar" masih hanya belanja (§16.6a belum dipenuhi, di luar cakupan).

## Lokasi PDF closing pindah ke Download — 2026-12-16 18:50

**Tujuan:** Owner bisa menemukan PDF closing dari file manager dan file tetap ada walau aplikasi di-uninstall.
**Putusan:** PDF disimpan di `/storage/emulated/0/Download/NatunaPOS/Laporan/<yyyy-MM-dd>.pdf`. Memakai izin `MANAGE_EXTERNAL_STORAGE` (akses semua file) lewat paket `permission_handler`. Disetujui user. Ditolak: MediaStore lewat Kotlin (lebih banyak kode di `android/`) dan share sheet (lokasi tidak tetap).
**Belum:** Belum dikompilasi dan belum diuji di HP. Belum tahu apakah dialog izin muncul otomatis saat tombol ditekan.
**Berkas:** `android/app/src/main/AndroidManifest.xml` (diubah, +1 permission), `pubspec.yaml` (diubah, +permission_handler ^11.3.1), `lib/services/closing_pdf_service.dart` (diubah, path baru + permission, import path_provider dihapus).
**Langkah berikutnya:** (1) CI hijau. (2) Di HP, tekan CETAK ULANG PDF, izinkan akses semua file, cek file ada di Download/NatunaPOS/Laporan.
**Catatan:** Jika izin ditolak, PDF gagal dan Closing tetap tersimpan (pesan generik). Bukan masalah Play Store karena aplikasi pribadi.

## Laporan: satu pemilih rentang tanggal — 2026-12-16 19:25

**Tujuan:** Ganti dua tombol tanggal (dari–sampai) di kartu filter Laporan jadi satu pilihan periode.
**Putusan:** `showDateRangePicker` satu tombol "dd/MM/yyyy — dd/MM/yyyy"; baris header tanggal dihapus karena duplikat. Chip preset tetap.
**Berkas:** `lib/screens/reports_screen.dart` (diubah), `lib/screens/reports/reports_filter_card.dart` (diubah)
**Langkah berikutnya:** Verifikasi lewat GitHub Actions.

## Nomor nota harian NTN-DDMMYY-N — 2026-12-16 21:18

**Tujuan:** Ganti format nota dari `NTN-<installId>-NNNN` jadi `NTN-DDMMYY-N`, reset harian, tanpa padding.
**Putusan:** Diambil dari waktu lokal saat fungsi dipanggil; installId tetap di parameter agar pemanggil tidak berubah; nota lama berformat berbeda tidak bentrok karena prefix tanggal.
**Berkas:** `lib/core/local_db/local_db_transactions.dart` (diubah)
**Langkah berikutnya:** Verifikasi lewat GitHub Actions.


## Perbaikan P2-06, P2-01, P3-01 — 2026-12-18 17:05

**Tujuan:** Perbaiki P2-06 (push gagal menghentikan pull/closing), P2-01 (produk parsing gagal hilang permanen karena watermark), P3-01 (cache future DB gagal).
**Putusan:** P2-06: hapus early-return di `run()` dan `_SyncClosings.sync()`; total failures tetap dikembalikan agar status sync jujur. P2-01: tabel `sync_skipped_products` (migrasi v30) + retry per ID tiap pull (pola sama dengan `sync_skipped_transactions`); produk yang masih dirty lokal tidak ditimpa dan tetap di daftar. P3-01: future yang gagal di-null-kan sebelum rethrow.
**Belum:** Tes owner belum dilakukan. P2-06 keputusan permanen baris hilang masih terbuka.
**Berkas:** `lib/services/sync_runner.dart`, `lib/services/sync_runner_closings.dart`, `lib/services/sync_runner_pull.dart`, `lib/core/local_db.dart`, `lib/core/local_db/local_db_sync_skips.dart`, `BUG_TRACKER.md`, `point.md`.
**Langkah berikutnya:** (1) CI hijau. (2) Tes owner: buat transaksi uji gagal push (mis. matikan jaringan saat push), pastikan pull dan closing tetap jalan, status tetap gagal. (3) Uji retry produk: rusak satu baris di server, sync, perbaiki, sync → produk muncul. (4) Uji P3-01: sulit di HP, cukup review kode.

## P2-03 produk selesai, perbaikan is_active di push update — 2026-12-18 18:08

**Tujuan:** Tutup P2-03 bagian produk: restore produk yang dinonaktifkan harus kembali aktif di server.
**Putusan:** Ditambahkan `'is_active': true` ke payload update produk ber-ID positif di `_pushProducts` (`lib/services/sync_runner_push.dart`). Alternatif yang ditolak: mengubah `restoreProduct` lokal atau menambah kolom baru. Keduanya tidak perlu, karena jalur update kategori dan fallback insert sudah mengirim `is_active`. Pemeriksaan: `getUnsyncedProducts` hanya mengambil `is_deleted = 0`, sehingga produk yang dihapus lokal tidak ikut terdorong dan tidak aktif lagi.
**Belum:** P2-08 (probe nota) masih ditahan, lihat catatan. P2-06, P2-01, P2-07, P2-08, P2-09, P3-01 belum diuji owner.
**Berkas:** `lib/services/sync_runner_push.dart` (diubah, +1 baris, 462 baris total), `BUG_TRACKER.md` (diubah: P2-03 SELESAI dengan bukti; ringkasan P2 jadi 5 belum / 7 selesai), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Owner menguji tes lanjutan P2-06 (penjualan offline lalu sync) dan P2-09 (bayar penuh, split, diskon otomatis). (2) Jangan reinstall atau hapus data di perangkat kasir sampai probe nota P2-08 diperbaiki dan diputuskan.
**Catatan:** Commit `44ee1cf` ada di main (dari `bee218c`). Push berhasil, tapi remote memberi peringatan "repository moved" ke `https://github.com/ajat888/NatunaPOS.git`. Tes owner 2026-12-18 lulus: restore produk 26 (`is_active` jadi `true`), produk muncul di kasir, edit harga tetap aktif, nonaktifkan tetap `false`, produk baru `true`. Bukti SQL untuk restore produk 26 ada di query `updated_at` 2026-12-18 10:29 UTC. Ringkasan lama di tracker sempat menyebut jalur produk sudah benar, dan itu keliru.
**Risiko yang masih terbuka:** P2-08 nota. Format `NTN-DDMMYY-N` dengan probe `nota_no` bisa menimpa transaksi server lama. RPC `upsert_transaction_with_items` memakai `p_existing_id` dan menghapus item lama. Belum terjadi pada data hari ini, tapi bisa terjadi bila reinstall di tengah hari setelah ada penjualan yang sudah tersinkron.

## Tes owner P2-06 dan P2-09 — 2026-12-18 18:26

**Tujuan:** Catat hasil tes owner untuk P2-06 (push gagal tidak menghentikan pull dan closing) dan P2-09 (pembayaran normal setelah validasi item).
**Putusan:** P2-09 ditandai SELESAI: pembayaran normal berhasil. Tes negatif (pesanan berubah saat dialog bayar terbuka) belum dilakukan karena belum ditemukan jalur UI-nya. P2-06 tetap PERLU VERIFIKASI: tes owner menunjukkan sinkron macet di status berjalan, bukan hanya gagal.
**Belum:** P2-06 belum terbukti bahwa pull dan closing tetap jalan saat push gagal. Keputusan owner: apakah temuan sinkron macet dibuat bug terpisah (P2-13) dan diselidiki di `AutoSyncScheduler` / status sync, atau ditunda. Tes P2-01, P2-07, P2-08, P3-01 belum dilakukan. P2-08 masih ditahan (jangan reinstall di perangkat kasir).
**Berkas:** `BUG_TRACKER.md` (diubah: P2-09 SELESAI, P2-06 catatan tes, ringkasan P2: 4 belum, 8 selesai), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Owner memutuskan P2-13 (sinkron macet inFlight saat offline). (2) Kalau owner setuju, selidiki `inFlight` dan `queued` di scheduler sebelum mengubah kode. (3) Untuk P2-06, uji ulang dengan pesan sukses dan pastikan pull dan closing jalan.
**Catatan:** Screenshot "Tentang Aplikasi": Sinkron Terakhir 10 menit lalu, Menunggu Sinkron 9 perubahan, Data Ditolak 0, `started=true inFlight=true queued=true`, Baris Dilewati "Sinkronisasi masih berjalan lebih dari 3 menit". Pulih setelah aplikasi ditutup dan dibuka.

## P2-13: sinkron macet tanpa batas waktu — 2026-12-18 18:40

**Tujuan:** Selidiki temuan dari tes P2-06 (status "inFlight=true", sync tidak pulih sampai app di-restart).
**Putusan:** Belum ada perubahan kode. Temuan dicatat sebagai P2-13 (BELUM) di `BUG_TRACKER.md`.
**Temuan dari kode:** `_performSync` menunggu `runner.run()` tanpa batas waktu. Peringatan 3 menit hanya teks status. `syncData` memakai ulang `_activeSync` yang menggantung, sehingga semua pemanggilan berikutnya ikut menunggu dan tidak ada retry otomatis (karena `_runSync` hanya menjadwalkan retry di `finally`).
**Belum:** (1) Await mana di `SyncRunner.run()` yang menggantung: belum diketahui. (2) Perbaikan (a) batas waktu per request, perlu dicek apakah `supabase_flutter ^2.5.6` menerima klien HTTP dengan timeout. (3) Perbaikan (b) batas waktu per siklus di scheduler harus disertai penjaga run aktif, karena tanpa itu dua run bisa berjalan bersamaan. Keputusan owner: (a), (b), atau keduanya, dan apakah reproduksi dilakukan dengan jaringan tidak stabil.
**Berkas:** `BUG_TRACKER.md` (diubah: P2-13 ditambahkan, ringkasan P2: 5 belum, 8 selesai), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Owner memilih opsi (a) dan/atau (b). (2) Reproduksi dengan jaringan tidak stabil, catat apakah status sync menggantung dan berapa lama. (3) Setelah pilihan jelas, cek API `supabase_flutter` untuk timeout, baru ubah kode.
**Catatan:** Selama P2-13 belum selesai, jika sinkron macet, restart app adalah satu-satunya cara memulihkan. Data lokal tetap aman selama app tidak dihapus.

## P2-13 opsi (a): batas waktu 15 detik per request — 2026-12-18 18:55

**Tujuan:** Sinkron yang menggantung di satu request jaringan harus gagal dan selesai, supaya `_activeSync` dan `_inFlight` dibersihkan dan retry otomatis berjalan.
**Putusan:** Owner memilih (a) dengan batas 15 detik. Diterapkan lewat `httpClient` di `Supabase.initialize` (`lib/main.dart`), class `_TimeoutHttpClient` membungkus `send` dengan `.timeout(15 detik)`. Alternatif yang ditolak: (b) batas waktu per siklus di scheduler, karena bisa membuat dua run berjalan bersamaan. Tidak membuat file baru (AI_RULES §15). Pengecekan API: `Supabase.initialize` menerima `httpClient` (dokumentasi pub.dev).
**Belum:** (1) Belum dicompile, CI belum dicek. (2) Belum diuji di perangkat. (3) Batas 15 detik juga berlaku untuk upload gambar produk dan pull halaman besar. Kalau jaringan lambat, upload bisa gagal lalu diulang. (4) Timeout hanya menutup tahap sampai header respons. Body yang menggantung belum tercakup. (5) Hang non-HTTP (misalnya lock sqflite) belum tercakup.
**Berkas:** `lib/main.dart` (diubah: impor http, argumen httpClient, class `_TimeoutHttpClient`), `BUG_TRACKER.md` (diubah: P2-13 PERLU VERIFIKASI), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Cek CI untuk commit ini (analyze dan test). (2) Owner tes: jaringan tidak stabil saat sync, pastikan status tidak menggantung lebih dari 15 detik per request dan retry berjalan. (3) Tes upload gambar produk dengan jaringan lambat, pastikan tidak macet. (4) Kalau body macet masih terjadi, pertimbangkan batas waktu per body atau (b) dengan penjaga run aktif.
**Catatan:** Commit ini tidak mengubah `_activeSync` atau scheduler. Kalau sinkron masih macet setelah ini, kemungkinan penyebabnya non-HTTP.

## P2-13 selesai — 2026-12-18 18:52

**Tujuan:** Tutup P2-13 (sinkron macet tanpa batas waktu).
**Putusan:** Opsi (a) disetujui owner: batas 15 detik per request lewat `httpClient` (`lib/main.dart`). Hasil: CI hijau untuk commit `392737f`, tes sinkron jaringan tidak stabil lulus, tes upload gambar produk jaringan lambat lulus. Status P2-13 jadi SELESAI.
**Belum:** P2-01, P2-06 (bukti pull dan closing tetap jalan saat push gagal belum lengkap), P2-07, P2-08 (ditahan, jangan reinstall di perangkat kasir), P3-01, P3-04, P3-05. Keterbatasan (a) yang masih ada: body macet setelah header dan hang non-HTTP belum tercakup. Hanya dicatat, belum ada kejadian nyata.
**Berkas:** `lib/main.dart` (diubah di `392737f`), `BUG_TRACKER.md` (diubah: P2-13 SELESAI, ringkasan P2 4 belum / 9 selesai), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Owner menentukan prioritas P2-06 (tes pull dan closing saat push gagal) atau P2-08 (perbaikan probe nota). (2) P2-08 tetap prioritas tinggi karena risiko overwrite saat reinstall.

## Aturan owner, tes outage, tes PDF, dan keputusan P2-08 — 2026-12-18 19:05

**Tujuan:** Catat aturan operasi dan hasil tes terbaru, serta pilihan yang belum diputuskan untuk P2-08 dan cadangan.
**Putusan:** (1) Owner menetapkan aturan: perangkat kasir tidak boleh reinstall dan tidak boleh hapus data. Berlaku sampai P2-08 selesai. (2) Tes outage 30 menit lulus. (3) Tes cetak PDF tutup buku lulus.
**Belum:** (4) P2-08, opsi yang tersedia:
  - A: nota dianggap sama hanya jika nomor, waktu, dan total sama. Kalau tidak cocok, penjualan ditolak dan muncul di Data Ditolak, bukan menimpa. Biaya: perubahan kecil di `_pushTransactions`. Direkomendasikan.
  - B: ID unik per transaksi (UUID) di server dan HP. Biaya: ubah skema Supabase, naikkan versi database lokal, dan kode. Lebih aman tapi lebih berisiko. Ditunda sampai A tidak cukup.
  - C: kembali ke format nota lama yang memakai ID instalasi. Biaya: kode kecil, tapi owner harus menerima format lama lagi.
  Cadangan: owner belum memutuskan apakah mau ekspor harian manual ke folder Download (izin storage sudah ada) sebelum tutup buku.
**Berkas:** `point.md` (diubah, entri ini).
**Langkah berikutnya:** Owner memilih A, B, atau C untuk P2-08, dan ya atau tidak untuk ekspor harian manual.
**Catatan:** Tutup buku sebaiknya dilakukan setelah "Menunggu Sinkron" sudah 0.

## Hapus fitur tanda belanja bahan — 2026-12-18 19:30

**Tujuan:** Hapus fitur "tandai sebagai belanja bahan" dari kode. Semua kategori di server sudah `is_stock=false` (diverifikasi owner).
**Putusan:** Owner memilih hapus fitur (bukan sekadar matikan). Kolom `is_stock` di Supabase dihapus setelah commit ini dipasang dan lolos CI, bukan sebelumnya. Kolom `is_stock` di SQLite perangkat dibiarkan (tidak dihapus, hanya tidak dipakai) karena tidak ada migrasi penghapusan kolom. Semua pengeluaran sekarang mengurangi untung bersih.
**Belum:** (1) Kolom `is_stock` di Supabase belum dihapus. Jangan dihapus sebelum CI hijau dan HP sudah sinkron dengan kode baru. Kalau commit ini di-revert, kolom harus ditambah lagi karena kode lama mengirim `is_stock`. (2) Risiko penghitungan ganda: belanja bahan yang dicatat sebagai pengeluaran dan juga sudah masuk HPP menu akan dihitung dua kali. Operasional: jangan catat belanja bahan sebagai pengeluaran. (3) Angka untung di laporan bisa turun karena pengeluaran bahan kini ikut mengurangi.
**Berkas:** `lib/core/local_db/local_db_expense_categories.dart` (diubah), `lib/core/local_db/local_db_reports.dart` (diubah), `lib/models/expense_category.dart` (diubah), `lib/screens/kelola/expense_categories_tab.dart` (diubah: dialog, subtitle, toggle dihapus), `lib/screens/reports/reports_details_card.dart` (diubah: teks info "Belanja & biaya lain"), `lib/services/ai_report_service.dart` (diubah: `total_stock_purchases` dihapus), `lib/services/expense_service.dart` (diubah), `lib/services/report_service.dart` (diubah), `lib/services/sync_runner_expenses_push.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** (1) CI hijau untuk commit ini. (2) Tes di HP: buka Kelola Data > Pengeluaran, pastikan tidak ada toggle, dan kategori bisa dibuat, diubah, dinonaktifkan. (3) Tes laporan: angka Belanja & biaya lain sesuai pengeluaran. (4) Setelah lolos, owner menjalankan di Supabase: `alter table expense_categories drop column is_stock;`
**Catatan:** Label berubah: dialog "Tandai sebagai belanja bahan?" dan tooltip "Tandai belanja bahan mentah" dihapus. Subtitle "Belanja bahan: biayanya lewat modal per menu" dihapus. Teks info "Belanja & biaya lain" diubah.

## Hapus 15 simbol kode mati — 2026-12-19 16:30

**Tujuan:** Hapus kode mati yang sudah diverifikasi tidak punya pemanggil (audit grep, dicek manual satu per satu).
**Putusan:** Owner memilih hapus bila tidak menyebabkan masalah. Dihapus: `LocalDb.deleteCategory`, `markCategorySynced`, `markProductSynced`, `replaceAllCategories`, `replaceAllProducts`, `replaceAllExpenseCategories`, `replaceAllExpenseItems`, `archiveVoidedOpenOrder`, `countVoidedOpenOrders`, `deleteAuthCache`, `isDateClosed`, `remapOpenOrderItemProductId`, `remapTransactionItemProductId`, getter `isNarrow` (breakpoints), getter `isSplit` (transaction). Bukan dihapus (override framework, bukan kode mati): `didChangeAppLifecycleState`, `updateShouldNotify`, `formatEditUpdate`.
**Belum:** Hasil CI (analyze dan test) untuk commit `0ea02f3` belum dicek. Kalau CI merah, penyebab paling mungkin adalah import yatim; periksa dulu sebelum mengubah apa pun.
**Berkas:** `lib/core/local_db/local_db_categories.dart` (diubah), `local_db_products.dart` (diubah), `local_db_expense_categories.dart` (diubah), `local_db_expense_items.dart` (diubah), `local_db_voided_open_orders.dart` (diubah), `local_db_auth.dart` (diubah), `local_db_closings.dart` (diubah), `local_db_open_orders.dart` (diubah), `local_db_transactions.dart` (diubah), `lib/core/breakpoints.dart` (diubah), `lib/models/transaction.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** (1) Push commit `0ea02f3` ke `origin main`. (2) Baca hasil CI untuk commit itu. (3) Kalau hijau, tutup entri ini dan tandai keputusan `LocalDb.deleteCategory` di bagian Belum sebagai selesai.
**Catatan:** Test di `test/` tidak mereferensikan `isSplit` maupun `isNarrow`, jadi tidak ada file tes yang perlu diperbarui (§9). Commit kode dan point.md dipisah sesuai CLAUDE.md.

## CI hijau untuk penghapusan 15 simbol — 2026-12-19 16:45

**Tujuan:** Tutup bagian Belum pada entri "Hapus 15 simbol kode mati".
**Putusan:** Penghapusan dinyatakan aman: CI hijau pada push `b3c83fa` (commit kode `0ea02f3` ikut di dalam push yang sama).
**Belum:** Tidak ada.
**Berkas:** `point.md` (diubah, entri ini).
**Langkah berikutnya:** Tidak ada untuk penghapusan ini. Pembahasan kode mati selesai.
**Catatan:** Hasil run: `Flutter CI` success (1m1s, run 50470492724), `Build Flutter APK` success (4m52s, run 50470492716). `Flutter CI` mencakup `flutter analyze` dan `flutter test`. Commit kode: `0ea02f3`. Commit point.md: `b3c83fa`. Remote memberi peringatan "repository moved" ke `https://github.com/ajat888/NatunaPOS.git`, seperti pada push sebelumnya. Remote itu belum diubah.

## Laporan: pengeluaran per nama, menu terlaris urut rupiah — 2026-12-19 17:20

**Tujuan:** Owner melihat total per jenis pengeluaran untuk periode yang dipilih, diurutkan dari yang terbesar. Penjualan juga diurutkan berdasarkan nominal.
**Putusan:** Periode default tetap Hari ini (pilihan owner). Pengeluaran dijumlahkan per nama saja, tidak dipisah per kategori (pilihan owner). Menu Terlaris diurutkan berdasarkan omzet rupiah, bukan jumlah porsi (pilihan owner). Judul kartu Pengeluaran tetap menghitung jumlah transaksi, bukan jumlah kelompok (keputusan default, tidak diminta owner).
**Belum:** Hasil CI belum dicek. Owner belum mengonfirmasi tampilan di HP.
**Berkas:** `lib/screens/reports/reports_lists.dart` (diubah: `_expensesCard` dikelompokkan per nama), `lib/services/report_service.dart` (diubah: urutan `topProducts` berdasarkan `revenue`), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Cek CI untuk commit kode. (2) Owner buka Laporan, pilih Bulan ini, pastikan Ayam dan Listrik dijumlahkan dan urutannya benar. (3) Owner cek Menu Terlaris, pastikan urutannya berdasarkan omzet.
**Catatan:** Data Listrik bulan ini perlu dicek owner sebelum dipakai untuk keputusan. Pada 16/12/2026 ada dua entri Listrik (Rp 103.000 dan Rp 100.000), dan total bulan ini 6 entri Listrik. Kalau itu tagihan yang sama dicatat dua kali, total per nama akan membesar dan salah.

## CI gagal lalu hijau: Laporan pengeluaran dan menu terlaris — 2026-12-19 17:25

**Tujuan:** Catat hasil CI untuk perubahan Laporan dan perbaikan yang diperlukan.
**Putusan:** Commit `4759957` gagal di `flutter analyze` dengan dua error: (1) penutup `class _ReportsLists` hilang di `reports_lists.dart` saat `_expensesCard` ditulis ulang, (2) import `models/expense.dart` di `reports_screen.dart` menjadi yatim. Keduanya diperbaiki di `624ec70`. CI untuk `624ec70` hijau: `Flutter CI` success (1m7s, run 50474651688), `Build Flutter APK` success (5m1s, run 50474651712).
**Belum:** Owner belum memverifikasi tampilan di HP. Data Listrik 16/12/2026 yang tercatat dua kali belum dicek.
**Berkas:** `lib/screens/reports/reports_lists.dart` (diubah), `lib/screens/reports_screen.dart` (diubah), `point.md` (diubah, entri ini).
**Langkah berikutnya:** (1) Owner buka Laporan, pilih Bulan ini, cek total per nama. (2) Owner cek data Listrik untuk memastikan tidak ada entri ganda. (3) Owner cek urutan Menu Terlaris dan tabel margin, karena keduanya memakai urutan omzet yang sama.
**Catatan:** Urutan `topProducts` berubah dari jumlah porsi ke omzet. Efeknya ada di tiga tempat: kartu Menu Terlaris, tabel margin (`_ReportsMarginTable`), dan laporan AI. Dashboard tidak terpengaruh karena punya pengurutan sendiri.

## Menu terlaris urut porsi, kartu Transaksi dihapus — 2026-12-19 17:40

**Tujuan:** Sesuaikan Laporan dengan permintaan owner: menu terlaris berdasarkan porsi tanpa batas, ikon dibuang, kartu Transaksi dihilangkan.
**Putusan:** Menu Terlaris diurutkan berdasarkan porsi (`qty_sold`), menampilkan semua menu, tanpa ikon bintang. Kartu Transaksi dihapus dari Laporan beserta fungsi `_transactionsCard` dan `_transactionTile`. Pengurutan omzet dibatalkan (diganti kembali ke porsi). Owner meminta tidak menunggu CI.
**Belum:** Hasil CI untuk commit ini belum dicek (atas permintaan owner, itu tugasnya). Owner belum memverifikasi tampilan di HP.
**Berkas:** `lib/screens/reports/reports_lists.dart` (diubah: kartu Transaksi dihapus), `lib/screens/reports/reports_top_products.dart` (diubah: ikon dihapus, batas 10 dihapus), `lib/screens/reports_screen.dart` (diubah: import transaction.dart dihapus), `lib/services/report_service.dart` (diubah: urut porsi), `point.md` (diubah, entri ini).
**Langkah berikutnya:** Owner cek CI dan buka Laporan di HP untuk memastikan kartu Transaksi sudah hilang dan Menu Terlaris menampilkan semua menu.
**Catatan:** Kartu Transaksi juga menjadi sumber daftar yang dipakai `_ReportsLists` untuk pesan kosong. Pesan "Tidak ada transaksi di rentang ini" tetap muncul bila tidak ada transaksi dan tidak ada pengeluaran, sehingga perilaku itu tidak berubah.

## Tampilan Menu Terlaris, Pengeluaran, Keuntungan per Menu — 2026-12-19 17:50

**Tujuan:** Samakan tampilan tiga kartu Laporan dan susun ulang urutannya sesuai permintaan owner.
**Putusan:** Judul Menu Terlaris menjadi "Menu Terlaris (N)" dengan warna hitam. Baris Menu Terlaris dan Keuntungan per Menu dibuat seperti tabel Pengeluaran. Urutan kartu: Menu Terlaris, Pengeluaran, Keuntungan per Menu. Nomor urut di Menu Terlaris tetap dipertahankan (tidak dihapus).
**Belum:** Hasil CI belum dicek (atas permintaan owner). Owner belum memverifikasi tampilan di HP.
**Berkas:** `lib/screens/reports/reports_top_products.dart` (diubah), `lib/screens/reports/reports_margin_table.dart` (diubah), `lib/screens/reports_screen.dart` (diubah: urutan kartu), `point.md` (diubah, entri ini).
**Langkah berikutnya:** Owner buka Laporan di HP dan cek: judul Menu Terlaris hitam dengan jumlah, baris tabel rapi, urutan kartu sesuai.
**Catatan:** Kalau yang dimaksud "teks tidak hitam" hanya nama menu, bilang saja; sekarang nama menu sudah memakai warna teks utama.

## Riwayat: hapus filter Semua, default Penjualan — 2026-12-19 17:55

**Tujuan:** Permintaan owner: chip "Semua" di Riwayat dihilangkan, dan halaman langsung menampilkan Penjualan saat dibuka.
**Putusan:** Nilai `all` dihapus dari enum `HistoryFilter` (tersisa `sales` dan `expenses`). Filter default diganti ke `sales`. Cabang label "Semua" dihapus.
**Belum:** Hasil CI belum dicek (atas permintaan owner). Owner belum memverifikasi di HP.
**Berkas:** `lib/screens/history_screen.dart` (diubah), `point.md` (diubah, entri ini).
**Langkah berikutnya:** Owner buka Riwayat di HP dan pastikan hanya ada chip Penjualan dan Pengeluaran, dengan Penjualan terpilih.
**Catatan:** Tidak ada file lain yang memakai `HistoryFilter` (sudah dicek lewat grep).

## Tiga bug laporan dicatat ke BUG_TRACKER — 2026-12-19 18:40

**Tujuan:** Catat temuan tinjauan laporan ke BUG_TRACKER supaya tidak hilang.
**Putusan:** P2-14 (diskon tidak masuk omzet per menu) dan P2-15 (batas 200 baris pengeluaran) dicatat sebagai TERKONFIRMASI (kode). P3-06 (menu terpecah karena nama berubah) dicatat sebagai PERLU VERIFIKASI. Tidak ada kode yang diubah. Perbaikan belum disetujui owner.
**Belum:** Besar dampak P2-14 belum diukur. Owner perlu menjalankan SQL di BUG_TRACKER (bagian P2-14) untuk membandingkan angka.
**Berkas:** `BUG_TRACKER.md` (diubah: tiga entri baru, ringkasan P2 dan P3 diperbarui), `point.md` (diubah, entri ini).
**Langkah berikutnya:** Owner memutuskan apakah P2-14 dan P2-15 diperbaiki. Untuk P2-14, perbaikan mengubah cara omzet per menu dihitung dan perlu disepakati lebih dulu.
**Catatan:** Bug ini belum diperbaiki. Jangan ubah status ke SELESAI tanpa bukti commit atau hasil query.

## P2-14 dan P2-15 dikerjakan (kode) — 2026-12-19 19:05

**Tujuan:** Laporan per menu memakai omzet bersih diskon (P2-14, opsi A). Kartu Pengeluaran dan daftar transaksi di laporan tidak lagi terpotong 200 baris (P2-15).
**Putusan:** Owner menyetujui P2-15 dan memilih opsi A untuk P2-14: diskon transaksi (manual dan otomatis) dibagi proporsional ke tiap item. Sisa pembulatan masuk ke item terakhir yang bernilai. `unit_price` tetap harga daftar. Ditolak: opsi B (baris diskon terpisah), karena angka per menu tetap kotor.
**Belum:**
- CI belum dicek. Tes owner belum dilakukan. Kedua bug berstatus PERLU VERIFIKASI.
- Tes owner untuk P2-14: buka Laporan, periode Hari ini, bandingkan total omzet per menu dengan "Uang Masuk" dikurangi PPN. Selisihnya harus nol atau mendekati nol.
- Tes SQL ulang setelah transaksi diskon baru: jalankan query pengecekan P2-14 yang sama. Hasil awal: selisih 0 (133 transaksi).
- Belum diperiksa: `reports_top_products.dart` dan `reports_margin_table.dart`. Karena kedua layar membaca data dari sumber yang sama, angka di layar itu juga ikut berubah. Perlu dicek di HP.
- `report_service.dart` masih mengurutkan Menu Terlaris berdasarkan `qty_sold`, bukan omzet (sesuai catatan 19 Des 17:20 di atas, yang belum sinkron dengan kode).
- Pemakai `summary.transactions` belum diperiksa.
**Berkas:**
- `lib/core/local_db/local_db_reports.dart` (diubah): `getProductPerformanceBetween` menghitung omzet bersih, helper `_allocateDiscount` ditambahkan di bagian bawah file. Panjang file 300 baris.
- `lib/services/report_service.dart` (diubah): `getTransactionsBetween` dan `getExpensesBetween` dipanggil dengan `limit: null`.
- `BUG_TRACKER.md` (diubah): P2-14 dan P2-15 jadi PERLU VERIFIKASI.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit kode.
2. Owner tes P2-14 dan P2-15 di HP seperti di bagian Belum.
3. Jika lolos, owner atau Claude mengubah status keduanya menjadi SELESAI dengan bukti commit dan hasil tes.
4. Putuskan apakah Menu Terlaris diurutkan berdasarkan omzet (catatan 19 Des 17:20), dan perbaiki `report_service.dart` jika memang diminta.
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).
- `unit_price` tetap gross (harga daftar), sehingga layar yang menampilkan harga per menu tidak berubah. Hanya omzet, untung, dan laba per item yang berubah.

## Diskon tampil di Riwayat dan Rincian Uang; kartu margin ikut omzet bersih — 2026-12-19 19:35

**Tujuan:** Diskon manual dan otomatis tampil di tiap transaksi (Riwayat) dan per periode (Rincian Uang). Kartu Keuntungan per Menu ikut memakai omzet bersih, sama dengan Menu Terlaris. Menu Terlaris tetap diurutkan berdasarkan qty.
**Putusan:** Owner memilih tampilkan di dua tempat (Riwayat dan Rincian Uang). Owner menegaskan diskon harus terlihat karena nominalnya berbeda tiap periode. Menu Terlaris tetap urut qty.
**Belum:**
- CI belum dicek. Tes owner belum dilakukan.
- Tes owner: di Riwayat, transaksi yang ada diskon menampilkan baris "Diskon manual" atau "Diskon <nama>" dengan nilai negatif, di atas baris pembayaran. Di Rincian Uang, periode yang punya diskon menampilkan baris diskon di bawah Uang Masuk. Diskon transaksi void tidak ikut dihitung.
- Tes owner untuk kartu Keuntungan per Menu: Ayam Goreng Lalapan di data tes (harga Rp 35.000, diskon Rp 5.000) harus tampil Rp 30.000 dan untung Rp 4.000 (13%), sama dengan Menu Terlaris.
- Label Rincian Uang memakai "(sudah dipotong)", karena Uang Masuk sudah setelah diskon.
**Berkas:**
- `lib/services/report_service.dart` (diubah): import `auto_discount_math`, field `totalBillDiscount` dan `autoDiscountByName` di `ReportSummary` (default 0 dan kosong), dihitung di `buildReport` dari transaksi non-void.
- `lib/screens/reports/reports_details_card.dart` (diubah): baris diskon di bawah Uang Masuk.
- `lib/screens/history_screen.dart` (diubah): import `auto_discount_math`.
- `lib/screens/history/history_list_tile.dart` (diubah): helper `_discountLine`, baris diskon sebelum pembayaran.
- `lib/screens/reports/reports_margin_table.dart` (diubah): `_netUnitPrice`, dipakai untuk harga dan persentase margin.
- `BUG_TRACKER.md` (diubah): catatan P2-14 diperbarui.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Cek CI untuk commit kode.
2. Owner tes di HP sesuai daftar di atas.
3. Jika lolos, P2-14 dan P2-15 bisa ditutup SELESAI dengan bukti commit dan tes.
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).
- Sebelumnya saya keliru: di catatan P2-14 saya menulis bahwa kartu margin tidak terpengaruh. Yang benar, kartu itu menghitung margin dari `unit_price` (harga daftar), sehingga harus diubah juga. Ini sudah diperbaiki di commit ini.
- `unit_price` di data laporan tetap harga daftar. Kartu margin sekarang memakai `revenue / qty_sold` untuk harga bersihnya.

## Verifikasi P2-14 dan P2-15 selesai — 2026-12-19 20:34

**Tujuan:** Mencatat hasil verifikasi untuk P2-14 dan P2-15.
**Putusan:** Owner konfirmasi CI hijau dan tes lolos untuk commit `f38f59e` (kode laporan) dan `873c34e` (tampilan diskon dan kartu margin). P2-14 dan P2-15 ditandai SELESAI di BUG_TRACKER.md.
**Belum:**
- Daftar tes yang dijalankan owner tidak dicatat per nama. Jika butuh bukti terpisah, owner perlu menulis daftarnya.
- Dua layar yang belum diperiksa di HP sejak perubahan: `reports_top_products.dart` (Menu Terlaris). Menu Terlaris tetap urut qty sesuai keputusan owner.
- Pemakai `summary.transactions` selain Riwayat belum diperiksa.
**Berkas:**
- `BUG_TRACKER.md` (diubah): P2-14 dan P2-15 jadi SELESAI. Ringkasan P2: 4 belum, 11 selesai.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Pilih bug P2 berikutnya dari daftar belum: P2-01, P2-06, P2-07, P2-08. P2-08 masih ditahan sampai owner memilih opsi A, B, atau C dari catatan 19 Des 19:05.
2. Untuk P2-06, keputusan permanen baris hilang di server masih terbuka.
**Catatan:** Verifikasi di sesi ini statis. Bukti final dari CI dan tes owner.

## Tombol kembali: tekan dua kali untuk keluar — 2026-12-19 21:40

**Tujuan:** Tombol kembali di layar utama tidak langsung menutup aplikasi. Tekan pertama menampilkan "Tekan sekali lagi untuk keluar". Tekan kedua dalam 2 detik menutup aplikasi.
**Putusan:** Owner memilih peringatan berlaku di tab mana pun (bukan kembali ke Beranda dulu). Owner memilih peringatan biasa untuk semua kondisi, termasuk saat masih ada data menunggu sinkron.
**Belum:** CI belum dicek. Tes owner belum dilakukan.
- Tes owner: tekan kembali sekali di tab Beranda, POS, Riwayat, Pengeluaran, dan Pengaturan. Harapan: muncul SnackBar, aplikasi belum keluar. Tekan kembali kedua dalam 2 detik: aplikasi keluar.
- Tes owner: tekan kembali setelah 2 detik: hanya muncul SnackBar lagi.
- Tes owner: buka drawer lalu tekan kembali: drawer tertutup, aplikasi tidak keluar dan tidak muncul SnackBar.
**Berkas:**
- `lib/screens/main_layout.dart` (diubah): import `SystemNavigator`, field `_lastBackPress`, method `_onBackPressed`, `Scaffold` dibungkus `PopScope(canPop: false)`.
- `point.md` (diubah, entri ini).
**Langkah berikutnya:** Cek CI, lalu tes owner sesuai daftar di atas.
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).
- Memakai `onPopInvokedWithResult`, bukan `onPopInvoked` yang sudah deprecated di Flutter 3.24.
- Tidak ada bug ID di BUG_TRACKER.md untuk perubahan ini, jadi tracker tidak diubah.

## Tes tombol kembali lolos; cek multi-toko dan multi-akun — 2026-12-19 21:50

**Tujuan:** Catat hasil tes tombol kembali. Menjawab pertanyaan owner: apakah satu perangkat atau satu akun bisa membuat lebih dari satu toko.
**Putusan:** Owner konfirmasi CI hijau dan tes lolos untuk commit `34d7631` dan `2ea4478`.
**Temuan (baca kode, belum diuji di HP):**
- Satu akun hanya punya satu toko. Info toko disimpan di `store_settings` dengan satu baris per `user_id`. Pull mengambil `limit(1)`. Tidak ada entitas toko terpisah dan tidak ada layar untuk membuat toko kedua.
- Server memisahkan data per akun lewat `user_id` dan RLS. Dua akun berbeda tidak saling melihat data di server.
- Di perangkat yang sama, semua akun memakai satu database lokal `natunapos.db`. Tabel lokal tidak punya `user_id`. Logout hanya menghapus sesi dan password tersimpan, tidak menghapus data lokal.
- Akibatnya, akun B yang login di perangkat yang pernah dipakai akun A akan melihat produk, transaksi, riwayat, dan pengeluaran milik A yang sudah tersinkron. Nomor nota melanjutkan dari data A. Info toko di `AppSettings` (SharedPreferences) juga global per perangkat.
- Satu-satunya pengaman: login akun lain ditolak jika ada data belum tersinkron milik akun sebelumnya (`_ensureNoForeignPending`). Data yang sudah tersinkron tidak dilindungi.
**Belum:**
- Temuan di atas belum diuji di HP. Tes yang disarankan: login A, buat produk, sync, logout, login B, lalu cek apakah produk A muncul.
- Keputusan owner: pemisahan per akun di perangkat, atau hapus data lokal saat ganti akun (dengan konfirmasi jika masih ada data belum sinkron).
**Berkas:** `point.md` (diubah, entri ini). Tidak ada perubahan kode.
**Langkah berikutnya:** Owner memutuskan apakah dua akun di satu perangkat didukung atau tidak. Setelah itu scope perbaikan diajukan dulu.
**Catatan:** AI_RULES §17 menetapkan satu perangkat kasir per toko. Skenario akun ganti di perangkat yang sama bertentangan dengan model itu, jadi perlu keputusan owner, bukan perbaikan diam-diam.

## Listrik dan penomoran nota — 2026-12-20 17:50

**Tujuan:** Menutup dugaan duplikat Listrik dan mencatat status P2-08.
**Putusan:**
- Listrik bukan duplikat. Pembelian token isi ulang, kadang lebih dari 3 kali sehari karena kWh. Tidak ada perubahan data. Total per nama di Laporan sudah benar.
- Ekspor harian manual ke Download: tidak dikerjakan sekarang (pilihan owner).
- Scope P2-08 opsi A (nota dianggap sama jika nomor, waktu, dan total cocok) disetujui owner secara prinsip, tetapi kode belum diubah.
- Usulan owner: jika nomor sudah terpakai, server menulis nomor baru berdasarkan nomor terakhir. Bertentangan dengan AI_RULES §17.2 (penomoran dari server dilarang). Belum diputuskan.
- Reset harian: asumsi sementara nomor reset per hari seperti format NTN-DDMMYY-N sekarang.
**Belum:**
- Keputusan §17.2: pertahankan atau cabut. Belum dijawab owner.
- Struk offline: dilewati owner, belum dibahas.
- SQL cek nota ganda di `transactions` belum dikirim owner.
- Kode P2-08 belum diubah.
**Berkas:**
- `lib/services/sync_runner_push.dart` (belum disentuh; probe nota di `_pushTransactions`).
- `point.md` (diubah, entri ini).
**Langkah berikutnya:**
1. Owner menjawab keputusan §17.2.
2. Owner mengirim hasil SQL cek nota ganda.
3. Setelah keduanya masuk, susun scope P2-08 dan minta persetujuan sebelum mengedit.
**Catatan:** Catatan 19/12 yang menyebut 6 entri Listrik dan duplikat 16/12 keliru. Data menunjukkan 10 entri (2 di November, 8 di Desember). Kedua entri 16/12 adalah pembelian terpisah (id 51 dan 54), bukan duplikat.

## Logo NatunaPOS di splash dan login — 2026-12-20 20:40

**Tujuan:** Ganti ikon dompet di splash dan layar login dengan logo dari folder `android/`. Animasi splash: logo muncul dengan pop, lalu zoom keluar sambil memudar (opsi 1A).
**Putusan:**
- Logo yang dipakai: `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` (192×192, satu-satunya logo di folder `android/`). Disalin ke `assets/images/natuna_logo.png`, file asli di `android/` tidak diubah.
- Animasi splash: scale 0→1.15→1.0 (pop), tahan, lalu scale 1→3 sambil opacity 1→0. Teks judul, tagline, dan credit tetap seperti sebelumnya.
- Layar login: logo 96 px menggantikan ikon dompet. Ikon dompet di drawer dan tempat lain tidak diubah.
**Belum:**
- Tes di HP: apakah pop dan zoom-away terlihat sesuai, dan apakah kotak tepi logo menyatu dengan latar navy (warna latar logo #0E4A80 vs tema #0F4C81, beda tipis).
- Logo di splash pudar sebelum transisi ke login, sementara teks tetap terlihat. Jika owner ingin logo tetap, perlu keputusan.
**Berkas:**
- `assets/images/natuna_logo.png` (dibuat, salinan dari `android/.../mipmap-xxxhdpi/ic_launcher.png`)
- `pubspec.yaml` (diubah: blok `assets:` di bawah `flutter:`)
- `lib/screens/splash_screen.dart` (diubah: `_logoScale`, `_logoOpacity` menggantikan `_scaleLogo`, `_fadeLogo`; build memakai `Image.asset`)
- `lib/screens/login_screen.dart` (diubah: `_buildBranding` memakai `Image.asset`, `const` dilepas dari Column)
**Langkah berikutnya:**
1. Cek CI hijau untuk commit ini.
2. Owner tes di HP: buka aplikasi dari awal, lihat splash dan login.
**Catatan:**
- Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).
- `android/` tidak disentuh (AI_RULES §2).

## Perbaikan lint CI logo splash dan login — 2026-12-20 20:45

**Tujuan:** CI `flutter analyze` gagal pada commit `f2e8cc1` dengan 13 issue.
**Putusan:** Error `const_with_non_const` di `splash_screen.dart` (7 baris) disebabkan `Tween` dan `ConstantTween` yang diberi `const`. Keduanya tidak dipakai sebagai const di proyek ini, jadi `const` dihapus. Info `prefer_const_constructors` di `login_screen.dart` (6 baris) diperbaiki dengan menambah `const` pada `SizedBox` dan `Text` di `_buildBranding`.
**Belum:** CI untuk commit `dca1487` belum dicek. Tes owner di HP belum dilakukan.
**Berkas:**
- `lib/screens/splash_screen.dart` (diubah: `const` dihapus dari Tween)
- `lib/screens/login_screen.dart` (diubah: `const` ditambah)
- `point.md` (diubah, entri ini, tidak di-commit)
**Langkah berikutnya:** Cek CI untuk `dca1487`. Jika hijau, owner tes splash dan login di HP.
**Catatan:** Kesalahan ini lolos karena verifikasi di sesi sebelumnya statis. Analyzer dijalankan hanya di GitHub Actions (AI_RULES §14).

## Transisi splash: Circular Reveal dan perbaikan tumpang tindih — 2026-12-20 21:10

**Tujuan:** Ganti transisi splash ke Circular Reveal. Perbaiki teks splash yang menempel di layar login (terlihat di rekaman Scale + Fade).
**Putusan:** Owner memilih Circular Reveal. Lingkaran membesar dari pusat logo (diambil lewat GlobalKey) sampai menutupi layar, durasi 700 ms, kurva easeInOutCubic. Teks splash tertutup lingkaran saat transisi, sehingga tidak lagi tumpang tindih dengan form login. Logo, pop, dan zoom-away tidak diubah.
**Belum:** CI dan tes owner di HP belum dilakukan. Kalau lingkaran terasa lambat di HP, durasi bisa dikurangi.
**Berkas:** `lib/screens/splash_screen.dart` (diubah: transisi `PageRouteBuilder` pakai `ClipPath` dengan `_CircleRevealClipper`; helper `_farthestCornerDistance`; `GlobalKey` di logo; import `dart:math`).
**Langkah berikutnya:** Cek CI. Owner tes di HP: buka aplikasi dari awal, lihat lingkaran dari logo dan pastikan teks splash tidak tampak di layar login.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## Logo splash disamakan dengan ikon HP — 2026-12-20 21:50

**Tujuan:** Logo di splash harus sama dengan ikon yang tampil di HP.
**Putusan:** `assets/images/natuna_logo.png` diganti salinan dari `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` (commit `8ef68d8`). Karena splash dan login memakai file yang sama, logo di login ikut berubah. Kode di `splash_screen.dart` dan `login_screen.dart` tidak diubah.
**Belum:** Tes di HP belum dilakukan.
**Berkas:**
- `assets/images/natuna_logo.png` (diubah, salinan dari ikon xxxhdpi terbaru)
- `point.md` (diubah, entri ini)
**Langkah berikutnya:** Cek CI. Owner cek di HP bahwa logo splash sama dengan ikon launcher.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## Warna logo: launcher navy, login navy transparan, splash — 2026-12-21 13:50

**Tujuan:** (1) Ikon launcher: glyph putih di atas latar navy. (2) Splash tetap putih. (3) Logo di halaman login: navy di atas latar transparan.
**Putusan:**
- Poin 1 dikerjakan: kelima `mipmap-*/ic_launcher.png` diberi latar navy `#0F4C81`, glyph putih tetap, ukuran per densitas tidak berubah. Ini menyentuh `android/`, yang biasanya dilarang (AI_RULES §2), tetapi owner meminta langsung perubahan ikon ini.
- Poin 3 dikerjakan: dibuat `assets/images/natuna_logo_navy.png` (192 px), glyph dari logo putih dengan warna navy dan alpha yang sama. Login memakai file ini. `natuna_logo.png` (putih transparan) tetap dipakai splash.
- Poin 2 belum diubah. Ada dua arti yang mungkin, dan keduanya berbeda: (a) splash native Android (`android/.../drawable/launch_background.xml`) sudah putih dan tidak diubah; (b) splash Flutter (`lib/screens/splash_screen.dart`) saat ini latar navy dengan teks putih. Owner harus memilih arti yang dimaksud.
**Belum:**
- Poin 2: owner perlu memilih (a) atau (b). Kalau (b), splash perlu latar putih, logo navy, dan teks navy. Circular Reveal dari putih ke login putih tidak akan terlihat, jadi transisinya perlu diubah juga.
- Tes di HP untuk ikon launcher dan logo login belum dilakukan.
**Berkas:**
- `android/app/src/main/res/mipmap-{hdpi,mdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png` (diubah, latar navy)
- `assets/images/natuna_logo_navy.png` (dibuat)
- `lib/screens/login_screen.dart` (diubah, memakai `natuna_logo_navy.png`)
- `pubspec.yaml` (diubah, daftar asset baru)
- `assets/images/natuna_logo.png`, `lib/screens/splash_screen.dart`, `launch_background.xml` (belum disentuh)
**Langkah berikutnya:**
1. Owner menjawab poin 2: (a) splash native tetap putih, atau (b) splash Flutter dibuat putih.
2. Cek CI untuk commit kode ini.
3. Owner tes di HP: ikon di launcher, logo navy di login.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14). Pekerjaan launcher ada di `android/` atas permintaan langsung owner.

## Keputusan poin 2 (splash) — 2026-12-21 13:45

**Putusan:** Owner memilih (a): splash native Android tetap putih, tidak ada yang diubah. Splash Flutter (`splash_screen.dart`, latar navy dengan teks putih) juga tidak diubah.
**Belum:** Tidak ada.
**Berkas:** `android/app/src/main/res/drawable/launch_background.xml`, `lib/screens/splash_screen.dart` (belum disentuh).
**Langkah berikutnya:** Cek CI untuk commit `26bb5f8`. Owner tes ikon launcher dan logo login di HP.
**Catatan:** Poin 2 di entri sebelumnya sudah diputuskan, jangan dibuka lagi kecuali owner meminta.

## Logo toko di drawer samakan dengan login — 2026-12-21 13:55

**Tujuan:** Ikon toko (`Icons.storefront`, biru) di header drawer diganti logo navy transparan, sama dengan halaman login.
**Putusan:** Pakai `assets/images/natuna_logo_navy.png`, ukuran 32 px (sama dengan ukuran ikon sebelumnya). Padding di header drawer dibuat tidak `const` karena `Image.asset` tidak bisa const.
**Belum:** Tes di HP belum dilakukan. CI belum dicek untuk commit ini.
**Berkas:** `lib/screens/main_layout_drawer.dart` (diubah, baris ~145–150). Ikon `Icons.storefront_outlined` di `settings_screen.dart` belum disentuh; itu ikon menu, bukan logo.
**Langkah berikutnya:** Cek CI. Owner cek di HP: logo di header drawer navy transparan, ukurannya pas dengan teks NatunaPOS.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14).

## Lint const di header drawer — 2026-12-21 14:00

**Tujuan:** CI `6b162a4` gagal dengan 8 info `prefer_const_constructors` di `main_layout_drawer.dart` (baris 151–166).
**Putusan:** Penyebabnya, `Row` header tidak bisa lagi `const` setelah `Image.asset` dipasang. Akibatnya `SizedBox`, `Column`, dan dua `Text` di dalamnya ikut kehilangan `const`. Saya tambahkan `const` pada `SizedBox(width: 12)`, `Column`, `Text` pertama dan kedua, dan `SizedBox(height: 2)`. `Padding` sudah `const` sejak sebelumnya, jadi tidak diubah.
**Belum:** CI untuk commit ini belum dicek. Tes di HP belum dilakukan.
**Berkas:** `lib/screens/main_layout_drawer.dart` (diubah, 5 baris di header).
**Langkah berikutnya:** Cek CI. Owner cek di HP: logo navy transparan di header drawer, teks NatunaPOS tampil seperti sebelumnya.
**Catatan:** Verifikasi statis. Flutter tidak dijalankan (AI_RULES §14). Ini kesalahan saya di commit `6b162a4`: saya tidak mencek analyzer sebelum push.

## Koreksi lint drawer (putaran kedua) — 2026-12-21 14:05

**Putusan:** Analyzer kedua melaporkan 3 `unnecessary_const` di `main_layout_drawer.dart` (baris 155, 163, 164). Ini karena `Column` sudah `const`, jadi `const` pada anaknya berlebihan. Ketiga `const` itu dihapus (commit `660f728`). `const` pada `SizedBox(width: 12)` dan `Column` tetap.
**Belum:** Build APK untuk `660f728` masih berjalan. Tes di HP belum dilakukan.
**Berkas:** `lib/screens/main_layout_drawer.dart` (diubah).
**Langkah berikutnya:** Cek Build APK untuk `660f728`. Owner tes di HP.
**Catatan:** Flutter CI untuk `660f728` hijau. Dua commit sebelumnya (`6b162a4` dan `f21d454`) gagal di analyzer karena saya tidak memverifikasi lint sebelum push.

## Preview tablet tanpa perangkat (Dashboard) — 2026-12-22 06:15

**Tujuan:** Melihat tampilan Dashboard di 4 ukuran tablet/HP tanpa perangkat fisik, lewat GitHub Actions. Hasil berupa PNG.
**Putusan:** Layar yang dirender: Dashboard (dipilih owner). Login bisa dirender tanpa refactor, tetapi owner memilih Dashboard. Dashboard tidak perlu refactor `lib/` karena `_load()` menangkap semua error (`catch (_)`), jadi layar tampil dalam keadaan kosong (angka nol, "—"). Ini hanya cukup untuk mengecek tata letak, bukan data nyata. Ukuran: 390×844, 800×1280, 1280×800, 960×600 (DPR 1). Font: Roboto dimuat lewat `FontLoader` di test dari `preview/assets/Roboto.ttf`, bukan lewat `pubspec.yaml`, supaya tidak ikut masuk ke APK. Owner menyetujui "muat font dari aset"; penempatan di `preview/` adalah keputusan pelaksana. Artifact yang diunggah adalah `build/tablet_preview/` (tempat PNG dibuat), bukan `preview/` (isinya hanya kode test).
**Belum:** Belum dijalankan. Flutter tidak dipasang di sesi ini (AI_RULES §14). Verifikasi hanya lewat run workflow `Tablet Preview` di GitHub Actions. Belum diketahui apakah `DashboardScreen` memunculkan pending timer atau spinner yang tidak berhenti di test; `pump` dengan durasi tetap dipakai, bukan `pumpAndSettle`.
**Berkas:**
- `preview/tablet_preview_test.dart` (dibuat, 70 baris)
- `preview/assets/Roboto.ttf` (dibuat, salinan Roboto variable OFL 488 KB dari `/usr/share/fonts`)
- `.github/workflows/tablet_preview.yml` (dibuat, workflow_dispatch)
- `point.md` (diubah, entri ini)
- `.github/workflows/flutter_ci.yml`, `android/`, `pubspec.yaml`: tidak disentuh
**Langkah berikutnya:**
1. Push commit ke `main`. Remote repo ini HTTPS, bukan SSH seperti di AGENTS.md; push dari sesi ini perlu kredensial.
2. Jalankan workflow "Tablet Preview" dari tab Actions (workflow_dispatch).
3. Jika `flutter analyze` di CI (`flutter_ci.yml`) mengeluh soal `preview/`, perbaiki lint di file itu, bukan dengan mengecualikannya.
4. Unduh artifact `tablet-preview` dan periksa 4 PNG. Teks dan layout dicek; angka masih nol.
**Catatan:** Font Roboto variable dimuat dengan instance default (Regular). Berat teks bold mungkin tidak sama dengan HP. Angka di layar nol karena data tidak ada di test; lebar teks dengan angka asli bisa berbeda.

## Terapkan patch preview tablet + lengkapi font — 2026-12-22 13:21

**Tujuan:** Menerapkan `tablet_preview.patch` ke `main` dan membuatnya benar-benar bisa jalan.
**Putusan:** Patch diterapkan apa adanya, kecuali dua hal. (1) `preview/assets/Roboto.ttf` ditambahkan karena file itu disebut di entri sebelumnya tetapi tidak ikut di patch; tanpa file itu test gagal membaca font. Font diunduh dari googlefonts/roboto (`Roboto-Regular.ttf`, 515.100 byte, OFL). (2) `previewTheme()` juga memasang Roboto pada `appBarTheme.titleTextStyle`; tanpa itu judul AppBar memakai font default test (Ahem) sehingga tampil kotak.
**Belum:** Workflow `Tablet Preview` belum dijalankan (workflow_dispatch butuh token GitHub; sesi ini tidak punya). Hasil CI `flutter_ci` untuk commit ini belum dicek.
**Berkas:** `preview/tablet_preview_test.dart` (diubah), `preview/assets/Roboto.ttf` (dibuat), `.github/workflows/tablet_preview.yml` (dibuat), `point.md` (diubah).
**Langkah berikutnya:**
1. Owner jalankan workflow "Tablet Preview" dari tab Actions.
2. Unduh artifact `tablet-preview`, periksa 4 PNG.
3. Jika `flutter analyze` mengeluh soal `preview/`, perbaiki lint di file itu.
**Catatan:** Ikon MaterialIcons kemungkinan tidak termuat di test sehingga bisa tampil kotak; yang valid hanya tata letak dan teks.

## Perbaiki lint preview tablet setelah CI merah — 2026-12-22 13:35

**Tujuan:** Memperbaiki dua temuan `flutter analyze` pada commit `2ab71fc` (Flutter CI gagal di Analyze project source).
**Putusan:** `import 'dart:typed_data'` dihapus karena `package:flutter/services.dart` sudah mengekspornya (`unnecessary_import`). Pemanggilan `SharedPreferences.setMockInitialValues` dan import `shared_preferences` dihapus karena berada di luar folder `test/` sehingga kena `invalid_use_of_visible_for_testing_member`; tanpa mock, `SharedPreferences.getInstance()` melempar dan ditangkap `catch (_)` di `_load()`, hasil render tetap keadaan kosong (angka nol) yang memang tujuan preview.
**Belum:** Workflow `Tablet Preview` belum dijalankan (butuh token GitHub). `flutter_ci` untuk commit perbaikan ini belum dicek.
**Berkas:** `preview/tablet_preview_test.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Cek `flutter_ci` hijau. 2. Owner jalankan workflow "Tablet Preview" dari tab Actions. 3. Unduh artifact `tablet-preview` dan periksa 4 PNG.
**Catatan:** `shared_preferences` tidak lagi diimpor oleh file test; `_load()` yang menangkap kegagalan plugin.

## Terapkan data contoh + 2 perangkat di preview tablet — 2026-12-22 13:45

**Tujuan:** Menyatukan patch `tablet_preview.patch` (versi dua perangkat) dengan perbaikan lint yang sudah di-push, supaya PNG berisi angka contoh dan berukuran sesuai perangkat.
**Putusan:** Bagian `lib/screens/dashboard_screen.dart` di patch belum masuk commit sebelumnya, sekarang diterapkan: kelas `DashboardPreviewData` + parameter opsional `previewData`; bila diisi, `_load()` langsung memakai angka itu tanpa Supabase/ExpenseService/LocalDb. Test memakai `previewDevices`: vivo V40 2400×1080 (DPR 2.625) dan Tab A9 1340×800 (DPR 1.5), dengan data contoh 1.250.000 / 42 / 180.000. Dua hal dari patch ditolak karena sudah terbukti merah di CI: `import 'dart:typed_data'` dan `SharedPreferences.setMockInitialValues` (di luar `test/`). `previewTheme()` tetap memasang Roboto di judul AppBar.
**Belum:** Workflow `Tablet Preview` belum dijalankan (butuh token). `flutter_ci` untuk commit ini belum dicek. Ikon Material masih berisiko tampil kotak.
**Berkas:** `lib/screens/dashboard_screen.dart` (diubah, 468 baris), `preview/tablet_preview_test.dart` (diubah, 76 baris), `preview/assets/Roboto.ttf` + `.github/workflows/tablet_preview.yml` (tidak berubah).
**Langkah berikutnya:** 1. Cek `flutter_ci` hijau untuk commit ini. 2. Owner jalankan workflow "Tablet Preview". 3. Unduh artifact `tablet-preview`, periksa 2 PNG (angka terisi, layout tidak terpotong).
**Catatan:** Dashboard di vivo V40 hanya 411 dp tinggi; kalau isi terpotong, preview menunjukkan perlu scroll, bukan bug. Entri 07:00 di atas sudah tidak berlaku karena isinya baru diterapkan sekarang.

## Padatkan Dashboard untuk layar pendek — 2026-12-22 15:03

**Tujuan:** Dashboard landscape muat tanpa scroll di vivo V40 (411 dp) dan Tab A9 (533 dp).
**Putusan:** Patch `padatkan.patch` diterapkan pada bagian kode saja (hunk `point.md` tidak cocok karena entri sesi ini sudah berbeda; isinya ditulis ulang di sini). Owner memilih "padatkan kartu saja". Tidak ada elemen yang dihapus atau dipindah (AI_RULES §16.1). Perubahan hanya saat tinggi layar di bawah 600 dp (`Breakpoints.shortHeight`): padding layar 24→12, padding kartu ringkasan 24→12, ukuran angka 32→24, jarak judul-angka 16→8, dan jarak antar-bagian 16→8. Kartu Target Biaya Tetap ikut padding 12. `_SignalCard` (kartu sinkronisasi dan kartu lain) tidak diubah karena dipakai bersama.
**Perkiraan:** Pemadatan kecil. Tinggi isi turun sekitar 10–15%. Untuk vivo (sekitar 307 dp ruang isi) perkiraan tetap belum muat, sehingga tetap perlu scroll. Untuk Tab A9 (sekitar 453 dp ruang isi) juga kemungkinan belum muat. Ini perkiraan, belum diukur.
**Belum:** Belum dijalankan di Flutter. Belum diverifikasi di CI. Angka perkiraan perlu dicek dengan PNG dari workflow `Tablet Preview`.
**Berkas:**
- `lib/core/breakpoints.dart`: `shortHeight` dan `isShortHeight(context)`
- `lib/screens/dashboard_screen.dart`: padding, gap, dan ukuran kartu ringkasan saat layar pendek
- `lib/screens/dashboard/dashboard_target_card.dart`: padding saat layar pendek
- `point.md` (diubah)
- `flutter_ci.yml`, `android/`, `pubspec.yaml`: tidak disentuh
**Langkah berikutnya:** Push commit, cek `flutter_ci` hijau, lalu jalankan workflow Tablet Preview dan periksa 2 PNG. Jika vivo atau Tab A9 masih harus scroll dan owner ingin tanpa scroll, perlu keputusan lanjutan: memindahkan Target Biaya Tetap, Status Sinkronisasi, dan banner Kasir ke layar lain.
**Catatan:** File `padatkan.patch` dari lampiran tidak punya newline di akhir sehingga `git apply` menolak dengan "corrupt patch at line 170"; salinan sementara di `/tmp/padatkan.patch` ditambah newline dulu sebelum diterapkan.

## Preview Halaman Laporan dengan data contoh — 2026-12-22 16:11

**Tujuan:** Preview Laporan untuk vivo V40 (2400×1080, landscape) dan Samsung Tab A9 LTE (1340×800, landscape), dengan angka contoh.
**Putusan:** Owner memilih PNG dengan data contoh, angka sama dengan Dashboard (penjualan Rp 1.250.000, 42 transaksi, pengeluaran Rp 180.000). Owner menyetujui perubahan kecil `lib/screens/reports_screen.dart`: parameter opsional `previewSummary` di `ReportsScreen`. Jika diisi, `_load()` memakai nilai itu dan tidak memanggil `ReportService` (SQLite). Jika `null`, perilaku aplikasi tidak berubah. Pemadatan layout tidak diterapkan ke Laporan (belum diminta).
**Data contoh:** `cashExpected` diisi sama dengan penjualan (semua tunai), `qrisTotal` 0. Daftar transaksi, pengeluaran, void, produk, dan grafik kosong. Grafik harian dan jam kemungkinan tampil kosong atau tidak tampil.
**Belum:** Belum dijalankan. Belum diverifikasi di CI. Belum tahu apakah bagian grafik kosong menyebabkan error saat render (pembagian dengan nol). Ini perlu dicek di PNG.
**Berkas:**
- `lib/screens/reports_screen.dart`: parameter `previewSummary` dan jalur `_load()` untuk preview.
- `preview/tablet_preview_test.dart`: ditulis ulang. Helper `renderAndSave` dipakai Dashboard dan Laporan.
- `point.md` (diubah)
- `flutter_ci.yml`, `android/`, `pubspec.yaml`: tidak disentuh
**Langkah berikutnya:** Jalankan workflow Tablet Preview. Periksa 4 PNG Laporan. Jika ada error grafik kosong, perbaiki di sisi test (data) atau di widget, sesuai keputusan owner.
**Catatan:** Hunk `preview/tablet_preview_test.dart` di `laporan.patch` dibuat dari versi yang masih memakai `SharedPreferences`; versi sekarang sudah tidak memakainya, jadi helper `renderAndSave` ditulis manual dan bagian SharedPreferences tidak dikembalikan. Hunk `point.md` juga ditulis ulang manual di sini.

## Dialog Pembayaran dua kolom di tablet landscape — 2026-12-22 23:10

**Tujuan:** Dialog Pembayaran di tablet landscape (tinggi layar di bawah 600 dp) tidak perlu scroll panjang.
**Putusan:** Owner memilih dua kolom saat layar pendek dan bukan compact. Kiri: daftar item, rincian, total. Kanan: metode bayar, uang diterima, status, cetak struk, pesan error. Semua elemen tetap ada, hanya posisinya berpindah. Lebar dialog 640 dp di mode ini, dibatasi lebar layar. Ditolak: hanya padatkan (perkiraan masih perlu scroll), dan dialog layar penuh (tampilan berbeda dari dialog biasa).
**Belum:** Belum dijalankan di Flutter dan belum dicek CI. Tinggi kolom kanan (perkiraan sekitar 370 dp) belum diukur. Tab A9 landscape punya tinggi sekitar 533 dp, sehingga ruang dialog kira-kira 453 dp; masih mungkin ada scroll kecil.
**Berkas:** `lib/screens/pos/pos_payment_dialog.dart` (diubah, 467 baris). `android/`, `pubspec.yaml`, `analysis_options.yaml` tidak disentuh.
**Langkah berikutnya:** 1. Cek `flutter_ci` hijau untuk commit `2478bf3`. 2. Owner tes di Tab A9 dan vivo V40 landscape: buka pembayaran pesanan 7 item, lalu cek ada atau tidak scroll. 3. Jika masih scroll di Tab A9, putuskan: padatkan kolom kanan (jarak 16 jadi 8) atau biarkan.
**Catatan:** Ini permintaan terpisah dari "padatkan Dashboard". Jangan digabung. Pemisahan dua kolom memakai `Breakpoints.isShortHeight` dan `Breakpoints.of(context).isCompact` dari `lib/core/breakpoints.dart`.

## Beranda landscape: 4 kartu ringkasan sejajar — 2026-12-22 23:35

**Tujuan:** Beranda di tablet landscape (tinggi di bawah 600 dp) tidak perlu scroll panjang.
**Putusan:** Owner memilih 4 kartu ringkasan dalam satu baris saat layar pendek. Dipilih juga cara lain (dua kolom Beranda; pindah kartu ke layar lain), tetapi belum dikerjakan. Dua kolom Beranda belum diputuskan. Pindah kartu ke layar lain menghapus elemen dari Beranda, jadi keputusannya harus dari owner (AI_RULES §16.1).
**Belum:** Belum dijalankan di Flutter dan belum dicek CI. Apakah masih scroll setelah perubahan ini belum diukur. Kandidat berikutnya: dua kolom Beranda (kiri ringkasan dan Target Biaya Tetap; kanan Status Sinkronisasi, Pesanan Belum Dibayar, Void, Terlaris), atau pindah kartu tertentu ke layar lain.
**Berkas:** `lib/screens/dashboard_screen.dart` (diubah, 488 baris). Kartu ringkasan dipindah ke variabel lokal `cardMasuk`, `cardTransaksi`, `cardKeluar`, `cardSisa` supaya tidak diduplikasi. Mode compact dan mode tinggi tidak berubah.
**Langkah berikutnya:** 1. Cek `flutter_ci` untuk commit ini. 2. Owner tes di Tab A9 landscape: apakah 4 kartu muat dalam satu baris (angka "Rp 1.250.000" harus tidak terpotong). 3. Jika masih scroll, owner memilih: dua kolom Beranda, atau pindah kartu tertentu.
**Catatan:** Dashboard dan POS dialog sudah dibuat dua kolom di commit sebelumnya (`2478bf3`). Perubahan Beranda ini terpisah dari perubahan dialog pembayaran. Jangan digabung.

## Dialog Pembayaran: padatkan saat layar pendek — 2026-12-22 23:55

**Tujuan:** Semua bagian Dialog Pembayaran terlihat tanpa scroll di tablet landscape. Daftar item boleh di-scroll untuk 7 item.
**Putusan:** Owner memilih padatkan saja (bukan dialog layar penuh). Dua kolom dari commit `2478bf3` tetap dipakai. Saat layar pendek: jarak dan padding dikurangi, tinggi daftar item 110 dp (sebelumnya 130), total 18 sp dan status 16 sp (sebelumnya 20), padding tombol nominal cepat 6 dp horizontal supaya "UANG PAS" dan "100.000" tidak turun baris. Semua elemen tetap ada.
**Belum:** Belum dijalankan di Flutter dan belum dicek CI. Foto owner menunjukkan tombol "UANG PAS" dan "100.000" turun baris dan bagian bawah dialog terpotong. Perbaikan ini belum diverifikasi di layar.
**Berkas:** `lib/screens/pos/pos_payment_dialog.dart` (diubah, 477 baris).
**Langkah berikutnya:** 1. Cek `flutter_ci` untuk commit ini. 2. Owner tes di Tab A9 landscape dengan pesanan 7 item: semua tombol satu baris, status dan tombol BATAL/BAYAR terlihat. 3. Jika masih terpotong, kurangi lagi tinggi daftar item atau jarak.
**Catatan:** Ini terpisah dari entri Beranda (`25961e7`). Jangan digabung.

## Cetak struk & PDF closing juga bulanan (awal bulan s/d hari ini) — 2026-12-23 21:25

**Tujuan:** Saat tutup buku, selain laporan harian, struk dan PDF juga memuat laporan bulan berjalan (tanggal 1 s/d hari closing).
**Putusan:** Owner memilih rentang "awal bulan s/d hari ini"; keluaran terpisah (2 struk + 2 PDF; PDF bulanan bernama `<yyyy-MM>_bulanan.pdf` agar tidak menimpa PDF harian); tombol CETAK ULANG STRUK / CETAK ULANG PDF di layar Sudah Closing ikut mencetak harian + bulanan. Pada tanggal 1 laporan bulanan tidak dibuat (sama dengan harian). Laporan bulanan memakai `ReportService.buildReport(from: tgl 1, to: hari closing)` dan target biaya tetap `FixedCostMath.share` untuk rentang yang sama.
**Belum:** Belum dijalankan di Flutter dan belum dicek CI (verifikasi statis saja, Flutter tidak terpasang). Belum diuji di printer Bluetooth.
**Berkas:** `lib/services/printer_closing_receipt.dart` (diubah: parameter `from`, judul "LAPORAN CLOSING BULANAN" + baris Periode), `lib/services/closing_pdf_service.dart` (diubah: parameter `from`, judul/Periode, nama file bulanan, rentang query & ringkasan), `lib/screens/closing_screen.dart` (diubah: `_periodsFor`, `_targetFor(from:)`, loop di `_savePdf` dan `_printClosing`).
**Langkah berikutnya:** 1. Push commit. 2. Cek `flutter_ci` hijau. 3. Owner tes tutup buku di tanggal bukan 1: keluar 2 struk dan 2 PDF (harian `<tanggal>.pdf`, bulanan `<yyyy-MM>_bulanan.pdf`). 4. Cek CETAK ULANG STRUK/PDF juga mencetak keduanya.
**Catatan:** P2-19 (VOID ikut di tabel PDF) tetap berlaku dan kini juga memengaruhi PDF bulanan; belum diperbaiki karena bukan bagian permintaan ini. `closedAt` dipakai untuk tanggal closing di struk/PDF, sedangkan `closingDate` untuk nama file harian (perilaku lama).

## Revert commit 7ce8607 (P2-19 & P3-08 catatan BUG_TRACKER) — 2026-12-24 15:50

**Tujuan:** Membatalkan commit `7ce8607` ("Catat P2-19 dan P3-08: temuan cetak struk dan PDF closing") atas permintaan owner.
**Putusan:** Owner memilih revert penuh, termasuk menghapus entri `point.md` dari `7ce8607` (sadar bertentangan dengan `CLAUDE.md` yang melarang menghapus riwayat diskusi). Alternatif revert hanya `BUG_TRACKER.md` ditolak owner.
**Belum:** Status P2-19 dan P3-08 kembali belum tercatat di `BUG_TRACKER.md`; jika ingin dicatat lagi, buat ulang sebagai entri baru.
**Berkas:** `BUG_TRACKER.md` (diubah: revert `7ce8607`), `point.md` (diubah: entri `7ce8607` dihapus, entri ini ditambahkan).
**Langkah berikutnya:** Push commit revert ke `origin main`, lalu cek hasilnya.
**Catatan:** Entri `point.md` dari `7ce8607` sudah hilang dari repo; untuk melihatnya kembali gunakan `git show 7ce8607:point.md`.

## Tarik commit 9454167 (fast-forward main) — 2026-12-24 16:10

**Tujuan:** Menarik commit `9454167` (revert `7ce8607`) ke `main` lokal.
**Putusan:** `main` di-fast-forward dari `49a9720` ke `9454167`; tidak ada merge commit. Working tree dibiarkan: `lib/screens/closing_screen.dart` masih berstatus modified dan `Default/` belum dilacak, keduanya di luar scope.
**Belum:** `main` lokal belum di-push ke `origin/main` bila `origin` memang sudah berisi `9454167` (commit berasal dari fetch origin, jadi kemungkinan sudah ada di remote).
**Berkas:** `BUG_TRACKER.md`, `point.md` (ikut commit `9454167`), `lib/screens/closing_screen.dart` (diubah, belum di-commit), `Default/` (untracked).
**Langkah berikutnya:** 1. Bila perlu, lanjutkan pekerjaan di `lib/screens/closing_screen.dart` yang masih modified.
**Catatan:** `git fetch origin` sudah dijalankan sehingga `9454167` tersedia dan `main` kini di `9454167`.

## Terapkan patch closing_bulanan.patch + push — 2026-12-24 16:35

**Tujuan:** Menerapkan `.dsh-go/uploads/closing_bulanan.patch` ke `main` lalu push.
**Putusan:** Patch diterapkan apa adanya (`git apply --check` bersih). Isi: laporan bulanan hanya pada hari terakhir bulan (`isLastDay` di `_periodsFor`, menggantikan syarat `monthStart != day`), judul "Penjualan (N transaksi)" di `closing_pdf_service.dart` menghitung transaksi non-void (`!t.isVoided`). Perubahan lokal `closing_screen.dart` yang sudah ada sebelum patch (helper `_monthlyClosing` + try/catch pada `_printClosing`) ikut masuk commit ini.
**Belum:** Belum diuji di Flutter/printer; CI `flutter_ci` belum dicek.
**Berkas:** `lib/screens/closing_screen.dart` (diubah), `lib/services/closing_pdf_service.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Cek `flutter_ci` untuk commit ini. 2. Owner tes tutup buku di hari terakhir bulan (harus keluar 2 struk/PDF) dan di tanggal lain (harus 1 saja).
**Catatan:** Sebelumnya laporan bulanan dibuat setiap tanggal selain 1; sekarang hanya di hari terakhir bulan. P2-19 (VOID di tabel PDF) hanya judul yang diperbaiki, baris VOID di tabel belum disentuh.

## MCP Codebase (codebase-memory) belum termuat di sesi DSH — 2026-12-24 17:10

**Tujuan:** Owner ingin agen memakai MCP Codebase (server `codebase-memory-mcp`, terpasang di `/root/.local/bin/codebase-memory-mcp`, patch DSH di `/root/workspace/codebase-memory-mcp-bundle/cordis.patch.yml`).
**Putusan:** Dibuat `/sdcard/Documents/NatunaPOS/.mcp.json` berisi server `codebase-memory` (stdio, command `/root/.local/bin/codebase-memory-mcp`) agar terbaca sebagai konfigurasi MCP proyek. Repo sudah diindeks (mode fast) ke project `sdcard-Documents-NatunaPOS`; pencarian lewat `codebase-memory-mcp cli --quiet --json search_graph '{"project":"sdcard-Documents-NatunaPOS","query":"..."}'` sudah berhasil (contoh: `_periodsFor` ditemukan di `lib/screens/closing_screen.dart`). Alternatif ditolak: mengubah konfigurasi DSH (lokasi tidak diketahui, di luar repo).
**Belum:** Server belum muncul di daftar tool MCP sesi ini; perlu sesi DSH baru / restart DSH agar `.mcp.json` terbaca. `.mcp.json` belum di-commit (menyimpan path absolut `/root/...`).
**Berkas:** `.mcp.json` (dibuat, untracked), `point.md` (diubah).
**Langkah berikutnya:** 1. Owner mulai sesi baru DSH di repo ini, cek apakah `codebase-memory` termuat. 2. Bila tidak termuat, aktifkan patch `cordis.patch.yml` di DSH. 3. Sementara itu agen bisa memanggil tool via CLI `codebase-memory-mcp cli`.
**Catatan:** Index disimpan di `~/.cache/codebase-memory-mcp` (bukan di repo).

## MCP Codebase aktif di sesi DSH — 2026-12-24 17:30

**Tujuan:** Memastikan MCP Codebase (`codebase-memory`) termuat di DSH.
**Putusan:** Tidak perlu mencari plugin `@deepseek-ai/dsh-mcp-client` di daftar plugin DSH; server sudah termuat lewat `.mcp.json` di akar repo (commit `17e8fa7`). Tool `search_graph`, `get_code_snippet`, `trace_path` sudah bisa dipanggil dan terverifikasi (`_periodsFor` di `lib/screens/closing_screen.dart:100`). `cordis.patch.yml` di `/root/workspace/codebase-memory-mcp-bundle/` hanya patch konfigurasi, bukan plugin yang dipasang manual.
**Belum:** Tidak ada.
**Berkas:** `.mcp.json` (dibuat, commit `17e8fa7`), `point.md` (diubah).
**Langkah berikutnya:** Lanjut kerja biasa; bila sesi baru tidak memuat `codebase-memory`, cek `.mcp.json` masih ada dan restart DSH.
**Catatan:** Daftar plugin DSH tidak menampilkan MCP server proyek; itu wajar.

## P2-08: perbaikan tabrakan nota saat reinstall (probe nota_no + waktu) — 2026-12-24 17:55

**Tujuan:** Mencegah transaksi lama tertimpa saat reinstall di hari yang sama membuat `nextNotaNo` mulai dari 0001 lagi.
**Putusan:** Owner menyetujui usulan. `_pushTransactions` (`lib/services/sync_runner_push.dart`) kini: probe `nota_no` mengambil `id, created_at_local`; jika `created_at_local` sama → transaksi sama (update via `p_existing_id`, perilaku lama); jika beda → tabrakan, ambil nomor berikutnya dari server lewat `_serverNextNota` (max seq server untuk prefix hari itu + 1), simpan ke lokal dengan `updateTransactionNotaNo`, push ulang (maks 2 percobaan). Jalur `nota_no` NULL tidak berubah. Alternatif ditolak: kembali ke format `NTN-<ID>-NNNN` (membatalkan keputusan format harian), UUID/unique created_at_local+total (sudah ditolak owner), sinkron counter saat jual (gagal saat offline).
**Belum:** Belum dicompile/Flutter tidak tersedia di mesin ini, CI belum dicek. Belum diuji di perangkat (reinstall → jual offline → sync).
**Berkas:** `lib/services/sync_runner_push.dart` (diubah: blok probe + helper `_serverNextNota`), `lib/core/local_db/local_db_transactions.dart` (diubah: `updateTransactionNotaNo`), `BUG_TRACKER.md` (diubah: catatan perbaikan di P2-08), `point.md` (diubah).
**Langkah berikutnya:** 1. Push commit. 2. Cek `flutter_ci` (analyze + test). 3. Owner tes: jual 1 transaksi, sync; reinstall; jual offline; sync; cek server ada 2 baris dengan nota `NTN-DDMMYY-1` dan `NTN-DDMMYY-2` dan item keduanya utuh.
**Catatan:** Verifikasi statis saja (Flutter tidak terpasang). Tabrakan hanya terdeteksi saat online; retry memakai `like('nota_no', prefix%)` ke server sehingga butuh satu request tambahan hanya saat tabrakan.

## P2-08 selesai — 2026-12-24 18:10

**Tujuan:** Menutup P2-08 setelah CI hijau dan tes owner lolos.
**Putusan:** P2-08 ditandai SELESAI di `BUG_TRACKER.md`; ringkasan P2 menjadi 6 belum / 12 selesai. Bukti: commit `df6d6d6`, CI hijau, tes owner lolos (konfirmasi owner, 2026-12-24).
**Berkas:** `BUG_TRACKER.md` (diubah: status P2-08 + ringkasan), `point.md` (diubah).
**Langkah berikutnya:** Lanjut P2 yang belum: P2-01, P2-06, P2-07, P2-16, P2-17, P2-18.

## Tombol Batalkan Closing di layar Sudah Closing — 2026-12-24 18:30

**Tujuan:** Owner bisa mengulang closing (mis. struk/PDF salah) tanpa hapus baris Supabase + reinstall + pull ulang.
**Putusan:** Tambah tombol `BATALKAN CLOSING` di `_AlreadyClosedView` dengan konfirmasi dialog. Aksi: `deleteDailyClosingByDate(closing.closingDate)` (hapus baris `daily_closings` lokal + `WriteNotifier.notify()`), lalu `_load()` agar form closing terbuka lagi. Baris server tidak dihapus; closing ulang menimpa baris server lewat upsert `onConflict: 'user_id,closing_date'` yang sudah ada. Alternatif ditolak: hapus di server + reinstall (boros kuota, dan pull tidak punya tombstone jadi hapus server saja tidak cukup).
**Belum:** Belum dijalankan di Flutter/CI (verifikasi statis). Belum diuji di perangkat.
**Berkas:** `lib/core/local_db/local_db_closings.dart` (diubah: `deleteDailyClosingByDate`), `lib/screens/closing_screen.dart` (diubah: `_cancelClosing`, parameter `onCancel`), `lib/screens/closing/already_closed_view.dart` (diubah: tombol BATALKAN CLOSING), `point.md` (diubah).
**Langkah berikutnya:** 1. Push commit + cek `flutter_ci`. 2. Owner tes: closing → BATALKAN CLOSING → form closing terbuka lagi → closing ulang → sync → baris server terdorong ulang tanpa duplikat.
**Catatan:** Satu batasan: `_load()` hanya memuat closing tanggal hari ini (`_todayKey()`), jadi tombol ini praktis untuk closing hari ini. Kalau closing tanggal lain, form tidak akan terbuka untuk tanggal itu.

## Review PDF closing harian 24/12/2026 — 2026-12-24 20:55

**Tujuan:** Memeriksa hasil PDF closing harian yang dikirim owner (`2026-12-24.pdf`).
**Putusan:** Angka konsisten (52.000 − 25.500 = 26.500; 26.500 − 983.871 = −957.371; tunai 52.000 = total pembayaran; void 1 × 110.000 tidak masuk omzet). Satu perbaikan diterapkan: karakter `•` dirender sebagai kotak oleh font Helvetica PDF, diganti `-` di `closing_pdf_service.dart` (baris header Tanggal/Periode dan baris Pembatalan). Tidak diubah: baris "Penjualan impas Rp 1.930.615" (rumus benar, margin 26.500/52.000 = 51%, 983.871/0,51 ≈ 1,93 jt) dan PDF tidak menampilkan Cash Aktual/Selisih/Catatan (saat ini `cashActual = cashExpected`, `cashDifference = 0` di closing_screen, jadi belum berdampak).
**Belum:** Perlu keputusan owner apakah PDF perlu ditambah baris Cash Seharusnya/Aktual/Selisih/Catatan seperti struk. Belum diuji di Flutter/CI.
**Berkas:** `lib/services/closing_pdf_service.dart` (diubah: ganti `•` jadi `-`), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek `flutter_ci`. 3. Owner cetak ulang PDF closing untuk memastikan tidak ada kotak.

## PDF closing: tambah baris yang ada di struk — 2026-12-24 21:10

**Tujuan:** Menampilkan di PDF closing apa yang sudah tampil di struk tapi belum ada di PDF.
**Putusan:** Tambah `Cash aktual`, `Selisih kas`, dan `Catatan` di Rincian Uang PDF harian (`_summaryBlock` sekarang menerima `closing` dan flag `monthly`). Baris Cash aktual/Selisih hanya untuk harian karena closing bulanan mengisi `cashActual = cashExpected` dan `cashDifference = 0` di `_monthlyClosing`. Catatan ditampilkan sebagai blok dua baris (label + isi) agar teks panjang tidak meluber. Yang sudah ada di PDF tidak diubah: Uang Masuk, Modal bahan, Sisa setelah bahan, Belanja & biaya lain, Sisa Uang, Target biaya tetap, Selisih setelah biaya tetap, Penjualan impas, Pembayaran tunai/QRIS, Total Pembayaran, Pembatalan (= Void di struk), jumlah transaksi di judul Penjualan.
**Belum:** Belum diuji di Flutter/CI. Baris "Perkiraan uang masuk tambahan yang dibutuhkan" dan "Penjualan belum menutup biaya tetap" dari struk belum ditambahkan ke PDF (PDF memakai Penjualan impas sebagai gantinya).
**Berkas:** `lib/services/closing_pdf_service.dart` (diubah: `_summaryBlock` + `signedRp`), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek `flutter_ci`. 3. Owner cetak ulang PDF closing dan cocokkan dengan struk.

## PDF closing bulanan juga tampilkan Cash aktual/Selisih — 2026-12-24 21:25

**Tujuan:** Menyamakan PDF bulanan dengan struk bulanan soal Cash aktual dan Selisih.
**Putusan:** Struk bulanan (`printer_closing_receipt.dart`) memang selalu mencetak Cash Seharusnya, Cash Aktual, Selisih, dan Catatan tanpa syarat. Jadi gerbang `if (!monthly)` dihapus dari `_summaryBlock`; PDF bulanan kini juga menampilkan `Cash aktual` dan `Selisih kas` (nilainya dari `_monthlyClosing`: `cashActual = cashExpected`, `cashDifference = 0`). Parameter `monthly` di `_summaryBlock` dihapus karena tidak dipakai lagi.
**Belum:** Belum diuji Flutter/CI.
**Berkas:** `lib/services/closing_pdf_service.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek `flutter_ci`. 3. Owner cetak PDF bulanan (hari terakhir bulan / `from` diisi) untuk memastikan barisnya muncul.

## PDF closing: tabel Penjualan & Pengeluaran disamakan dengan halaman Laporan — 2026-12-24 21:45

**Tujuan:** Detail penjualan dan pengeluaran di PDF closing mengikuti format halaman Laporan.
**Putusan:** Owner memilih hanya PDF yang diubah (struk closing tetap ringkasan) dan format Menu Terlaris (per menu). Tabel Penjualan PDF diganti menjadi `Menu Terlaris (N)` dari `summary.topProducts` (urut qty seperti halaman Laporan): kolom No, Menu, Porsi, Omzet, Untung, Margin. Tabel Pengeluaran kini dikelompokkan per nama pengeluaran (seperti kartu Pengeluaran di Laporan): Nama, Jumlah Transaksi, Total, urut total terbesar. Query `getTransactionsBetween`/`getExpensesBetween` di PDF dihapus; semuanya dari `ReportSummary`. Efek samping: P2-19 (VOID ikut di tabel) hilang dengan sendirinya karena `topProducts` hanya dari transaksi non-void; tabel Pengeluaran tidak lagi menampilkan kolom Jam dan Kategori.
**Belum:** Belum diuji Flutter/CI. Owner belum meminta detail penjualan per transaksi dikembalikan.
**Berkas:** `lib/services/closing_pdf_service.dart` (diubah: `_salesTable`, `_marginLabel`, `_expenseTable`, hapus import `local_db.dart`/`transaction.dart`), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek `flutter_ci`. 3. Owner cetak PDF closing dan bandingkan dengan halaman Laporan (Menu Terlaris & Pengeluaran).

## Percepat Build Flutter APK — 2026-12-24 22:05

**Tujuan:** Menjawab pertanyaan owner soal opsi mempercepat workflow Build Flutter APK (saat ini ±4–5 menit, Flutter CI ±1 menit).
**Putusan:** Flutter CI cepat karena hanya `flutter analyze` + `flutter test` (tanpa Gradle/compile APK); Build APK 3,5 menitnya di step `flutter build apk` (unduh dependensi Gradle + compile). Perubahan diterapkan di `.github/workflows/build-apk.yml`: (1) tambah `gradle/actions/setup-gradle@v4` untuk cache Gradle antar build, (2) `paths-ignore` `**.md` dan `.mcp.json` agar commit dokumentasi tidak memicu build, (3) `concurrency` `cancel-in-progress` agar push beruntun membatalkan build lama. Tidak diubah: target `android-arm64` sudah minimal, `flutter-action cache: true` sudah ada.
**Belum:** Belum diuji (butuh push + lihat durasi run berikutnya). Cache Gradle baru terasa mulai build kedua setelah cache terbentuk.
**Berkas:** `.github/workflows/build-apk.yml` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek Build APK run berikutnya: build pertama mengisi cache (mungkin lebih lambat 10–20 dtk), build setelahnya harus lebih cepat. 3. Cek Flutter CI tetap berjalan untuk commit kode (paths-ignore hanya di build-apk).

## PDF closing: header di tengah + logo + subtitle — 2026-12-24 22:20

**Tujuan:** Menyamakan header PDF closing dengan struk pembayaran.
**Putusan:** Header PDF dibungkus `pw.Column` rata tengah berisi (urut seperti struk): logo dari `AppSettings.logoPath` (tinggi 48 px, dilewati bila file tidak ada/gagal dibaca), nama toko kapital, `storeSubtitle`, `storeAddress`, `Telp: storePhone`, judul Laporan Closing Harian/Bulanan, dan baris Tanggal/Periode. Ditambah `pw.Divider` di bawah header. Isi lain (ringkasan, tabel) tetap rata kiri.
**Belum:** Belum diuji Flutter/CI.
**Berkas:** `lib/services/closing_pdf_service.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek `flutter_ci`. 3. Owner cetak PDF closing dan cek header rata tengah dengan logo + subtitle.

## PDF closing: perbaiki header belum rata tengah — 2026-12-24 22:40

**Tujuan:** Header PDF closing masih menempel kiri di hasil cetak (`2026-12-24.pdf`).
**Putusan:** Penyebab: `pw.Column` dengan `crossAxisAlignment.center` hanya selebar anak terlebarnya dan diletakkan di kiri oleh `MultiPage`. Header dibungkus `pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center)` (Row default `mainAxisSize.max`, selebar halaman) berisi `pw.Column(mainAxisSize: min, crossAxisAlignment: center)`.
**Belum:** Belum diuji Flutter/CI. Owner belum mencetak ulang.
**Berkas:** `lib/services/closing_pdf_service.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek `flutter_ci`. 3. Owner cetak ulang PDF closing dan pastikan header di tengah.

## Build APK lebih cepat (tanpa risiko) — 2026-12-24 23:05

**Tujuan:** Build APK masih 3m36s (run #616) setelah cache Gradle.
**Putusan:** Rincian step: setup Flutter 8s, pub get 9s, setup Gradle 15s, `flutter build apk` 2m17s, post Gradle (simpan cache) 28s. Yang diubah: (1) `android/gradle.properties` tambah `org.gradle.caching=true` dan `org.gradle.parallel=true` (aman, build cache lokal + paralel), (2) `flutter build apk` pakai `--no-pub` karena `flutter pub get` sudah dijalankan di step sebelumnya (hemat beberapa detik). Tidak dipakai: `--no-tree-shake-icons` (APK membesar), ubah runner/target (sudah minimal arm64).
**Belum:** Belum diuji; `flutter build` butuh Flutter lokal untuk memastikan `--no-pub` diterima di 3.24.0 (flag standar Flutter). Sisa waktu didominasi compile AOT + Gradle yang sulit dipangkas tanpa risiko.
**Berkas:** `android/gradle.properties` (diubah), `.github/workflows/build-apk.yml` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Cek run Build APK berikutnya: harus hijau dan sedikit lebih cepat; kalau `--no-pub` bermasalah, hapus flag itu.
