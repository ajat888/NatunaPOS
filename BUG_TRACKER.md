# BUG TRACKER — NatunaPOS

**Terakhir diperbarui:** 2026-12-22
**Sumber temuan:** Audit forensik data integrity (lihat riwayat diskusi).
**Cara pakai di sesi berikutnya:** Baca file ini sebelum mengerjakan bug apa pun. Hanya kerjakan bug yang diminta user. Jangan menganggap bug sudah diperbaiki kecuali status diubah dengan bukti (commit, hasil tes, atau hasil query).

## Legenda status

- **BELUM** — belum diperbaiki, belum ada perubahan kode.
- **PERLU VERIFIKASI** — dugaan dari kode, belum dibuktikan (perlu tes manual atau kode tambahan).
- **TERKONFIRMASI** — bukti dari kode dan/atau data server sudah ada, perbaikan belum dikerjakan.
- **SEDANG DIKERJAKAN** — ada sesi aktif untuk bug ini.
- **SELESAI** — sudah diperbaiki dan diverifikasi (isi kolom Bukti).

## Bukti data server (Supabase, 2026-12-13)

| Pemeriksaan | Hasil |
|---|---|
| RLS aktif di 10 tabel utama | Ya |
| Unique `open_orders (user_id, order_key)` | Ada |
| Unique `daily_closings (user_id, closing_date)` | Ada |
| Unique `products (user_id, client_uuid)` | Ada, tetapi NULL tidak dihitung duplikat |
| Unique untuk transaksi (user, created_at_local, total) | Tidak ada |
| Unique untuk `transactions.nota_no` | Tidak ada |
| Unique untuk kategori (user, name) | Tidak ada |
| FK `products.category_id` → `categories` ON DELETE SET NULL | Ada |
| FK `transaction_items.product_id` → `products` | Tidak ada |
| FK `open_order_items.product_id` → `products` | Tidak ada |
| Jumlah transaksi / item / produk / pengeluaran / closing | 90 / 199 / 82 / 28 / 2 |
| Transaksi duplikat, nota ganda, transaksi tanpa item | 0 |
| Subtotal tidak sama dengan jumlah item | 0 |
| Item yang menunjuk produk tidak ada | 0 |
| Produk dengan `client_uuid` NULL | 82 dari 82 |
| Produk nonaktif | 2 (ID 26 "Ayam Bakar", ID 74 "Ayam Penyet", update terakhir 2026-11-21) |
| Kategori dan item pengeluaran nonaktif | 0 |

## Daftar bug

### P1 — CRITICAL / HIGH

**P1-01 — Edit saat sync tertimpa (lost update); produk tanpa client_uuid bisa terduplikasi**
- Status: SELESAI untuk lost-update di produk, kategori, item, dan pengeluaran. Bukti: commit `9daced0` (update dan insert produk, compare-and-set); commit `545f7ed` (jalur edit tidak lagi menghapus `client_uuid`); CI hijau dan konfirmasi owner 2026-12-13 19:02 bahwa semua tes lolos (daftar tes tidak dicatat terpisah). Kategori (commit `7137075`), item dan pengeluaran (commit `a840444`) juga sudah diperbaiki untuk lost-update, dengan CI hijau dan tes manual lolos (konfirmasi owner 2026-12-13 19:38). Sisa duplikat saat retry dipindah ke P1-10. Duplikat id 171 di server sudah dihapus owner.
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushProducts`, `_pushCategories`; `lib/services/sync_runner_expenses_push.dart` → `pushCategories`, `pushItems`; `lib/core/local_db/local_db_products.dart` → `updateProduct` (lewat `upsertProduct` dengan `replace`)
- Penyebab: Setelah `await` jaringan, baris lokal ditulis ulang dari snapshot lama dengan `is_synced: true`. Edit yang masuk selama push hilang. Produk tanpa `client_uuid` tidak punya probe idempotensi.
- Dampak: Edit hilang diam-diam. Retry bisa membuat produk ganda.
- Langkah perbaikan minimal: tandai synced hanya jika baris belum berubah sejak snapshot. Pastikan `client_uuid` terisi dan valid UUID.

**P1-02 — Pesanan terbuka kehilangan flag pending jika berubah saat upload**
- Status: SELESAI. Bukti: commit `06eee20` (tanda tangan order dibandingkan sebelum flag pending dihapus); CI hijau untuk `06eee20`; konfirmasi owner 2026-12-13 16:11 bahwa semua tes lolos.
- File/fungsi: `lib/services/sync_runner_open_orders.dart` → `pushUpserts`; `lib/core/local_db/local_db_open_orders.dart` → `clearPendingOpenOrderKey`
- Penyebab: `clearPendingOpenOrderKey` dipanggil setelah push tanpa memeriksa apakah order berubah selama push.
- Dampak: Item baru tidak terkirim ke server. Server tidak lengkap, lokal tetap benar.
- Langkah perbaikan minimal: hapus pending hanya jika snapshot sama dengan kondisi lokal saat ini.

**P1-03 — Pembayaran tercatat dua kali jika BAYAR diulang setelah error pasca-simpan (split bill)**
- Status: SELESAI (mekanisme di bawah dikoreksi setelah audit `printReceipt`). Bukti: commit `658e9c9` (flag `_paid`) dan `294ddbc` (dialog tetap terbuka saat cetak gagal, tombol CETAK ULANG dan SELESAI); CI/build hijau; konfirmasi owner 2026-12-13 15:56 bahwa semua tes lolos. Catatan: daftar tes yang dijalankan tidak tercatat terpisah di sini.
- Sisa risiko (tidak termasuk bug yang ditutup): validasi qty split di database belum ada (lihat di bawah).
- File/fungsi: `lib/screens/pos/pos_payment_dialog.dart` → `_pay`; `lib/services/supabase_service_data.dart` → `payPartialOpenOrder`; `lib/core/local_db/local_db_transactions_pay.dart` → `payPartialOpenOrderAtomic`
- Penyebab (koreksi): `PrinterService.printReceipt` tidak pernah melempar error; semua exception di dalamnya ditangkap dan mengembalikan `false`, dan `_pay` mengabaikan nilai itu. Jadi jalur "cetak error → BAYAR aktif lagi" yang ditulis sebelumnya TIDAK terjadi. Jalur yang tersisa: exception setelah transaksi tersimpan dan sebelum dialog tutup (contoh: `getLocalTransactions` gagal), lalu BAYAR aktif lagi. Pembayaran split kedua memakai pilihan lama dan order yang masih punya item, sehingga bisa membuat transaksi baru.
- Dampak: Penjualan split tercatat dua kali. Pembayaran penuh aman: order dihapus dalam transaksi yang sama, jadi BAYAR kedua gagal dengan "Pesanan tidak ditemukan".
- Perbaikan yang ada: flag `_paid` mencegah pembayaran kedua di dialog yang sama; error baca/cetak struk setelah simpan hanya dicatat di log, tidak membuka BAYAR.
- Temuan baru (belum diperbaiki, butuh keputusan): kegagalan cetak struk tidak diberitahu ke kasir. Dialog tetap tutup seolah berhasil.
- Belum ada: validasi qty split di dalam transaksi database (`payPartialOpenOrderAtomic` mengurangi qty tanpa memeriksa `paidQty <= currentQty`).

**P1-04 — Sinkronisasi macet karena mapping kategori negatif hilang**
- Status: SELESAI. Bukti: (1) commit `658e9c9`, swap kategori + remap produk dalam satu transaksi SQLite via `replaceCategoryAndRemapProducts`; (2) commit `908a8ad`, repair produk yatim `clearOrphanNegativeCategoryIds` di awal `pushAll`; CI/build hijau; konfirmasi owner 2026-12-13 15:56 bahwa semua tes lolos. Catatan: daftar tes tidak tercatat terpisah, dan perangkat yang sudah macet belum dicek satu per satu (tidak ada akses database perangkat). FK produk → kategori sudah dikonfirmasi di server.
- Keputusan owner (2026-12-13): repair produk yatim disetujui dan dijalankan otomatis. Dampak: produk yang terkena kehilangan pilihan kategori dan harus diisi ulang manual. Jumlahnya tidak diketahui; hanya dicatat di debugPrint.
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushCategories` (cabang negatif, `deleteCategory` lalu `upsertCategory` tidak atomik), `_remapProductCategories` (mapping hanya di memori), `_pushProducts`; `lib/core/local_db/local_db_categories.dart` → `deleteCategory`
- Penyebab: Jika app dihentikan OS atau remap gagal, produk tetap memegang `category_id` negatif. Insert produk gagal dengan 23503, tidak dianggap permanen, sehingga `run()` terus berhenti sebelum pull.
- Dampak: Sinkronisasi macet permanen. Tidak bisa dipulihkan dari UI.
- Langkah perbaikan minimal: simpan mapping di SQLite dalam satu transaksi dengan penghapusan baris lama. Tambahkan perbaikan otomatis untuk produk yang kategorinya negatif.

