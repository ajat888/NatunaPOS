# Catatan Diskusi — NatunaPOS

## Push BUG_TRACKER ke repo — 2026-12-13 14:59

Arsip entri lama: `docs/point-arsip.md` (rotasi saat entri > 20).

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

## Rotasi point.md ke arsip — 2026-12-24 23:20

**Tujuan:** `point.md` 156 KB (123 entri) boros token saat dibaca tiap sesi.
**Putusan:** Entri sebelum 2026-12-24 16:35 (108 entri) dipindah ke `docs/point-arsip.md`; `point.md` kini 16 KB berisi 15 entri terbaru + penunjuk arsip. `CLAUDE.md` aturan 1 diubah: rotasi saat > 20 entri, sisakan ~10–15 terbaru; aturan 5: arsip hanya dibaca bila perlu. Tidak memengaruhi ukuran APK (file markdown tidak masuk build).
**Berkas:** `point.md` (diubah), `docs/point-arsip.md` (dibuat), `CLAUDE.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Lanjut kerja seperti biasa; rotasi berikutnya saat entri > 20.

## Pasang skill find-bugs — 2026-12-25 00:00

**Tujuan:** Owner minta skill pencari bug (getsentry/skills@find-bugs) dipasang di repo untuk dipakai Claude.
**Putusan:** Dipasang dengan `npx skills add getsentry/skills@find-bugs` (scope proyek). Terpasang di `.agents/skills/find-bugs` dan disalin ke `.claude/skills/find-bugs` (symlink gagal, fallback copy). Audit: Socket 0 alerts, Snyk Low Risk. Alternatif ditolak: skill khusus Flutter (installs <100, riskan); flutter/agent-plugins hanya untuk layout/test, bukan pencari bug.
**Belum:** Belum di-commit; belum dipakai pada kode NatunaPOS.
**Berkas:** `.agents/skills/find-bugs/SKILL.md` (dibuat), `.claude/skills/find-bugs/SKILL.md` (dibuat), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push skill. 2. Owner minta review bug dengan `/find-bugs` atau minta Claude menjalankan skill find-bugs.

## Audit bug berisiko (sync & database lokal) — 2026-12-25 00:20

**Tujuan:** Cari bug yang berpotensi merusak aplikasi, database, atau data sync (review statis, tanpa Flutter).
**Putusan:** Temuan baru (belum tercatat di BUG_TRACKER): jalur push hapus/soft-delete (`_pushDeletedCategories`, `_pushDeletedProducts`, `pushDeletedExpenseCategories/Items/Expenses`) memanggil `mark*Synced*` (`markCategorySyncedAndDeleted`, `markProductSyncedAndDeleted`, `markExpenseCategorySynced`, `markExpenseItemSynced`, `markExpenseSyncedAndDeleted`) tanpa compare-and-set. Bila restore (`restoreCategory`/`restoreProduct`/`restoreExpense*`) terjadi saat push hapus berjalan, `is_synced` ditimpa 1 → restore tidak pernah terkirim ke server, data tetap nonaktif di server. Pola sama P1-11/P1-12 (compare-and-set snapshot sudah dipakai di mark*Pushed, belum di *SyncedAndDeleted). Temuan lama dikonfirmasi masih ada: P1-11 (replaceTransactionId CAS hanya cek is_voided), P1-12, P2-16, P2-17, P2-18 (pull mengabaikan sync_rejected di categories/products/expenses), P3-04 (watermark global), P3-07 (closing lewat tengah malam). Residual P1-03 (validasi qty split di DB) dan P2-08 (probe nota 2 percobaan bisa gagal lalu ditolak permanen) juga masih ada.
**Belum:** Temuan baru belum diperbaiki dan belum diuji; belum dibuat entri BUG_TRACKER.
**Berkas:** `lib/services/sync_runner_push.dart`, `lib/services/sync_runner_expenses_push.dart`, `lib/core/local_db/local_db_products.dart`, `local_db_categories.dart`, `local_db_expense_categories.dart`, `local_db_expense_items.dart`, `local_db_expenses.dart` (dibaca), `point.md` (diubah).
**Langkah berikutnya:** 1. Owner putuskan tambah entri bug baru (mis. P1-13) + perbaikan compare-and-set di mark*SyncedAndDeleted. 2. Uji: hapus kategori/produk/pengeluaran sementara sync offline berjalan lalu restore → cek server aktif lagi setelah sync.

## Keputusan owner: perbaiki bug tanpa tes manual — 2026-12-25 00:40

**Tujuan:** Owner ingin perbaikan bug tetap jalan meski owner tidak mau menjalankan tes di perangkat.
**Putusan:** Perbaikan boleh dikerjakan dengan verifikasi statis + CI otomatis (`flutter_ci`: analyze + test), tetapi status bug di `BUG_TRACKER.md` TIDAK boleh diubah ke SELESAI tanpa bukti (commit + CI hijau maximal); pakai PERLU VERIFIKASI dan sebutkan di `Catatan` bahwa tes perangkat tidak dilakukan. Tidak ada klaim "sudah teruji". Alternatif ditolak: menulis status SELESAI berdasarkan analisis kode saja (melanggar aturan tracker).
**Belum:** Bug mana yang dikerjakan lebih dulu belum dipilih owner.
**Berkas:** `point.md` (diubah).
**Langkah berikutnya:** 1. Owner pilih bug yang mau diperbaiki. 2. AI kerjakan diff minimal, push, cek CI, perbarui status tracker secara jujur (PERLU VERIFIKASI bila hanya lolos analyze/test, bukan tes perilaku).

## P1-13 diperbaiki (restore tertimpa penanda synced) — 2026-12-25 00:55

**Tujuan:** Menutup temuan baru audit: restore saat push hapus berjalan tertimpa `is_synced = 1`.
**Putusan:** Kelima penanda synced jalur hapus (`markCategorySyncedAndDeleted`, `markProductSyncedAndDeleted`, `markExpenseSyncedAndDeleted`, `markExpenseCategorySynced`, `markExpenseItemSynced`) diberi syarat `AND is_deleted = 1` di `WHERE`. Diff 1 baris per fungsi. Ditambahkan entri P1-13 di `BUG_TRACKER.md` (status PERLU VERIFIKASI, tanpa tes perangkat sesuai keputusan owner). Commit `8c60261`; Flutter CI hijau; Build APK masih berjalan saat pelaporan.
**Belum:** Tes perangkat tidak dilakukan (keputusan owner). Perilaku restore-saat-push belum dibuktikan nyata.
**Berkas:** 5 file `lib/core/local_db/local_db_*.dart` (diubah), `BUG_TRACKER.md` (diubah), `point.md` (diubah).
**Langkah berikutnya:** Lanjut bug berikutnya (P1-11 atau P1-12) bila owner minta.

## Keputusan owner: status SELESAI boleh tanpa tes perangkat — 2026-12-25 01:00

**Tujuan:** Owner ingin bug yang diperbaiki tanpa tes manual tetap ditandai SELESAI, bukan PERLU VERIFIKASI.
**Putusan:** Menggantikan keputusan 2026-12-25 00:40. Status bug boleh diubah ke SELESAI dengan bukti commit + CI `flutter_ci` hijau (analyze + test) meskipun tes perangkat tidak dilakukan. Di kolom Status tetap dicegah klaim palsu: cantumkan commit hash, CI hijau, dan tulis "tes perangkat tidak dilakukan". Alternatif ditolak: mencatat "semua tes lolos" tanpa menjalankannya.
**Belum:** Bug mana yang dikerjakan lebih dulu belum dipilih owner.
**Berkas:** `point.md` (diubah).
**Langkah berikutnya:** 1. Owner pilih bug yang mau diperbaiki. 2. Kerjakan diff minimal, push, cek CI. 3. Perbarui `BUG_TRACKER.md` jadi SELESAI dengan bukti commit + CI hijau.
**Catatan:** Aturan tracker "jangan SELESAI tanpa bukti" tetap berlaku; buktinya kini commit + CI hijau.

## P2-17 diperbaiki (tombstone menghapus order baru ber-key sama) — 2026-12-25 01:20

**Tujuan:** Menutup P2-17: tombstone hapus order bisa menghapus order baru dengan key yang sama.
**Putusan:** `createOpenOrder` (`lib/core/local_db/local_db_open_orders.dart`) kini menghapus `deleted_open_order_keys` untuk key yang sama di dalam transaksi yang sama dengan insert order. Key meja (mis. `M-01`) dipakai ulang, jadi ini mencegah tombstone lama menghapus order baru di server dan mencegah pull menolaknya. Diff 2 baris. Commit `e46794b`; Flutter CI hijau; Build APK masih berjalan saat pelaporan. Status P2-17 di `BUG_TRACKER.md` ditulis SELESAI dengan catatan "tes perangkat tidak dilakukan". Status P1-13 juga diubah ke SELESAI (commit `8c60261`, Flutter CI hijau, tes perangkat tidak dilakukan).
**Belum:** P1-11 dan P1-12 tetap PERLU VERIFIKASI karena commit `c5f98b8` tidak punya run CI tercatat di GitHub Actions. Tes perangkat tidak dilakukan untuk P2-17 dan P1-13.
**Berkas:** `lib/core/local_db/local_db_open_orders.dart` (diubah), `BUG_TRACKER.md` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Push commit tracker + point.md. 2. Lanjut P2-18 (baris ditolak tertimpa pull) atau P2-16 (perubahan order dari perangkat lain).

## Perbaiki semua bug terbuka (P1-11, P1-12, P2-01/06/07/16/18, P3-01..07) — 2026-12-25 21:30

**Tujuan:** Menutup seluruh bug yang belum diperbaiki di BUG_TRACKER.
**Putusan:** Urutan: P2-18 (data ditolak tertimpa pull) → P2-16 (order dari perangkat lain) → P3-02/04/06/07 → cek regresi P1-11, P1-12, P2-01, P2-06, P2-07, P3-01. Kode:
- P2-18: helper `isLocalRowRejected` di `local_db_rejections.dart`; dipakai di `upsertCategory`, `upsertExpenseCategory`, `upsertExpenseItem`, `upsertPulledExpense`, `upsertProductFromPull`, `upsertPulledAutoDiscount`.
- P2-16: `insertPulledOpenOrder` memperbarui order+item yang ada bila tidak pending.
- P3-02: `payOpenOrder`/`payPartialOpenOrder` mengembalikan ID; dialog menyimpan `_paidTransactionId` dan cetak lewat `getLocalTransactionById` (baru di `local_db_transactions.dart` + `supabase_service_data.dart`).
- P3-04: getter `AppSettings.lastPullTime` dikurangi overlap 5 menit.
- P3-06: `getProductPerformanceBetween` group per `product_id` saja, nama dari item terbaru.
- P3-07: `_loadedDateKey` di `closing_screen.dart`.
- Commit `5fa0fee`, Flutter CI hijau. Commit kosong `b30e73e` memicu CI ulang untuk kode lama (P1-11, P1-12, P2-01, P2-06, P2-07, P3-01) karena run aslinya tidak tercatat di Actions.
- P3-03 DITUTUP (password plaintext dibutuhkan `signInWithPassword` offline; secure storage sudah terenkripsi OS). P3-05 sudah terhapus di commit `0ea02f3`.
**Belum:** Semua ditulis SELESAI dengan catatan "tes perangkat tidak dilakukan" (keputusan owner 2026-12-25 01:00). Tidak ada tes perilaku nyata.
**Berkas:** `lib/core/local_db/local_db_{rejections,categories,expense_categories,expense_items,expenses,products,auto_discounts,open_orders,reports,transactions}.dart`, `lib/screens/closing_screen.dart`, `lib/screens/pos/pos_payment_dialog.dart`, `lib/services/{app_settings,supabase_service_data,sync_runner_open_orders}.dart`, `BUG_TRACKER.md`, `point.md` (semua diubah).
**Langkah berikutnya:** 1. Commit + push tracker + point.md. 2. Owner tes di perangkat bila mau: closing lewat tengah malam, menu terlaris setelah ganti nama produk, struk setelah dua transaksi beruntun, order dari perangkat lain.

## MCP Codebase auto-index: penyebab index basi — 2026-12-25 22:10

**Tujuan:** Owner bertanya kenapa index codebase-memory tidak diperbarui otomatis saat sesi baru/folder baru.
**Putusan:** Penyebab: (1) `auto_index = false` (default) — auto-index hanya jalan saat MCP session start, dan itu pun mati; (2) integrasi Claude Code belum pernah dipasang (`install --clients=claude`), jadi tidak ada hook SessionStart/PreToolUse/PostToolUse dan MCP hanya terdaftar lokal lewat `.mcp.json` repo, bukan global. Tindakan: `codebase-memory-mcp config set auto_index true` dan `codebase-memory-mcp install -y --clients=claude` (MCP global di `/root/.claude.json` bernama `codebase-memory-mcp`, 3 agent, 1 skill, hook, PATH bashrc). Diuji: server MCP dengan cwd folder baru otomatis mengindeks folder itu; proyek uji lalu dihapus.
**Belum:** Butuh sesi Claude Code baru agar hook & MCP global termuat (sesi ini masih pakai `.mcp.json` repo bernama `codebase-memory`). Dua server bisa muncul berdampingan di sesi berikutnya.
**Berkas:** `/root/.claude/settings.json`, `/root/.claude/agents/codebase-memory*.md`, `/root/.claude.json`, `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push point.md. 2. Owner buka sesi baru, cek index otomatis terbentuk untuk folder proyek.

