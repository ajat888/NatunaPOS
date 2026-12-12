# Catatan Diskusi NatunaPOS

## Fitur diskon otomatis — 2026-12-10 20:35

**Tujuan:** Menu Pengaturan > Diskon Otomatis. Daftar diskon aktif + tombol tambah. Form: judul, berlaku sampai (tanggal akhir), pilih beberapa menu, diskon nominal (Rp), simpan. Saat bayar, jika SEMUA menu terpilih ada di pesanan, potongan Rp dihitung sekali per transaksi dan ditampilkan satu baris tepat sebelum total di struk (contoh: "Diskon Jumat Berkah -Rp xxx"). Setelah tanggal berakhir, harga kembali normal.

**Putusan:**
- Syarat valid: semua menu terpilih wajib ada di pesanan (AND). Berlaku juga untuk menu ke-3 dan seterusnya.
- Hitung: nominal sekali per transaksi, bukan per menu, bukan per porsi.
- Batas potongan: tidak ada batas khusus; dibatasi default `clamp(0, subtotal)` seperti logika diskon manual yang ada.
- Struk: satu baris sebelum total.
- Diskon berakhir: transaksi lama tidak berubah; diskon baru tidak berlaku setelah tanggal akhir.
- Digabung dengan diskon manual: ya, dengan syarat tidak mencampur kolom. Usulan: `bill_discount` tetap untuk diskon manual; diskon otomatis disimpan di kolom terpisah. Alternatif (menggabung ke `bill_discount`) DITOLAK karena merusak arti `discount_type`/`discount_value` dan membuat laporan tidak bisa membedakan keduanya.

**Belum:**
- Konfirmasi usulan kolom terpisah untuk diskon otomatis (nama + nominal) di `transactions`.
- Cek RLS dan kolom `store_id`/`user_id` untuk tabel aturan diskon baru di Supabase (belum ada datanya).
- Dampak ke laporan (`report_service.dart`, `reports_*`) dan dasar pajak (`dasarPajak` di `supabase_service_data.dart`) belum diputuskan.

**Berkas:** belum ada yang disentuh; `point.md` ini baru dibuat.

**Langkah berikutnya:**
1. Konfirmasi kolom terpisah untuk diskon otomatis.
2. Jalankan SQL cek RLS dan kolom store (sudah saya siapkan di balasan chat).
3. Setelah 1 dan 2, baru susun daftar file yang akan disentuh dan minta persetujuan sebelum menulis kode (AI_RULES §9).

**Catatan:** `point.md` ini belum memuat perubahan kode. Jangan menganggap fitur sudah dibuat.

## Fitur diskon otomatis — jawaban pemilik, 2026-12-10 20:45

**Tujuan:** tidak berubah dari entri sebelumnya.

**Putusan (tambahan):**
- Kolom baru di `transactions`: `auto_discount` (integer, nominal) dan `auto_discount_name` (text, judul). Diskon manual tetap di `bill_discount`/`discount_type`/`discount_value`. Total = subtotal − auto_discount − bill_discount.
- Dasar pajak dikurangi diskon otomatis hanya jika pajak diaktifkan (sama seperti diskon manual).
- Laporan: diskon otomatis ditampilkan sebagai label terpisah, tidak digabung ke angka diskon manual.
- Batas potongan: tidak boleh melebihi subtotal; total tidak boleh minus.
- Perhitungan diskon dilakukan saat pembayaran, bukan saat pesanan masih dibuka.
- Hanya pemilik akun yang boleh membuat diskon otomatis.
- Duplikasi: dilarang membuat diskon dengan himpunan menu yang sama persis dengan diskon yang sudah ada (tampilkan peringatan). Himpunan yang hanya beririsan (A+C, B+C terhadap A+B) boleh dibuat.
- Tabel aturan diskon baru wajib punya `user_id` dengan policy RLS `users_own_data` (`auth.uid() = user_id`), sama seperti tabel lain.

**Belum:**
- Saat pembayaran A+B+C dan ada dua diskon valid (A+B dan B+C), apakah keduanya diterapkan (menu B terpotong dua kali), atau hanya satu? Jika hanya satu, aturan pemilihannya apa?

**Berkas:** belum ada yang disentuh.