**P1-05 — Transaksi bisa tersimpan di server tanpa item (partial write)**
- Status: SELESAI. Bukti: commit `9060fa3` (header dan item disimpan atomik lewat RPC `upsert_transaction_with_items`, SQL dijalankan owner 2026-12-13 20:26); CI hijau dan tes lolos (konfirmasi owner 2026-12-13 20:43).
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushTransactions`; `lib/core/sync_error_classifier.dart` → `isPermanentSyncRejection`
- Penyebab: Header dan item ditulis dalam dua panggilan terpisah. Error item non-FK dianggap permanen (22*, 23505) dan transaksi ditandai rejected, sementara header sudah ada di server.
- Catatan: Fallback FK pada `transaction_items` tidak pernah terpicu karena tidak ada FK ke `products`.
- Langkah perbaikan minimal: insert header dan item secara atomik (RPC di Supabase).

**P1-06 — Edit pengeluaran dengan ID positif tidak dikirim**
- Status: DITUTUP sebagai tidak terjangkau (persetujuan owner 2026-12-13 20:20). Tidak ada jalur edit pengeluaran di `expense_service.dart` (hanya buat dan void). Cabang `e.id >= 0` di `pushExpenses` memang menandai synced tanpa push. Perlu diperbaiki jika fitur edit pengeluaran ditambahkan.
- File/fungsi: `lib/services/sync_runner_expenses_push.dart` → `pushExpenses` (cabang `e.id >= 0` menandai synced tanpa push); `lib/core/local_db/local_db_expenses.dart` → `insertExpense` (`replace`); `lib/models/expense.dart` → `toDb`
- Penyebab: Jika edit menyimpan `is_synced = 0` pada ID positif, perubahan tidak pernah dikirim.
- Langkah perbaikan minimal: kirim `update` untuk ID positif yang `is_synced = 0`, dan tandai synced hanya setelah server konfirmasi.

**P1-07 — `voided_open_orders` hanya lokal dan tidak tersinkron**
- Status: SELESAI. Bukti: commit `c7181e4`; CI hijau, query duplikat `client_uuid` di Supabase kosong, dan riwayat void kembali setelah reinstall (konfirmasi owner 2026-12-14). Tabel `voided_open_orders` dan policy `users_own_data` dibuat owner di Supabase (2026-12-13). `clearAllData` sudah dihapus di P1-08, jadi bagian itu tidak berlaku lagi.
- Batasan yang tersisa: pull hanya mengambil 500 void terbaru. Void yang lebih lama dari 500 terakhir tidak kembali setelah reinstall. Ini belum pernah diuji.
- File/fungsi: `lib/core/local_db/local_db_voided_open_orders.dart`; `lib/core/local_db/local_db_open_orders.dart` → `voidOpenOrderWithArchive`; `lib/core/local_db.dart` → `countPendingSync`, `clearAllData`
- Dampak: Riwayat void hilang permanen saat reinstall atau reset.
- Langkah perbaikan minimal: tambahkan kolom sinkron, push ke tabel server, hitung di `countPendingSync`, dan jangan hapus sebelum tersinkron.

**P1-08 — `clearAllData` menghapus data pending tanpa pengecekan dan tidak mereset watermark**
- Status: SELESAI. Bukti: commit `2536ca0`; CI hijau (konfirmasi owner 2026-12-13 20:22). Metode `clearAllData` dihapus karena tidak punya pemanggil di `lib` dan `test`.
- File/fungsi: `lib/core/local_db.dart` → `clearAllData`
- Dampak: Transaksi yang belum terkirim hilang. Data server lama tidak akan ditarik ulang karena watermark sudah melewati.
- Langkah perbaikan minimal: tolak jika `countPendingSync() > 0`, dan reset watermark saat operasi dilakukan.

**P1-09 — Void pengeluaran yang masuk saat insert sync bisa hilang di server**
- Status: SELESAI. Bukti: commit `a840444`; CI hijau dan tes manual lolos (konfirmasi owner 2026-12-13 19:38).
- File/fungsi: `lib/core/local_db/local_db_expenses.dart` → `replaceExpenseId` (menandai `is_synced = 1` tanpa memeriksa `is_deleted`); `lib/services/sync_runner_expenses_push.dart` → `pushExpenses`
- Penyebab: Void (`markExpenseDeleted`: `is_deleted = 1`, `is_synced = 0`) yang terjadi saat insert pengeluaran sedang dikirim membuat `replaceExpenseId` menandai baris synced. `pushDeletedExpenses` hanya memproses baris dengan `is_deleted = 1 AND is_synced = 0`, sehingga void itu tidak pernah terkirim.
- Dampak: Server tetap menganggap pengeluaran aktif (masuk laporan), sementara lokal sudah void. Selisih diam-diam.
- Langkah perbaikan minimal: tandai synced hanya jika baris tidak berubah sejak snapshot (pola compare-and-set seperti produk dan kategori).

**P1-10 — Duplikasi saat retry untuk kategori dan item (kasus edit nama saat retry)**
- Status: SELESAI. Bukti: commit `85144bd`, konfirmasi owner 2026-12-14 bahwa semua tes lolos. Kode sudah diubah dan diuji manual. Scope disetujui owner 2026-12-14: kategori produk, kategori pengeluaran, item pengeluaran. Probe berbasis nama dihapus, diganti `client_uuid`. SQL server sudah dijalankan owner (2026-12-14). Pengeluaran sebagai transaksi tetap di luar bug ini.
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushCategories` (probe berdasarkan nama); `lib/services/sync_runner_expenses_push.dart` → `pushCategories`, `pushItems` (probe nama)
- Penyebab: Kategori dan item tidak punya `client_uuid`. Jika insert sudah masuk ke server, aplikasi tertutup sebelum penandaan lokal, dan nama diedit sebelum retry, probe nama tidak menemukan baris lama. Insert ulang lalu membuat baris ganda.
- Dampak: Kategori atau item ganda di server. Belum terbukti terjadi. Risiko hanya muncul jika dua kejadian berurutan terjadi bersamaan (crash saat sync dan edit nama).
- Langkah perbaikan minimal: tambah `client_uuid` untuk kategori dan item di tabel server dan lokal, lalu probe memakai `client_uuid`. Ini perubahan skema dan butuh persetujuan owner. Belum ada scope yang disetujui.
- Catatan: Kolom `expenses.client_uuid` sudah dibuat owner di Supabase (2026-12-13), tapi kode belum memakainya dan database lokal tetap versi 26. Kolom itu dibiarkan.

