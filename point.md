# Catatan Diskusi — NatunaPOS

Arsip entri sebelum 2026-12-24 22:05: `docs/point-arsip.md` (rotasi saat entri > 20).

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

## Hemat token: rotasi point.md, arsip BUG_TRACKER, tulis ulang README — 2026-12-25 23:55

**Tujuan:** Mengerjakan 3 rekomendasi hemat token atas persetujuan owner.
**Putusan:** (1) 12 entri tertua `point.md` (13–24 Des, sampai 2026-12-24 22:05) dipindah ke `docs/point-arsip.md` bagian atas; `point.md` kini 15 entri (~17 KB dari 30 KB). (2) Detail lengkap semua bug (penyebab, dampak, berkas, data server) dipindah ke `docs/bug-arsip.md`; `BUG_TRACKER.md` kini tabel ringkas 38 bug + status + commit bukti (~6 KB dari 42 KB). Status tidak diubah. (3) `README.md` ditulis ulang ringkas. CLAUDE.md menyebut `docs/bug-arsip.md`.
**Berkas:** `point.md`, `docs/point-arsip.md`, `BUG_TRACKER.md`, `docs/bug-arsip.md` (dibuat), `README.md`, `CLAUDE.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Hapus `/tmp/entries.txt` (sebenarnya di /tmp, bukan repo).

## [Izin Bluetooth diminta saat akses printer] — 2026-12-25 23:59

**Tujuan:** Izin "Perangkat di sekitar" tidak lagi selalu unchecked tiap update karena aplikasi memang tidak pernah meminta `BLUETOOTH_CONNECT`/`BLUETOOTH_SCAN`.
**Putusan:** `PrinterService.ensureBluetoothPermission()` (permission_handler) meminta `bluetoothConnect` + `bluetoothScan` sebelum daftar printer, connect, dan cetak; singgahan jika sudah granted. `manageExternalStorage` tetap hanya saat cetak PDF. Toggle "Kelola aplikasi jika tidak digunakan" tetap harus dimatikan user (setelan OS).
**Berkas:** `lib/services/printer_service.dart` (diubah).
**Langkah berikutnya:** 1. Push `a922765`. 2. Tunggu CI hijau + APK release baru (v terbaru). 3. Install APK, tekan tes printer → dialog izin di sekitar harus muncul.
**Catatan:** Update manual lewat APK di Realme/Oppo bisa me-reset izin; "Foto dan video" boleh tetap Tidak diizinkan karena Photo Picker tidak butuh izin.

## [Perbaiki UI kartu menu saat memilih] — 2026-12-25 00:05

**Tujuan:** Nama produk 2 baris di kartu menu terpotong/tergeser (foto tablet: "Ayam Geprek Original" dan "Ayam Goreng Lalapan" baris kedua terpotong).
**Putusan:** Penyebab: `SizedBox(height: 36)` tetap untuk teks 2 baris fontSize 13 height 1.3 (butuh ~33.8 px + padding) → overflow di layar berskala teks. Ganti tinggi tetap jadi `MediaQuery.textScalerOf(context).scale(13) * 1.3 * 2 + 2`. Tidak menyentuh skill `design` (shadcn/Tailwind web) — perbaikan langsung Dart.
**Berkas:** `lib/screens/pos/pos_menu_picker.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push `origin main`. 2. Tunggu CI hijau + APK release. 3. Owner cek ulang grid menu di tablet (nama 2 baris tidak terpotong).

## [Padatkan grid menu POS] — 2026-12-25 00:15

**Tujuan:** Grid menu di tablet masih terlalu besar (5 kolom, 2 baris terlihat); owner minta lebih padat (>5 item/baris, >2 baris terlihat).
**Putusan:** `pos_menu_picker.dart`: `maxExtent` 140/170/200 → 110/130/150, `childAspectRatio` 0.68 → 0.80, padding 16 → 12, spacing 12 → 10. Dengan `MaxCrossAxisExtent`, kolom bertambah otomatis sesuai lebar (tablet landscape ~8 kolom). Tinggi nama 2 baris yang mengikuti text scaler tetap.
**Berkas:** `lib/screens/pos/pos_menu_picker.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Tunggu CI + APK release. 3. Owner cek di tablet; bila masih kurang padat, turunkan maxExtent lagi.

## [Perbaiki foto menu hilang setelah grid dipadatkan] — 2026-12-26 11:45

**Tujuan:** Setelah grid dipadatkan, foto produk di kartu menu hampir tidak terlihat (hanya strip tipis) — `childAspectRatio` 0.80 terlalu berdiri untuk ruang teks tetap.
**Putusan:** `pos_menu_picker.dart`: `childAspectRatio` 0.80 → 0.66 (kartu lebih tinggi), padding kartu 10→8, nama produk fontSize 13→12, ikon tambah/hapus 22→20; tinggi nama 2 baris ikut fontSize 12. Lebar/kolom (`maxExtent` 110/130/150) tetap.
**Berkas:** `lib/screens/pos/pos_menu_picker.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Tunggu CI + APK. 3. Owner cek foto menu tampil besar di tablet dan HP.

## [Clamp skala teks kartu menu POS] — 2026-12-26 12:00

**Tujuan:** Menutup temuan review: `lineHeight` nama produk ikut text scaler sehingga Column teks kartu bisa overflow saat font sistem besar.
**Putusan:** GridView dibungkus `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3)` di `pos_menu_picker.dart`. Temuan low kedua (nama terpotong di layar compact, maxLines 2) sengaja tidak diubah — nambah baris mengurangi tinggi foto.
**Berkas:** `lib/screens/pos/pos_menu_picker.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** 1. Commit + push. 2. Tunggu CI + APK. 3. Owner cek kartu tidak overflow saat font sistem diperbesar.