**Langkah berikutnya:**
1. Jawab pertanyaan "Belum".
2. Susun daftar berkas yang akan disentuh, lalu minta persetujuan sebelum menulis kode (AI_RULES §9).

## Fitur diskon otomatis — jawaban pemilik, 2026-12-10 20:47

**Putusan (tambahan):**
- Dua diskon yang sama-sama valid (A+B dan B+C pada pesanan A+B+C) diterapkan keduanya. Harga menu B tidak diubah; masing-masing diskon mengurangi total transaksi sekali dengan nominalnya sendiri.
- Total diskon otomatis = jumlah nominal semua diskon yang valid, dibatasi maksimal subtotal.
- Struk menampilkan satu baris per diskon yang diterapkan, di atas total, dengan judul masing-masing.

**Belum:**
- Konfirmasi: total diskon otomatis = jumlah semua diskon yang valid, dibatasi subtotal. Benar?

**Berkas:** belum ada yang disentuh.

## Fitur diskon otomatis — konfirmasi akhir, 2026-12-10 20:51

**Putusan (final):**
- Total diskon otomatis = jumlah nominal semua diskon yang valid untuk pesanan, dibatasi maksimal subtotal. Dikonfirmasi pemilik.

**Belum:**
- Daftar berkas yang akan disentuh dan persetujuan sebelum menulis kode (AI_RULES §9).

**Berkas:** belum ada yang disentuh.

## Fitur diskon otomatis — implementasi, 2026-12-11

**Tujuan:** Pengaturan > Diskon Otomatis (daftar aktif + tambah). Diskon dihitung saat bayar; semua menu terpilih harus ada di pesanan; potongan Rp sekali per transaksi; satu baris per diskon di struk tepat sebelum TOTAL; diskon ganda pada pesanan diterapkan keduanya; duplikasi himpunan menu ditolak dengan pesan error.

**Putusan:**
- Kolom baru `transactions.auto_discount` (int) dan `transactions.auto_discount_name` (text, berisi JSON rincian `[{title, amount}]`). Diskon manual tetap di `bill_discount`.
- Hitung total: `dasarPajak = subtotal - autoDiscount - manualDiscount`, lalu pajak bila aktif.
- Logika hitung ada di `lib/core/auto_discount_math.dart` dan dipakai dialog bayar serta layanan simpan, supaya layar dan data tersimpan selalu sama.
- Sync: tabel `auto_discounts` dan `auto_discount_items`, pull memakai `updated_at` (klien mengirimnya eksplisit di update/hapus).
- Ditolak: menggabung ke `bill_discount` (merusak arti kolom dan laporan).

**Berkas:**
- `lib/models/auto_discount.dart` (dibuat)
- `lib/core/auto_discount_math.dart` (dibuat)
- `lib/core/local_db/local_db_auto_discounts.dart` (dibuat)
- `lib/core/local_db/local_db_transactions_migrations.dart` (dibuat; dipindah dari `local_db_transactions.dart` agar di bawah 500 baris)
- `lib/core/local_db/local_db_transactions.dart` (diubah)
- `lib/core/local_db/local_db_transactions_pay.dart` (diubah)
- `lib/core/local_db.dart` (diubah: mixin, versi DB 23, migrasi, hitung pending sync)
- `lib/models/transaction.dart` (diubah)
- `lib/services/supabase_service.dart`, `supabase_service_data.dart`, `supabase_service_auto_discount.dart` (dibuat/diubah)
- `lib/services/sync_runner.dart`, `sync_runner_auto_discounts.dart` (dibuat), `sync_runner_push.dart`, `sync_runner_pull.dart` (diubah)
- `lib/services/printer_receipt.dart`, `printer_service.dart` (diubah)
- `lib/screens/pos_screen.dart`, `pos/pos_payment_dialog.dart` (diubah)
- `lib/screens/settings_screen.dart`, `settings/settings_auto_discount_section.dart`, `settings/settings_auto_discount_form.dart` (dibuat)

**Belum:**
- Verifikasi compile: `flutter analyze` belum dijalankan (AI_RULES §14). Harus lewat GitHub Actions.
- Aturan "hanya pemilik" belum dijaga di kode aplikasi. Tidak ada pengecekan peran di `lib/`. Yang ada hanya isolasi per `user_id` (RLS). Perlu keputusan: apakah cukup begitu, atau perlu cek peran.
- Laporan (`report_service.dart`, `reports_*`) belum menampilkan label diskon otomatis terpisah.
- Dialog pembayaran tidak memuat ulang aturan jika aturan berubah saat dialog terbuka.