**P1-11 — Void transaksi bisa hilang saat transaksi sedang dikirim**
- Status: SELESAI. Bukti: commit `c5f98b8`, Flutter CI hijau (commit `b30e73e`/`5fa0fee`). Tes perangkat tidak dilakukan. `replaceTransactionId` sekarang compare-and-set pada `is_voided`; jika transaksi berubah sejak snapshot, ID tetap dipindah ke ID server tetapi `is_synced` dibiarkan 0 agar void masuk antrean.
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushTransactions`; `lib/core/local_db/local_db_transactions.dart` → `replaceTransactionId`; `lib/services/sync_runner_voids.dart` → `_pushVoidedTransactions`
- Penyebab: transaksi diambil dari `getUnsyncedTransactions` lalu payload dibangun. Jika void terjadi setelah snapshot tetapi sebelum RPC selesai, `voidTransaction` mengisi `is_voided = 1, is_synced = 0`; setelah RPC berhasil `replaceTransactionId` menulis `is_synced = 1` tanpa memeriksa perubahan. `_pushVoidedTransactions` hanya mengambil baris dengan `is_synced = 0`, jadi void tidak pernah terkirim.
- Dampak: lokal transaksi sudah void, server masih menganggap penjualan aktif. Laporan server dan lokal bisa berbeda.
- Langkah perbaikan minimal: compare-and-set pada `replaceTransactionId` agar baris tidak ditandai synced jika `is_voided` atau isi berubah sejak snapshot; pastikan void yang masuk saat push tetap masuk antrean.

**P1-12 — Edit atau hapus diskon otomatis hilang saat push**
- Status: SELESAI. Bukti: commit `c5f98b8`, Flutter CI hijau (commit `b30e73e`/`5fa0fee`). Tes perangkat tidak dilakukan. `markAutoDiscountSynced` dan `replaceAutoDiscountId` sekarang membandingkan snapshot (judul, tanggal, nominal, item, dan status hapus) sebelum menandai synced; bila berubah, `is_synced` tetap 0 agar edit atau hapus dikirim berikutnya. Ditambah tes `AutoDiscount.sameContent`.
- File/fungsi: `lib/core/local_db/local_db_auto_discounts.dart` → `markAutoDiscountSynced`, `replaceAutoDiscountId`, `softDeleteAutoDiscount`; `lib/services/sync_runner_auto_discounts.dart` → `pushAll`
- Penyebab: `markAutoDiscountSynced` dan `replaceAutoDiscountId` menandai `is_synced = 1` tanpa compare-and-set. Jika edit atau hapus masuk saat push berjalan, perubahan lokal tertimpa penanda synced; push berikutnya tidak mengambil baris itu lagi.
- Dampak: server tetap menyimpan diskon lama atau aktif, sementara lokal sudah berubah atau terhapus.
- Langkah perbaikan minimal: pakai compare-and-set snapshot sebelum menandai synced, dan jangan tandai synced bila baris berubah selama push.

**P1-13 — Restore data saat push hapus berjalan tertimpa `is_synced = 1`**
- Status: SELESAI. Bukti: commit `8c60261`, Flutter CI hijau (`flutter analyze` + `flutter test`). Tes perangkat tidak dilakukan. `markCategorySyncedAndDeleted`, `markProductSyncedAndDeleted`, `markExpenseSyncedAndDeleted`, `markExpenseCategorySynced`, `markExpenseItemSynced` kini memakai syarat `is_deleted = 1` di klausa `WHERE`, jadi restore yang masuk saat push hapus berjalan (baris sudah `is_deleted = 0, is_synced = 0`) tidak ikut ditandai synced dan tetap di antrean push.
- File/fungsi: `lib/core/local_db/local_db_categories.dart` → `markCategorySyncedAndDeleted`; `lib/core/local_db/local_db_products.dart` → `markProductSyncedAndDeleted`; `lib/core/local_db/local_db_expenses.dart` → `markExpenseSyncedAndDeleted`; `lib/core/local_db/local_db_expense_categories.dart` → `markExpenseCategorySynced`; `lib/core/local_db/local_db_expense_items.dart` → `markExpenseItemSynced`; pemanggil di `lib/services/sync_runner_push.dart` → `_pushDeletedCategories`, `_pushDeletedProducts`; `lib/services/sync_runner_expenses_push.dart` → `pushDeletedCategories`, `pushDeletedItems`, `pushDeletedExpenses`
- Penyebab: penanda synced ditulis tanpa memeriksa apakah baris masih terhapus; restore yang terjadi setelah daftar diambil pusher tertimpa `is_synced = 1`.
- Dampak: data yang sudah dipulihkan di lokal tetap nonaktif di server sampai ada perubahan lain.
- Langkah perbaikan minimal: batasi update penanda synced dengan `is_deleted = 1` (pola compare-and-set P1-11/P1-12).

### P2 — MEDIUM

**P2-01 — Produk yang gagal parsing dilewati permanen karena watermark tetap maju**
- Status: SELESAI. Bukti: commit `1c265a7`, Flutter CI hijau (commit `b30e73e`). Tes perangkat tidak dilakukan. Produk yang gagal ditarik dicatat ke tabel `sync_skipped_products` (migrasi v30) dan diulang tiap sync berikutnya sebelum tarik utama; baris yang sudah tidak ada di server dihapus dari daftar, baris yang masih punya perubahan lokal tidak ditimpa.
- File/fungsi: `lib/services/sync_runner_pull.dart` → `_pullProducts` (catch per baris hanya menambah `skippedRows`)
- Langkah perbaikan minimal: simpan ID yang gagal ke tabel retry seperti transaksi, atau jangan majukan watermark jika ada baris dilewati.

**P2-02 — Void yang tidak mengenai baris server dianggap berhasil**
- Status: SELESAI. Bukti: commit `c33e608`, CI hijau, tes manual (hapus baris server, sync) menunjukkan sync gagal dan void belum sinkron. Keputusan lanjutan: baris server hilang kini ditandai ditolak (commit menyusul), tidak lagi diulang selamanya.
- File/fungsi: `lib/services/sync_runner_voids.dart` → `_pushVoidedTransactions`
- Langkah perbaikan minimal: tambahkan `.select()` dan perlakukan hasil kosong sebagai kegagalan.

**P2-03 — Restore produk dan kategori tidak mengirim `is_active = true`**
- Status: SELESAI. Bukti: commit `44ee1cf` (produk: `is_active: true` ditambahkan ke payload update di cabang `p.id > 0` `_pushProducts`); kategori sudah benar sejak sebelumnya. Restore produk ID 26 lalu sync: `is_active` berubah menjadi `true` di server (sebelumnya `false` dengan `updated_at` naik, bukti kode lama tidak mengirim field ini). Owner konfirmasi lulus: tes utama, tes kasir (produk muncul dan bisa dipilih), regresi edit, regresi nonaktifkan (tetap `false`), regresi produk baru (`true`). Tanggal konfirmasi owner: 2026-12-18.
- Catatan: Ringkasan awal tracker menyebut jalur produk sudah benar, dan itu keliru. Ditemukan lewat query Supabase 2026-12-18 dan dikoreksi di commit `44ee1cf`.
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushProducts`, `_pushCategories` (payload update tanpa `is_active`); `lib/core/local_db/local_db_products.dart` → `restoreProduct`; `lib/core/local_db/local_db_categories.dart` → `restoreCategory`
- Cara verifikasi: restore produk ID 26 di aplikasi, sinkronkan, lalu cek apakah ID 26 masih muncul sebagai nonaktif di server.
- Langkah perbaikan minimal: sertakan `is_active: true` pada payload restore.

