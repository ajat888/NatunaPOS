# Aturan Khusus Claude — Catatan Diskusi `point.md`

Aturan ini berlaku **hanya untuk Claude** (Claude Code / Claude di web /
Claude di app). Agen lain tidak terikat aturan ini; padanannya untuk agen
lain adalah `AGENTS.md`. Aturan ini berlaku di setiap percakapan yang
memakai repo NatunaPOS, di mana pun Claude dijalankan, tanpa perlu
diingatkan lagi.

## Tujuan

Percakapan bisa terputus karena limit token/kuota habis. Selama `point.md`
rapi, akun mana pun (akun lain, atau akun yang sama setelah limit reset)
cukup membaca file ini lalu langsung melanjutkan.

## Aturan

1. Simpan inti diskusi di `point.md` pada akar repo. **Satu file, hanya
   ditambah** (append): tambahkan entri baru di bagian bawah. Jangan
   membuat variasi lain seperti `point.md.bak` atau `point2.md`.
   Saat entri `point.md` lebih dari 20, rotasi entri lama ke
   `docs/point-arsip.md` (satu file arsip, append di bagian atas entri
   lama dipertahankan urutannya) dan sisakan ~10–15 entri terbaru.
2. **Sebelum limit token/kuota percakapan habis, lebih cepat lebih baik**,
   tulis `point.md` sampai lengkap; jangan menunggu sampai kehabisan dan
   tidak bisa menulis. Memperbarui `point.md` boleh kapan saja ketika ada
   keputusan besar atau perubahan berkas; langkah ini tidak perlu
   menunggu akhir sesi.
3. `point.md` harus cukup untuk melanjutkan di akun lain **tanpa perlu
   bertanya balik**:
   - **Putusan:** hal yang sudah disepakati (sebutkan juga pilihan yang
     ditolak dan alasannya); kalau belum ada, tulis **Belum** beserta
     pilihan yang masih terbuka.
   - **Berkas:** path lengkap + status (dibuat / diubah / belum dikerjakan).
   - **Langkah berikutnya:** aksi konkret, bukan rencana samar.
   - Tulis di tengah-tengah kalimat tidak apa-apa; setiap poin harus utuh
     dan bisa berdiri sendiri tanpa membaca percakapan sebelumnya.
4. Format entri, yang terbaru di paling bawah. Isi apa yang ada; poin
   kosong dihapus (jangan ditulis "tidak ada"):

   ```markdown
   ## [judul singkat] — 2026-12-01 14:35

   **Tujuan:** apa yang hendak dicapai
   **Putusan:** yang sudah disepakati; alternatif yang ditolak + alasannya
   **Belum:** yang masih terbuka; keputusannya harus bagaimana
   **Berkas:** `lib/screens/...` (diubah), `docs/...` (dibuat), `x` (belum disentuh)
   **Langkah berikutnya:** aksi konkret, ditulis berurutan
   **Catatan:** hal yang bisa menyesatkan bila dibaca ulang di akun lain
   ```

5. Di awal percakapan lanjutan: baca `point.md` dulu sebelum bertanya
   ulang, supaya konteks tidak hilang. `docs/point-arsip.md` hanya dibaca
   bila perlu konteks lama.
6. Kalau giliran berakhir tanpa memperbarui `point.md`, sebutkan alasannya
   secara ringkas di awal balasan ("point.md tidak diperbarui karena …"),
   jangan diam saja.
7. Tidak perlu commit ke git dan tidak dicampur dengan kode. Kalau ada
   perubahan yang belum wajar untuk disimpan (misalnya Claude di web tanpa
   akses tulis file), tulis isi `point.md` di teks balasan chat dengan
   format yang sama supaya bisa disimpan sendiri oleh pengguna.

## Larangan

- Jangan membuat aturan ini berlaku untuk agen selain Claude.
- Jangan menghapus atau memendekkan riwayat diskusi yang masih berguna
  hanya karena ingin rapi — yang dihapus salahnya, bukan yang lama.

---

# Panduan Kode — NatunaPOS (untuk Claude Code)