**Langkah berikutnya:**
1. Push dan tunggu hasil GitHub Actions (`flutter analyze`, `flutter test`).
2. Putuskan aturan peran pemilik.
3. Kerjakan label laporan.

**Catatan:** Diskon yang sudah berakhir tetap memblokir pembuatan diskon dengan kombinasi menu yang sama (cek duplikasi memakai semua aturan non-hapus).

## Diskon otomatis — layar kosong, 2026-12-11 14:17

**Penyebab:** `_AutoDiscountSection` mengembalikan `ListView` di dalam `_SettingsDetailPage` yang sudah berupa `ListView`. Dua scroll bersarang tanpa batas tinggi membuat layar gagal dibangun (tampil kosong di build release).
**Perbaikan:** `settings/settings_auto_discount_section.dart` diganti `ListView` menjadi `Column` (`mainAxisSize: min`).
**Berkas:** `lib/screens/settings/settings_auto_discount_section.dart` (diubah)
**Langkah berikutnya:** build ulang APK, lalu cek layar Diskon Otomatis.

## Diskon otomatis — edit dan kelompok kategori, 2026-12-11 14:35

**Permintaan pemilik:** (1) diskon bisa diedit; (2) daftar menu di form dikelompokkan per kategori, urut abjad.

**Putusan:**
- Edit memakai form yang sama dengan tambah (`_AutoDiscountFormPage(existing: ...)`). Judul, tanggal, nominal, dan menu bisa diubah.
- Saat edit, aturan ditandai belum tersinkron. Sync push mengganti daftar menu di server (hapus lalu isi ulang), bukan hanya header.
- Cek duplikasi saat edit mengecualikan aturan itu sendiri.
- Daftar menu: kelompok kategori urut abjad; produk dalam kelompok urut abjad; "Tanpa Kategori" selalu di bawah. Nama kategori juga mengambil kategori nonaktif, supaya produk lama tidak jatuh ke "Lainnya".

**Berkas:**
- `lib/services/supabase_service_auto_discount.dart` (diubah: `updateAutoDiscount`, validasi bersama)
- `lib/core/local_db/local_db_auto_discounts.dart` (diubah: `updateAutoDiscount`)
- `lib/services/sync_runner_auto_discounts.dart` (diubah: push update mengganti item)
- `lib/screens/settings/settings_auto_discount_form.dart` (diubah: mode edit, kelompok kategori)
- `lib/screens/settings/settings_auto_discount_section.dart` (diubah: tombol edit)

**Belum:**
- Verifikasi compile: `flutter analyze` belum dijalankan (AI_RULES §14).
- Jika aturan berisi menu yang sudah dihapus dari daftar produk, menu itu tetap tersimpan saat diedit dan tidak tampil di form. Belum diputuskan apakah ini perlu dibersihkan.

**Langkah berikutnya:** build ulang, cek GitHub Actions, lalu uji edit dan urutan kategori di perangkat.

## Popup sukses sinkronisasi, 2026-12-11 20:25

**Permintaan pemilik:** popup dari atas ke bawah selama 3 detik saat sinkron berhasil. Berlaku untuk sync manual dan otomatis, tapi hanya jika ada data yang benar-benar terkirim.

**Putusan:**
- Jumlah "terkirim" = jumlah antrean belum-tersinkron sebelum sync dikurangi sesudah sync (`countPendingSync`). Dipilih karena tidak perlu mengubah semua berkas push. Batasannya: data yang ditulis saat sync sedang berjalan bisa membuat angka lebih kecil dari yang sebenarnya terkirim, dan popup bisa tidak muncul walau ada data terkirim. Ini lebih aman daripada angka yang terlalu besar.
- Popup tidak muncul jika sync gagal atau hanya menarik data (tanpa kirim).
- Popup memakai overlay global (`UpdateService.navigatorKey`), tidak menangkap sentuhan (`IgnorePointer`), dan hanya satu popup tampil dalam satu waktu.
- Tampil total 3 detik: masuk 250 ms, tahan 2500 ms, keluar 250 ms.