**P2-04 — Total yang dibayar bisa berbeda dari yang ditampilkan**
- Status: SELESAI (ditutup owner 2026-12-14). Kode pengaman `expectedTotal` tetap dipertahankan di commit `304388d`. Tes tidak bisa dilakukan: bug hanya terpicu jika pesanan berubah dari perangkat lain saat dialog bayar terbuka, dan AI_RULES §17 menetapkan hanya satu perangkat kasir yang menulis transaksi.
- File/fungsi: `lib/screens/pos/pos_payment_dialog.dart` (total dari snapshot); `lib/services/supabase_service_data.dart` → `payOpenOrder` (hitung ulang diskon dari DB)
- Langkah perbaikan minimal: kirim total dari UI dan validasi ulang di service; tolak jika berbeda.

**P2-05 — `countPendingSync` tidak menghitung pesanan pending**
- Status: SELESAI. Bukti: commit `74c0e01`; CI hijau untuk `74c0e01`; owner menyatakan semua tes lolos (2026-12-15). Hitungan per order: key pending dihitung hanya jika order masih ada di lokal.
- File/fungsi: `lib/core/local_db.dart` → `countPendingSync`; `lib/services/supabase_service.dart` → `_ensureNoForeignPending`; `lib/services/sync_status_service.dart` (sumber "Menunggu Sinkron")
- Langkah perbaikan minimal: tambahkan `pending_open_order_keys` ke hitungan.
- Keputusan owner (2026-12-15): hitungan per order, bukan per perubahan. Login akun lain diblokir saat ada order belum terkirim (`_ensureNoForeignPending` ikut berubah karena memakai `countPendingSync`). Key yatim ditangani di P2-12.
- Hipotesis yang belum diuji (T4): order pending milik akun A bisa terdorong ke server dengan `user_id` akun B jika login lintas akun diizinkan. Perbaikan ini menutup jalur itu, tetapi belum dibuktikan.