Aturan kerja lengkap ada di `AI_RULES.md` dan `AGENTS.md` (wajib dibaca sebelum mengubah kode). Bagian ini hanya ringkasan arsitektur dan alur verifikasi.

## Perintah & Verifikasi

- **Tidak ada Flutter/Dart di HP.** `AI_RULES.md` §14. Jangan memasang toolchain. Verifikasi resmi hanya lewat GitHub Actions setelah `git push origin main`:
  - `flutter_ci.yml`: `flutter analyze` + `flutter test` (semua commit kode).
  - `build-apk.yml`: build APK release (dilewati untuk commit `**.md` / `.mcp.json`).
- Cek hasil CI via GitHub API (contoh dengan `python3 -I`): `https://api.github.com/repos/ajat888/NatunaPOS/actions/runs?head_sha=<sha>`.
- Push dikerjakan sendiri ke `origin main`; commit diberikan `Co-Authored-By: Claude Code <noreply@anthropic.com>`.
- Tidak ada perintah tes tunggal khusus; tes ada di `test/*_test.dart` dan dijalankan CI. Setiap perubahan `lib/models` wajib memperbarui `test/`.

## Arsitektur

- **Offline-first, satu perangkat kasir.** UI hanya membaca SQLite (`LocalDb`, `lib/core/local_db.dart`, skema versi 30 + migrasi di `_upgradeDB`). Semua tulis ke SQLite dulu; sync ke Supabase di background. Satu perangkat menulis, perangkat lain hanya laporan (`AI_RULES.md` §17).
- **LocalDb adalah mixin** per tabel (`lib/core/local_db/local_db_*.dart`). Method write punya `bool skipSync = false`; bila false memanggil `WriteNotifier.notify()`. Pemanggil di `sync_runner_*.dart` WAJIB `skipSync: true`.
- **Sync** (`lib/services/sync_runner.dart` + part `sync_runner_*.dart`): `run()` urut push → pull → closing → settings. Push tidak menghentikan pull (P2-06). Push/pull memakai pola compare-and-set snapshot + `client_uuid` untuk idempotensi; penolakan permanen dicatat `sync_rejected`/`rejected_reason` dan tampil di layar Data Ditolak (`local_db_rejections.dart`). Watermark pull global (`AppSettings.lastPullTime`) dan transaksi (`lastTxPullTime`) memakai overlap 5 menit.
- **Sync lifecycle**: `AutoSyncScheduler` (`auto_sync_scheduler.dart`) satu-satunya yang memanggil `SupabaseService.syncData()`; status di `SyncStatusService`; HTTP timeout 15 dtk lewat `_TimeoutHttpClient` di `main.dart`.
- **Supabase**: `SupabaseService` (`lib/services/supabase_service.dart`) adalah `part`/extension di `supabase_service_data.dart`, `supabase_service_auto_discount.dart`. ID lokal negatif diganti ID server setelah sync.
- **Model & hitungan bisnis** ada di `lib/core/*_math.dart` (`auto_discount_math`, `break_even_math`, `fixed_cost_math`, `tax_settings`) — dites unit di `test/`.
- **Laporan & closing**: `ReportService` → query `local_db_reports.dart`; PDF di `closing_pdf_service.dart`; struk di `printer_service.dart` + `printer_receipt.dart` / `printer_closing_receipt.dart`.

## Bug & Catatan

- Daftar bug dan statusnya: `BUG_TRACKER.md` (ringkas); detail lama di `docs/bug-arsip.md`. Status SELESAI butuh bukti commit + CI hijau; bila tes perangkat tidak dilakukan, tulis itu apa adanya.
- `point.md` = log keputusan antar-sesi (aturan di atas). `docs/point-arsip.md` untuk konteks lama.
- **codebase-memory MCP**: panggilan lintas file ke method mixin Dart (`_localDb.foo()`) tercatat edge `USAGE`, bukan `CALLS`; saat memakai `trace_path` untuk method `LocalDb`, sertakan `edge_types: ["CALLS","USAGE","CALL_REFERENCE"]`.