**Berkas:**
- `lib/services/sync_toast.dart` (dibuat)
- `lib/services/supabase_service.dart` (diubah: hitung antrean sebelum dan sesudah sync, panggil `SyncToast.showSuccess`)

**Belum:**
- Verifikasi compile: `flutter analyze` belum dijalankan (AI_RULES §14).
- Belum diuji di perangkat: posisi popup terhadap status bar dan apakah tampil saat layar splash.

**Langkah berikutnya:** build ulang, cek GitHub Actions, lalu uji sync manual dengan satu transaksi baru.

## No. Nota struk terlalu panjang, 2026-12-11 20:50

**Penyebab:** ID transaksi yang belum tersinkron berupa angka negatif berbasis mikrodetik, sehingga nomor nota ikut panjang dan wrap ke baris berikutnya.
**Perbaikan sementara:** nota memakai 4 digit terakhir dari nilai absolut ID (`printer_receipt.dart`).
**Risiko yang belum diselesaikan:** setelah sync, ID berubah ke angka server. Cetak ulang struk yang sama bisa menghasilkan nomor nota berbeda, dan dua transaksi bisa kebetulan memiliki 4 digit terakhir yang sama.
**Belum:** pemilik perlu memutuskan apakah nomor nota dibuat stabil (kolom tersimpan saat bayar, misalnya `NTN-YYYYMMDD-urutan`).

## No. Nota stabil (format urutan harian), 2026-12-11 21:05

**Putusan pemilik:** format `NTN-YYYYMMDD-0001`, urutan harian (pilihan b). SQL `nota_no` sudah dijalankan.
**Penggantian:** perbaikan sementara 4 digit dari ID (commit `ae289c2`) digantikan. Transaksi baru memakai nomor tersimpan. Transaksi lama tanpa nomor tetap memakai format fallback.

**Cara kerja:** `LocalDbTransactions.nextNotaNo(day)` mengambil nomor tertinggi hari itu dari database lokal, lalu menambah 1. Nomor disimpan saat bayar (kedua jalur bayar dan jalur simpan langsung), ikut dikirim saat sync, dan ikut ditarik saat pull.

**Berkas:**
- `lib/models/transaction.dart` (diubah: field `notaNo`)
- `lib/core/local_db.dart` (diubah: versi DB 24, kolom `nota_no` di create dan migrasi)
- `lib/core/local_db/local_db_transactions.dart` (diubah: `nextNotaNo`, `notaNo` di insert dan pull)
- `lib/core/local_db/local_db_transactions_pay.dart` (diubah: `notaNo` di dua jalur bayar)
- `lib/services/supabase_service_data.dart` (diubah: nomor dibuat dan dikirim di tiga jalur)
- `lib/services/sync_runner_push.dart`, `sync_runner_pull.dart` (diubah: kolom `nota_no`)
- `lib/services/printer_receipt.dart` (diubah: pakai nomor tersimpan)

**Risiko yang diketahui:** nomor dibuat dari data lokal. Jika dua perangkat membayar saat offline di hari yang sama, keduanya bisa menghasilkan nomor yang sama, karena belum saling melihat data. Perbaikannya butuh penghitung dari server atau awalan per perangkat. Belum diputuskan.

**Belum:** verifikasi compile (`flutter analyze`, AI_RULES §14) lewat GitHub Actions.

## Audit bug NatunaPOS — perbaikan H1, M1, L1, 2026-12-12 13:40

**Tujuan:** mengerjakan temuan dari `AUDIT_NATUNAPOS.md` (commit 67e4e1a) yang disetujui pemilik: H1, M1, L1, masing-masing sebagai perubahan terpisah.

**Putusan:**
- H1 (dikerjakan): rincian transaksi di laporan menampilkan satu baris per diskon otomatis dan baris Total jika ada diskon otomatis. Tidak ada label yang diubah.
- M1 (dikerjakan): cek duplikasi diskon hanya menghitung diskon yang aktif hari ini (`isActiveOn(DateTime.now())`).
- L1 (dikerjakan): fungsi `saveTransaction` di `supabase_service_data.dart` dihapus.
- M2 (ditutup): pemilik memilih opsi (c), nomor nota tetap, karena toko hanya memakai satu perangkat kasir. Risiko nomor kembar tetap ada jika perangkat kedua ditambahkan kelak.