**P2-06 — Satu transaksi gagal memblokir pull dan closing**
- Status: SELESAI. Bukti: commit `1c265a7`, Flutter CI hijau (commit `b30e73e`). Tes perangkat tidak dilakukan. Push yang gagal tidak lagi menghentikan pull dan closing (baris `if (failures > 0) return failures` dihapus; push closing gagal juga tidak menghentikan pull closing); total kegagalan tetap dikembalikan agar status sync tetap menandai gagal. Macet live pada 2026-12-15 disebabkan void uji P2-02 yang baris servernya hilang, bukan kegagalan produk; keputusan permanen baris server hilang sudah ditutup oleh P2-02/P2-11. Temuan status sync menggantung sudah ditutup P2-13.
- File/fungsi: `lib/services/sync_runner.dart` → `run()`; `lib/services/sync_runner_closings.dart` → `sync()`
- Langkah perbaikan minimal: pisahkan kegagalan per entitas; kegagalan transaksi tidak boleh memblokir push closing.
- Status (2026-12-18, riwayat): Masalah status macet ditutup P2-13 (timeout HTTP). Catatan: saat offline macet di status berjalan (`inFlight=true`, "Sinkronisasi masih berjalan lebih dari 3 menit", 9 perubahan menunggu). Pulih setelah aplikasi ditutup lalu dibuka dan sync berhasil. Ini belum membuktikan pull dan closing tetap jalan saat push gagal. Temuan baru: status sync bisa menggantung (inFlight tidak dibersihkan) saat jaringan bermasalah. Perlu diselidiki di AutoSyncScheduler dan status sync.

**P2-07 — Pengeluaran dengan kategori negatif di-defer diam-diam**
- Status: SELESAI. Bukti: commit `e993299`, Flutter CI hijau (commit `b30e73e`). Tes perangkat tidak dilakukan. Setiap penundaan dicatat ke daftar "Baris Dilewati" (`skippedRows`), dengan nama item/pengeluaran dan dependensi yang belum sinkron. Tidak dihitung sebagai kegagalan, karena penundaan yang tidak pernah selesai akan memblokir pull dan closing selamanya (lihat P2-06).
- File/fungsi: `lib/services/sync_runner_expenses_push.dart` → `pushItems`, `pushExpenses`
- Penyimpangan dari saran awal: tracker menyarankan dihitung sebagai kegagalan. Ditolak karena alasan di atas.

**P2-08 — Probe idempotensi transaksi lemah, server tanpa unique constraint**
- Status: SELESAI. Kode diubah: probe memakai `nota_no` (unik per instalasi sejak P2-10, dijaga unique index `transactions_user_nota_no`). Transaksi dengan `nota_no` NULL tetap memakai probe lama. Data server: 0 duplikat saat ini. Commit `e6eb7b1`: CI hijau (konfirmasi owner, 2026-12-15). Perbaikan tabrakan reinstall (commit `df6d6d6`): CI hijau dan tes owner lolos (konfirmasi owner, 2026-12-24).
- Perbaikan reinstall (2026-12-24): `_pushTransactions` kini mencocokkan `nota_no` **dan** `created_at_local`. Nota sama dengan waktu beda (reinstall di hari yang sama) dianggap tabrakan: nota baru diambil dari server (`_serverNextNota`), disimpan lokal (`updateTransactionNotaNo`), lalu push ulang; transaksi lama tidak ditimpa. Commit `df6d6d6`, CI hijau, tes owner lolos.
- File/fungsi: `lib/services/sync_runner_push.dart` → `_pushTransactions`, `_serverNextNota`; `lib/core/local_db/local_db_transactions.dart` → `updateTransactionNotaNo`
- Penyimpangan dari saran awal: tracker menyarankan UUID dan unique `(user_id, created_at_local, total)`. Unique itu ditolak karena dua penjualan sah dengan milidetik dan total sama bisa ditolak server dan hilang. Keputusan owner: probe lewat `nota_no`.
- Keterbatasan yang tersisa: probe tetap bukan operasi atomik. Penjagaan akhirnya ada di unique index server. Transaksi lama dengan `nota_no` NULL belum tercakup.

**P2-09 — `payOpenOrderAtomic` menghapus seluruh item order, bukan hanya item yang dicatat**
- Status: SELESAI. Kode diubah: di dalam transaksi database, item order yang ada sekarang dibandingkan dengan item yang dibayar. Kalau berbeda, pembayaran ditolak dengan pesan "Pesanan berubah sejak pembayaran dibuka" dan tidak ada yang ditulis. Bukti: tes owner 2026-12-18, pembayaran normal berhasil. Tes negatif (pesanan berubah saat dialog bayar terbuka) belum dilakukan karena jalurnya belum ditemukan di UI.
- File/fungsi: `lib/core/local_db/local_db_transactions_pay.dart` → `payOpenOrderAtomic`
- Langkah perbaikan minimal: validasi item order di dalam transaksi sebelum menghapus.

**P2-10 — Nomor nota dibuat di luar transaksi dan tidak dijamin unik di server**
- Status: SELESAI. Bukti: commit `081ef2f` (CI hijau); unique index `transactions_user_nota_no` dibuat owner 2026-12-14 21:11 (Success); data server: `NTN-XUTTPT-0001/0002` sebelum reinstall dan `NTN-T7KZMM-0001/0002` sesudah reinstall, keduanya tersinkron tanpa penolakan.
- File/fungsi: `lib/core/local_db/local_db_transactions.dart` → `nextNotaNo`; `lib/services/supabase_service_data.dart` → `payOpenOrder`, `payPartialOpenOrder`
- Langkah perbaikan minimal: buat dan insert nota dalam satu transaksi SQLite; tambahkan unique `(user_id, nota_no)` di server.