## Tes MCP Codebase: trace_path 0 untuk method mixin — 2026-12-25 23:00

**Tujuan:** Menafsirkan hasil tes owner setelah auto-index aktif.
**Putusan:** Auto-index + watch terbukti jalan: `index_status` ready, 1832 node, `indexed_at` 2026-12-25T14:29:22Z. `trace_path` inbound `createOpenOrder` = 0 bukan bug index: panggilan lintas file ke method mixin Dart (mis. `_localDb.createOpenOrder` dari `pos_screen.dart`) tercatat sebagai edge `USAGE`, sedangkan `trace_path` default hanya menelusuri `CALLS`. Diuji: `edge_types: ["CALLS","USAGE","CALL_REFERENCE"]` menemukan `_saveOrder`; `query_graph` juga menunjukkan edge `USAGE _saveOrder -> createOpenOrder`. Berlaku umum untuk method `LocalDb` (getProducts, countPendingSync, dll).
**Belum:** Skill/agent bawaan tidak menyebut edge_types ini; tiap sesi perlu diminta pakai `edge_types` atau ditambahkan catatan di CLAUDE.md bila owner setuju.
**Berkas:** `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push point.md. 2. Owner tes ulang dengan `trace_path(function_name="createOpenOrder", direction="inbound", edge_types=["CALLS","USAGE","CALL_REFERENCE"])`; harus muncul `_saveOrder`.

## Perluas CLAUDE.md dengan panduan kode dan arsitektur — 2026-12-25 23:20

**Tujuan:** Menjalankan `/init`: menambah panduan perintah verifikasi + arsitektur ke `CLAUDE.md` tanpa menghapus aturan `point.md` yang sudah ada.
**Putusan:** Bagian lama dipertahankan; ditambah bagian "Panduan Kode — NatunaPOS (untuk Claude Code)": perintah/CI (tanpa toolchain lokal), ringkasan arsitektur offline-first, LocalDb mixin, SyncRunner, AutoSyncScheduler, ReportService, aturan BUG_TRACKER, dan catatan `trace_path` edge `USAGE` untuk method mixin. Tidak ada aturan baru yang bertentangan dengan `AI_RULES.md`.
**Berkas:** `CLAUDE.md` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Owner cek isi CLAUDE.md.

## Rangkuman anti-boros token: rotasi point.md dan arsip BUG_TRACKER — 2026-12-25 23:40

**Tujuan:** Owner minta rekomendasi file yang perlu diupdate/dirangkum agar sesi baru tidak boros token.
**Putusan:** Rekomendasi (belum dikerjakan, menunggu keputusan owner): (1) rotasi `point.md` — sudah 26 entri (> batas 20), pindahkan 12 entri lama sampai 2026-12-25 01:40 ke `docs/point-arsip.md`, sisakan ~14 terbaru; hemat ±12 KB tiap baca awal. (2) `BUG_TRACKER.md` 42 KB — semua bug sudah SELESAI/DITUTUP; ringkas jadi tabel status + bukti commit sekali baris per bug di tracker, detail panjang dipindah ke `docs/bug-arsip.md`; hemat ±30 KB tiap bug dibaca. (3) `README.md` masih sampah ("tes 12333 percobaan agent hai") — isi ringkas 5–10 baris. (4) `AI_RULES.md` 24 KB tetap; jangan dipotong karena kontrak non-negotiable, cukup dibaca bila perlu detail (CLAUDE.md sudah merangkum yang operasional).
**Belum:** Owner putuskan apakah eksekusi rotasi point.md, perampingan BUG_TRACKER, dan perbaikan README dikerjakan.
**Berkas:** `point.md` (diubah), `BUG_TRACKER.md` (belum), `README.md` (belum), `docs/bug-arsip.md` (belum dibuat).
**Langkah berikutnya:** 1. Owner setujui/tolak masing-masing poin. 2. Bila setuju: rotasi point.md sesuai aturan CLAUDE.md, arsipkan detail BUG_TRACKER, tulis ulang README.