**Belum:**
- Verifikasi compile (`flutter analyze`) dan build belum dijalankan. Hanya bisa lewat GitHub Actions.
- Push: sudah berhasil. Commit sampai 5a7f213 sudah ada di `origin/main` (dicek 2026-12-12).
- Ringkasan harian dan closing belum diperiksa apakah mengabaikan `auto_discount` (audit H1 bagian "cek juga").
- `LocalDb.insertTransaction` (`local_db_transactions.dart`) sekarang tidak punya pemanggil setelah L1. Belum diputuskan: dihapus (AI_RULES §15.2) atau dibiarkan.
- Aturan lama di entri 2026-12-11 ("diskon yang sudah berakhir tetap memblokir kombinasi yang sama") bertentangan dengan M1. Sudah diganti oleh keputusan pemilik untuk M1; entri lama tidak dihapus.
- Aturan "hanya pemilik membuat diskon" (M3), split bill (L3), dan menu yang sudah dihapus (L5) belum dikerjakan.

**Berkas:**
- `lib/screens/reports/reports_lists.dart` (diubah, commit 853a3cc)
- `lib/screens/reports_screen.dart` (diubah: import `auto_discount_math.dart`, commit 853a3cc)
- `lib/services/supabase_service_auto_discount.dart` (diubah, commit e46d7cf)
- `lib/services/supabase_service_data.dart` (diubah, commit f02e9bc)
- `point.md` (diubah, tidak di-commit)

**Langkah berikutnya:**
1. Pemilik mengaktifkan akses push ke `ajat888/NatunaPOS`, atau menjalankan `git push origin main` dari mesin yang punya akses.
2. Setelah push, baca hasil GitHub Actions `flutter_ci.yml` (`flutter analyze` dan `flutter test`).
3. Putuskan nasib `LocalDb.insertTransaction`.
4. Cek ringkasan harian dan closing untuk `auto_discount`.

**Catatan:** commit memakai identitas `Claude <noreply@anthropic.com>`. Jangan menganggap perubahan sudah jalan sebelum CI hijau.

## Perbaikan bug sinkronisasi (audit) — 2026-12-12 14:30

**Tujuan:** memperbaiki bug H1–H3, M1–M5, L1–L2 dari audit sinkronisasi dalam satu branch.
**Putusan:** satu commit untuk semua perbaikan (dipilih pemilik). Branch `fix/sync-audit`, PR #17 (draft), tidak ke `main` sebelum CI hijau dan disetujui. M2 butuh SQL trigger di Supabase dijalankan dulu. Kategori produk yang ditolak FK dicoba ulang, bukan dikosongkan (dipilih pemilik). ID transaksi gagal tarik disimpan di tabel lokal `sync_skipped_transactions` (schema v25), bukan menahan watermark (dipilih pemilik).
**Belum:** belum dikompilasi (AI_RULES §14), harus lolos CI. Diskon lama yang sudah punya ID produk lokal tidak dipulihkan otomatis; perlu dibuat ulang. Hitungan toast belum mencakup pengeluaran dan closing.
**Berkas:** `lib/core/sync_error_classifier.dart` (dibuat), `lib/core/local_db/local_db_sync_skips.dart` (dibuat), `test/sync_error_classifier_test.dart` (dibuat), `lib/core/local_db.dart` (diubah, v25), `lib/core/local_db/local_db_products.dart` (diubah), `lib/core/local_db/local_db_auto_discounts.dart` (diubah), `lib/services/sync_runner.dart` (diubah), `lib/services/sync_runner_push.dart` (diubah), `lib/services/sync_runner_pull.dart` (diubah), `lib/services/sync_runner_auto_discounts.dart` (diubah), `lib/services/supabase_service.dart` (diubah).
**Langkah berikutnya:** 1) Jalankan SQL trigger di Supabase (lihat isi PR #17). 2) Tunggu CI PR #17 hijau. 3) Uji di perangkat: buat produk offline, buat diskon memakai produk itu, sync, cek diskon berlaku di kasir. 4) Jika lolos, minta persetujuan merge.
**Catatan:** urutan penting. Jika build ini dipakai sebelum SQL trigger dijalankan, edit diskon tidak akan terkirim ke perangkat lain karena `updated_at` tidak berubah di server.