**P2-11 — Penolakan permanen menandai data synced tanpa daftar yang bisa dilihat pengguna**
- Status: SELESAI. CI hijau, owner lolos tes void-hilang, pull ulang, dan kirim ulang (16:33).
- File/fungsi: `lib/core/local_db/local_db_rejections.dart` (baru: migrasi v29, `markRejectedRow`, `resetRejectedRow`, `listRejectedRows`, `countRejectedSync`); `markTransactionRejected`, `markProductRejected`, `markCategoryRejected`, `markVoidedOpenOrderRejected` (sekarang menyimpan `rejected_reason`); `lib/services/sync_runner_expenses_push.dart` (`_rejectPermanently`, klasifikasi permanen untuk pengeluaran); `replaceAllProducts`, `replaceAllCategories`, `replaceAllExpenseCategories`, `replaceAllExpenseItems` dan `markMissing*AsDeleted` (baris ditolak tidak lagi dihapus atau ditimpa pull); `lib/screens/settings/rejected_data_screen.dart` (baru); `lib/screens/settings/settings_about_section.dart` (tombol Lihat Data Ditolak).
- Perbaikan yang ikut: sebelumnya pull menghapus semua baris `is_synced = 1`, sehingga baris yang ditolak hilang di pull berikutnya. Itu bertentangan dengan janji "data tetap tersimpan di HP ini".
- Tes owner yang diperlukan: (1) Void transaksi uji, hapus baris servernya, sync. Harapan: muncul di Data Ditolak dengan alasan. (2) Sync lagi. Harapan: baris ditolak tetap ada. (3) Pulihkan baris di Supabase, tekan Kirim ulang. Harapan: void tersinkron.
- Catatan: Kirim ulang untuk transaksi mengembalikan `is_synced = 0`, sehingga transaksi melewati jalur push transaksi biasa juga, bukan hanya jalur void. Perilaku ini belum diuji.
- Belum dicakup: pusher penghapusan pengeluaran (`pushDeleted*`) masih menghitung error sebagai failure. Penolakan permanen di jalur itu bisa memblokir sync.

**P2-12 — Key pending order tertinggal saat order dibayar atau di-void (key yatim)**
- Status: SELESAI. Bukti: commit `050c975`; CI hijau untuk `050c975`; owner menyatakan semua tes lolos (2026-12-15). Key pending dihapus dalam transaksi yang sama dengan penghapusan order.
- File/fungsi: `lib/core/local_db/local_db_transactions_pay.dart` → `payOpenOrderAtomic`, `payPartialOpenOrderAtomic` (saat order habis); `lib/core/local_db/local_db_open_orders.dart` → `voidOpenOrderWithArchive`
- Penyebab: ketiga jalur menghapus baris `open_orders` tetapi tidak menghapus `pending_open_order_keys`. `pushUpserts` hanya membersihkan key saat order masih ada lokal, jadi key yatim tidak pernah hilang sampai reinstall.
- Dampak: sebelum P2-05 diperbaiki, key yatim tidak terlihat. Setelah P2-05 (hitungan join), key yatim tidak lagi memengaruhi angka, tetapi tabel tetap menumpuk. Tanpa P2-12, tabel tidak pernah dibersihkan.
- Langkah perbaikan minimal: hapus key pending di setiap jalur yang menghapus order.

**P2-13 — Sinkron bisa macet tanpa batas waktu; status berjalan tidak pernah dibersihkan**
- Status: SELESAI. Opsi (a) owner: batas waktu 15 detik per request lewat `httpClient` di `lib/main.dart` (`_TimeoutHttpClient`). Bukti: commit `392737f`, CI hijau (konfirmasi owner 2026-12-18), tes sinkron jaringan tidak stabil lulus, tes upload gambar produk jaringan lambat lulus. Ditemukan dari tes owner 2026-12-18 (Tentang Aplikasi: `inFlight=true queued=true`, "Sinkronisasi masih berjalan lebih dari 3 menit", 9 perubahan menunggu). Pulih setelah aplikasi ditutup dan dibuka. Yang terbukti dari kode:
  - `_performSync` menunggu `runner.run()` tanpa batas waktu. Peringatan 3 menit hanya mengubah teks status dan tidak menghentikan apa pun.
  - `syncData` memakai ulang `_activeSync` jika sudah ada. Jika satu run menggantung, setiap pemanggilan berikutnya ikut menunggu future yang sama, dan `_activeSync` tidak pernah dikosongkan.
  - `AutoSyncScheduler._runSync` membersihkan `_inFlight` dan menjadwalkan retry hanya di `finally`. Selama `syncData` belum kembali, tidak ada retry otomatis, dan `_tick` langsung keluar.
  - Akibatnya sync berhenti diam-diam sampai app di-restart, dan tidak ada status gagal yang muncul karena run belum selesai.
- Penyebab spesifik (await mana yang menggantung di `SyncRunner.run()`) belum diketahui. Supabase diinisialisasi tanpa batas waktu di `lib/main.dart`.
- File/fungsi: `lib/services/supabase_service.dart` → `syncData`, `_performSync`; `lib/services/auto_sync_scheduler.dart` → `_runSync`, `_tick`; `lib/services/sync_runner.dart` → `run()`.
- Dampak: data pending tidak terkirim sampai restart. Jika perangkat hilang atau rusak sebelum itu, penjualan yang belum sinkron ikut hilang.
- Langkah perbaikan (usulan, belum disetujui owner):
  - (a) Batas waktu per panggilan jaringan supaya request gagal dan run selesai sebagai kegagalan. Perlu dicek dulu apakah `supabase_flutter ^2.5.6` menerima klien HTTP dengan timeout. Belum diverifikasi.
  - (b) Batas waktu keseluruhan per siklus di scheduler yang juga mengosongkan `_activeSync` dan `_inFlight`. Hanya (b) saja berisiko dua run berjalan bersamaan dan menimbulkan duplikat, jadi harus disertai penjaga run aktif.
- Belum diketahui: await mana yang menggantung. Perlu reproduksi dengan jaringan tidak stabil, atau log tambahan di `SyncRunner.run()`.

**P2-14 — Omzet dan untung per menu tidak dikurangi diskon**
- Status: SELESAI. Bukti: commit `f38f59e` dan `873c34e`; CI hijau dan tes lolos (konfirmasi owner 2026-12-19 20:34). Daftar tes tidak dicatat per nama. Ringkasan perubahan: omzet dan untung per menu memakai omzet bersih. Diskon transaksi (manual dan otomatis) dibagi proporsional ke tiap item dengan helper `_allocateDiscount`; sisa pembulatan masuk ke item terakhir yang bernilai. Nilai `unit_price` tetap harga daftar. Dampak di data server: Rp 20.000 dari Rp 31.270.000 (133 transaksi, 2026-12-19). Kartu Keuntungan per Menu (`reports_margin_table.dart`) ikut memakai omzet bersih. Riwayat dan Rincian Uang menampilkan diskon per transaksi dan per periode.
- Penyebab: `getProductPerformanceBetween` menghitung omzet dari `transaction_items.price * qty`, yaitu harga daftar. Diskon manual (`bill_discount`) dan diskon otomatis (`auto_discount`) hanya disimpan di level transaksi (`supabase_service_data.dart`, baris 112-115 dan 184-187), sehingga tidak ikut dikurangkan.
- Dampak: omzet dan untung per menu terlalu besar. Margin tampak lebih sehat, sehingga menu yang tipis bisa lolos dari peringatan "Margin Rendah". Total per menu tidak akan cocok dengan "Uang Masuk". Menu Terlaris dan Keuntungan per Menu terdampak karena memakai sumber yang sama.
- File/fungsi: `lib/core/local_db/local_db_reports.dart` → `getProductPerformanceBetween`; `lib/screens/reports/reports_top_products.dart`; `lib/screens/reports/reports_margin_table.dart`
- Cara ukur (Supabase, sekali jalan): bandingkan `sum(ti.price * ti.qty)` dengan `sum(total)` dan `sum(bill_discount + auto_discount)` untuk periode yang sama.

**P2-15 — Kartu Pengeluaran hanya membaca 200 baris pertama**
- Status: SELESAI. Bukti: commit `f38f59e`; CI hijau dan tes lolos (konfirmasi owner 2026-12-19 20:34). Daftar tes tidak dicatat per nama. Kode diubah: `buildReport` memanggil `getExpensesBetween` dan `getTransactionsBetween` dengan `limit: null`, sehingga tidak terpotong 200. Belum terpicu: bulan ini baru 27 pengeluaran.
- Penyebab: `report_service.dart` memanggil `getExpensesBetween(start, end)` tanpa `limit`, sehingga memakai default 200 (`local_db_reports.dart`).
- Dampak: jika satu periode punya lebih dari 200 pengeluaran, kartu Pengeluaran dan jumlah per nama hanya menghitung 200 entri pertama, tanpa peringatan. Angka "Modal & Belanja" di ringkasan memakai SQL terpisah tanpa batas, sehingga keduanya bisa tidak cocok.
- File/fungsi: `lib/services/report_service.dart` → `ReportService.build`; `lib/core/local_db/local_db_reports.dart` → `getExpensesBetween`; `lib/screens/reports/reports_lists.dart` → `_expensesCard`

**P2-16 — Perubahan order terbuka dari perangkat lain tidak diterapkan ke order yang sudah ada lokal**
- Status: SELESAI. Bukti: commit `5fa0fee`, Flutter CI hijau. Tes perangkat tidak dilakukan. `insertPulledOpenOrder` kini memperbarui order dan item yang sudah ada jika order tidak pending lokal; order pending tidak disentuh.
- File/fungsi: `lib/core/local_db/local_db_open_orders.dart` → `insertPulledOpenOrder`; `lib/services/sync_runner_open_orders.dart` → `pull`
- Penyebab: pull memanggil `insertPulledOpenOrder` untuk order yang `updated_at`-nya melewati watermark, tetapi fungsi langsung berhenti jika `order_key` sudah ada. Tidak ada pembedaan antara order lokal yang masih pending dan order lokal yang bersih.
- Dampak: item atau qty order yang diubah di perangkat lain tidak pernah masuk ke perangkat yang sudah punya order tersebut. Order baru tetap masuk.
- Langkah perbaikan minimal: perbarui order yang sudah ada jika tidak pending lokal; lewati hanya order yang masih punya perubahan lokal.

**P2-17 — Tombstone hapus order bisa menghapus order baru dengan key yang sama**
- Status: SELESAI. Bukti: commit `e46794b`, Flutter CI hijau (`flutter analyze` + `flutter test`). Tes perangkat tidak dilakukan. `createOpenOrder` menghapus tombstone key yang sama dalam transaksi yang sama, sehingga order baru tidak ikut terhapus atau ditolak pull.
- File/fungsi: `lib/core/local_db/local_db_open_orders.dart` → `createOpenOrder`
- File/fungsi: `lib/services/sync_runner.dart` → `run` (`pushDeletes` sebelum `pushUpserts`); `lib/services/sync_runner_open_orders.dart` → `pushDeletes`, `pushUpserts`; `lib/core/local_db/local_db_open_orders.dart` → `insertPulledOpenOrder`
- Penyebab: hapus, bayar, atau void order menulis `deleted_open_order_keys`. Jika order baru dibuat dengan key yang sama sebelum tombstone terkirim, lalu `pushDeletes` gagal sementara `pushUpserts` berhasil, tombstone tetap ada. Sync berikutnya `pushDeletes` menghapus order baru di server; pull juga menolak order server selama tombstone ada.
- Dampak: order baru hilang dari server dan tidak bisa ditarik; data order lokal dan server tidak cocok.
- Langkah perbaikan minimal: hapus tombstone saat order dengan key sama dibuat atau di-push ulang, atau bedakan generasi order (misalnya tombstone dengan waktu atau ID).

**P2-18 — Baris yang ditolak server masih bisa tertimpa pull (P2-11 belum tuntas)**
- Status: SELESAI. Bukti: commit `5fa0fee`, Flutter CI hijau. Tes perangkat tidak dilakukan. `upsertCategory`, `upsertExpenseCategory`, `upsertExpenseItem`, `upsertPulledExpense`, `upsertProductFromPull`, dan `upsertPulledAutoDiscount` kini melewati baris lokal yang `sync_rejected = 1` (helper `isLocalRowRejected` di `local_db_rejections.dart`).
- File/fungsi: `lib/services/sync_runner_pull.dart` → `_pullCategories`, `_pullProducts`; `lib/services/sync_runner_expenses_pull.dart` → `pullCategories`, `pullItems`, `pullExpenses`; `lib/core/local_db/local_db_categories.dart` → `upsertCategory`; `lib/core/local_db/local_db_expense_categories.dart` → `upsertExpenseCategory`; `lib/core/local_db/local_db_expense_items.dart` → `upsertExpenseItem`; `lib/core/local_db/local_db_expenses.dart` → `upsertPulledExpense`
- Penyebab: pull hanya melewati baris dengan `is_synced = 0`, sedangkan baris ditolak ditandai `is_synced = 1, sync_rejected = 1`. Upsert memakai `ConflictAlgorithm.replace` dan `toDb()` tidak membawa `sync_rejected` atau `rejected_reason`, sehingga penanda penolakan hilang. Produk mempertahankan penanda, tetapi isinya diganti versi server.
- Dampak: baris ditolak bisa hilang dari Data Ditolak atau isi lokal yang ditolak tertimpa, bertentangan dengan janji P2-11.
- Langkah perbaikan minimal: lewati baris `sync_rejected = 1` di semua jalur pull dan upsert, atau pertahankan kolom penolakan saat replace.

### P3 — LOW

**P3-01 — Cache `_dbFuture` menyimpan future yang gagal**
- Status: SELESAI. Bukti: commit `1c265a7`, Flutter CI hijau (commit `b30e73e`). Tes perangkat tidak dilakukan. Future gagal dihapus dari cache sebelum error diteruskan, jadi percobaan berikutnya membuka ulang database.
- File/fungsi: `lib/core/local_db.dart` → `database` getter

**P3-02 — Struk dicetak dari transaksi terbaru berdasarkan `created_at`**
- Status: SELESAI. Bukti: commit `5fa0fee`, Flutter CI hijau. Tes perangkat tidak dilakukan. `payOpenOrder`/`payPartialOpenOrder` mengembalikan ID transaksi; dialog menyimpannya di `_paidTransactionId` dan mencetak lewat `getLocalTransactionById`.
- File/fungsi: `lib/screens/pos/pos_payment_dialog.dart` → `_pay` (`getLocalTransactions(limit: 1)`)

**P3-03 — Password tersimpan di secure storage untuk login offline**
- Status: DITUTUP. Password plaintext dibutuhkan `tryAutoLoginAndSync` untuk `signInWithPassword`; secure storage sudah terenkripsi OS. Hash tidak bisa dipakai. Sisa risiko diterima; tidak diubah.
- File/fungsi: `lib/services/supabase_service.dart` → `_saveSecurePassword`

**P3-04 — Watermark pull global tanpa overlap untuk tabel selain transaksi**
- Status: SELESAI. Bukti: commit `5fa0fee`, Flutter CI hijau. Tes perangkat tidak dilakukan. Getter `AppSettings.lastPullTime` kini mengembalikan watermark dikurangi overlap 5 menit (sama dengan jalur transaksi).
- File/fungsi: `lib/services/sync_runner.dart` → `run()` (`setLastPullTime` maksimum lintas tabel)

**P3-05 — `replaceAllProducts` dan `replaceAllCategories` bersifat destruktif**
- Status: SELESAI. Bukti: commit `0ea02f3` menghapus `replaceAllProducts`, `replaceAllCategories`, `replaceAllExpenseCategories`, `replaceAllExpenseItems` yang tidak punya pemanggil.
- File/fungsi: `lib/core/local_db/local_db_products.dart`, `lib/core/local_db/local_db_categories.dart`

**P3-06 — Menu terlaris bisa terpecah jika nama produk pernah berubah**
- Status: SELESAI. Bukti: commit `5fa0fee`, Flutter CI hijau. Tes perangkat tidak dilakukan. `getProductPerformanceBetween` mengelompokkan hanya berdasarkan `product_id`; nama diambil dari item terbaru.
- Penyebab: `getProductPerformanceBetween` mengelompokkan berdasarkan `product_id` dan `product_name`. Nama di item adalah salinan saat transaksi dibuat.
- Dampak: jika nama produk pernah diganti, satu menu tampil sebagai dua baris di Menu Terlaris.
- File/fungsi: `lib/core/local_db/local_db_reports.dart` → `getProductPerformanceBetween`

**P3-07 — Closing tersimpan di tanggal salah jika layar lewat tengah malam**
- Status: SELESAI. Bukti: commit `5fa0fee`, Flutter CI hijau. Tes perangkat tidak dilakukan. `_loadedDateKey` menyimpan tanggal dari `_load` dan dipakai saat `_submit`.
- File/fungsi: `lib/screens/closing_screen.dart` → `_load`, `_todayKey`, `_submit`
- Penyebab: ringkasan closing dihitung saat layar dibuka, tetapi `closingDate` diambil ulang dari `DateTime.now()` saat submit.
- Dampak: jika layar closing dibiarkan terbuka melewati tengah malam, closing disimpan untuk tanggal baru dengan total hari sebelumnya.
- Langkah perbaikan minimal: simpan tanggal yang dipakai saat `_load` dan gunakan tanggal itu saat submit, atau muat ulang saat tanggal berubah.

## Ringkasan status

| Prioritas | Jumlah | Belum diperbaiki | Selesai / ditutup |
|---|---|---|---|
| P1 | 13 | 0 | 13 (12 SELESAI, 1 DITUTUP) |
| P2 | 18 | 0 | 18 (SEMUA SELESAI) |
| P3 | 7 | 0 | 7 (6 SELESAI, 1 DITUTUP) |

## Catatan untuk sesi berikutnya

- Ikuti `AGENTS.md` dan `AI_RULES.md` sebelum mengubah kode apa pun.
- Jangan ubah status menjadi SELESAI tanpa bukti (commit hash, hasil tes, atau hasil query).
- Kerjakan satu bug per permintaan kecuali user meminta lebih banyak.
- Semua bug P1, P2, P3 sudah ditutup (SELESAI/DITUTUP); sebagian besar tanpa tes perangkat, lihat kolom Bukti per entri.
- Setiap perubahan pada `lib/models` wajib memperbarui file tes di `test/`.
- Untuk bug yang belum diketahui caller atau jalurnya (P1-06, P1-08, P3-05), minta user mengirim kode terkait sebelum memperbaiki.
