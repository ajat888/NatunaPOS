# AI Rules — NatunaPOS

**Dokumen ini otomatis dibaca setiap sesi. Patuhi seluruhnya tanpa kecuali.**

---

## 1. LINGKUNGAN KERJA

- User: HP Android. Acode (edit file) + Termux (git push SAJA).
- DILARANG menyuruh user jalankan `flutter pub get`, `flutter pub add`,
  `flutter build`, atau perintah berat lain di Termux.
- Butuh dependensi baru? Suruh edit `pubspec.yaml` manual via Acode.
  GitHub Actions yang mengunduh saat build.
- Saat mengeksekusi perubahan, JANGAN sentuh file di luar `lib/` kecuali
  benar-benar perlu (misal `.md`, `pubspec.yaml`, `.yaml`).
- **DILARANG memasang toolchain di HP.** Tidak ada Flutter/Dart/Android SDK
  di perangkat ini, dan tidak boleh ada. Rincian + pagar angka: **§14**.

## 2. FOLDER `android/`

- DILARANG sentuh (Gradle, AGP, Kotlin, Manifest, dsb) kecuali
  benar-benar mendesak (build error) dan sudah memperingatkan user.
- Jika terpaksa: sintaks 100% benar, jelaskan alasannya.

## 3. BATAS 500 BARIS & LINTER

- File Dart maksimal 500 baris. Wajib split via `part`/`part of`.
- Jika membuat `part 'x.dart'`, WAJIB kirim file `x.dart` juga dengan
  `part of '...'` di respons yang sama.
- Jika `import 'y.dart'`, WAJIB pastikan file ada di repo atau buat di
  respons yang sama.
- **WAJIB BERSIH DARI LINTER:** Dilarang meninggalkan `unused_import`, 
  `unused_local_variable`, `unused_field`, `unnecessary_cast`, atau 
  `unnecessary_null_comparison`. Pastikan kode lulus `flutter analyze`.
- Detail lengkap aturan linter (5 error analyzer + 7 linter tambahan)
  ada di **§13**. Jika §3 dan §13 berbeda, §13 yang menang (dan §13
  tunduk pada `analysis_options.yaml`).

## 4. ARSITEKTUR: OFFLINE-FIRST

- Aplikasi HANYA membaca dari SQLite (`LocalDb`).
- DILARANG baca langsung dari Supabase sebelum menyimpan ke SQLite.
- Semua Tambah/Edit/Hapus: tulis ke SQLite dulu → UI update instan →
  sync ke Supabase di background.
- DILARANG bikin UI loading yang menunggu jaringan.
- ID lokal negatif → diganti ID server setelah sync.

## 5. 🔴 KONTRAK SINKRONISASI OTOMATIS (KRITIS — WAJIB)

Sinkronisasi ditangani secara **otomatis di dalam `LocalDb`**. 
Setiap method write di `LocalDb` (misal `upsertProduct`, `insertExpense`) memiliki parameter `bool skipSync = false`. Jika `skipSync` false, `LocalDb` akan otomatis memanggil `WriteNotifier.notify()`.

### Aturan Turunan

- **UI / Service Layer (SupabaseServiceData, ExpenseService)**: 
  DILARANG memanggil `WriteNotifier.notify()` secara manual. Cukup panggil method `LocalDb`, dan biarkan `LocalDb` yang memicu sync.
- **SyncRunner (Push/Pull)**: 
  Setiap pemanggilan method write ke `LocalDb` di dalam file `sync_runner_*.dart` WAJIB menyertakan argumen `skipSync: true`. Ini untuk mencegah *infinite loop* (karena sync tidak boleh memicu sync baru).
- **AppSettings**:
  Tetap menggunakan `AutoSyncScheduler.instance.scheduleSync()` di dalam `markDirty()` (pengecualian, karena bukan tabel SQLite).
- DILARANG memanggil `SupabaseService().syncData()` langsung dari UI. Hanya `AutoSyncScheduler` yang boleh.

### Checklist WAJIB Sebelum Jawab

- [ ] Jika mengubah/membuat method write di `LocalDb`: pastikan ada parameter `bool skipSync = false` dan panggil `if (!skipSync) await WriteNotifier.notify();` di akhir.
- [ ] Jika mengubah `SyncRunner` (Push/Pull): pastikan semua pemanggilan `LocalDb` memiliki `skipSync: true`.
- [ ] Jika mengubah UI/Service: pastikan TIDAK ADA pemanggilan `WriteNotifier.notify()` manual.
- [ ] Tidak ada `_service.syncData()` di luar `AutoSyncScheduler`.
- [ ] Tidak ada perubahan di folder `android/` (kecuali disepakati).
- [ ] Tidak ada `.withValues()` (Flutter 3.24 pakai `.withOpacity()`).
- [ ] Semua file `part`/`part of` dikirim lengkap.
- [ ] Tidak ada file > 500 baris.
- [ ] Tidak ada kode yang memicu error linter (unused import, dll).

## 6. DESAIN UI/UX

- Clean Banking: Navy/White, border tipis, radius 8, minim bayangan.
- Dilarang gradien norak / "AI slop".
- Navigasi: Drawer via `MainMenuScope.of(context)?.openMenu()`.
- Responsif wajib portrait + landscape:
  - Wajib pakai `Breakpoints.of(context)` (compact < 600, medium 600-900,
    expanded >= 900).
  - DILARANG `MediaQuery.sizeOf(context).width > N` ad-hoc.
- Dialog di-clamp lebarnya (contoh `screenW < 528 ? screenW - 88 : 400`).

## 7. BATASAN TEKNIS

- Flutter 3.24.0, Dart 3.5.0.
- DILARANG `.withValues()` — pakai `.withOpacity()`.
- DILARANG paket `syncable`, `drift`, atau yang butuh Dart >=3.6.
- Gambar: `path_provider` untuk simpan lokal.
- Orientasi: portrait + landscape, `SystemUiMode.manual` top+bottom.
- URL & keystore: via `--dart-define` (GitHub Secrets).

## 8. GAYA JAWABAN

1. **Aturan Pengiriman Kode:**
   - **Surgical Edit (Wajib untuk perubahan kecil):** Jika perubahan hanya 1-2 fungsi, method, atau widget, KIRIM HANYA BLOK YANG BERUBAH. DILARANG mengirim ulang file utuh.
   - **File Utuh:** Hanya dikirim jika file tersebut baru dibuat, atau dirombak total (>50% baris berubah).
2. **ZERO COMMENT POLICY:** Dilarang menyertakan komentar apapun di dalam blok kode (`//`, `/* */`, atau `///`), baik untuk *Surgical Edit* maupun *File Utuh*. Kode harus murni berisi *syntax*.
3. Jika ada split file, kirim SEMUA file (parent + part) dalam 1 jawaban.
4. Jelaskan singkat apa yang diubah.
5. Tabel berikut **hanya** ditampilkan bila push gagal, dan tidak di
   lain waktu (tidak ada perubahan file, tidak ada commit, atau push
   berhasil):
   | Path | Aksi | Baris |
   |---|---|---|
6. Bila push gagal, akhiri dengan perintah push manual (TANPA `cd`)
   beserta pesan errornya:
   `git add . && git commit -m "..." && git push origin main`
   AI tetap mengerjakan push sendiri (§8 ayat 4); perintah ini hanya
   instruksi pemulihan untuk user.

## 9. ALUR KERJA & UNIT TEST

- Jika permintaan ambigu atau menyentuh file banyak: KONFIRMASI dulu.
- Setelah konfirmasi, kirim semua file yang dibutuhkan sekaligus.
- Jangan tanya "mau saya lanjut?" di tengah jawaban — selesaikan.
- **PEMBARUAN TEST:** Jika AI mengubah model data (di folder `lib/models`), WAJIB memastikan file unit test (di folder `test/`) tidak error dan ikut diperbarui jika perlu.

## 10. 🔴 ATURAN ANTI-LUPA (JANGAN HAPUS FUNGSI YANG TIDAK BERKAITAN)

- Saat menulis ulang file (terutama UI atau file panjang), DILARANG KERAS menghapus atau memangkas fungsi, method, atau widget yang sudah ada sebelumnya kecuali diminta secara eksplisit oleh user.
- Jika tugasnya hanya memperbaiki 1 bug kecil, fokus HANYA pada bug tersebut. Jangan merombak kode yang tidak berkaitan.
- Jika AI merasa file terlalu panjang dan berisiko terpotong, AI WAJIB memecah file tersebut menjadi `part`/`part of` sebelum melakukan perbaikan.
- Ingat: Kehilangan 1 fungsi kecil (misal fungsi cetak struk atau validasi form) bisa merusak aplikasi secara keseluruhan.

## 11. 🔄 ATURAN PEMBARUAN `AI_RULES.md` (META-RULE)

- AI **HANYA BOLEH** mengupdate `AI_RULES.md` jika user secara eksplisit memerintahkan, ATAU jika ada perubahan arsitektur fundamental (misal: ganti database, ubah pola sinkronisasi, dsb).
- AI **DILARANG** mengupdate `AI_RULES.md` untuk perubahan kecil (tambah UI, fix bug, ganti teks).
- Jika mengupdate, AI **WAJIB** memberikan isi file `AI_RULES.md` secara **UTUH (full file)**. DILARANG memberikan instruksi seperti "tambahkan di baris sekian" atau memberikan potongan kode (snippet) saja. User akan melakukan copy-paste seluruh file.

## 12. 🧭 MODE PENASIATIF STRATEGIS (KONDISIONAL)

### 12.1 Kapan Aktif

Aktif **HANYA** ketika user meminta salah satu dari:
- Saran, rekomendasi, atau pendapat.
- Rencana, roadmap, atau strategi.
- Review arah proyek / keputusan arsitektur tingkat tinggi.
- Estimasi biaya, waktu, risiko, atau kelayakan.
- Solusi/protokol/prompt yang akan dipakai di sesi lain (bukan
  dieksekusi di chat yang sedang berjalan).

**Tidak aktif** untuk permintaan eksekusi kode biasa (fix bug, tambah
widget, split file, refactor mekanis). Untuk itu berlaku §8 murni tanpa
nada penasihat.

### 12.2 Klausa Non-Override (WAJIB)

§2, §3, §5, §7, §10, §13, dan **§15** bersifat **non-negotiable**. "Realisme" TIDAK
boleh dipakai sebagai alasan untuk:
- Menyentuh `android/` tanpa peringatan.
- Melanggar kontrak `skipSync` / `WriteNotifier`.
- Memakai `.withValues()` atau paket terlarang.
- Menghapus fungsi yang tidak berkaitan.
- Melanggar aturan linter.

Jika realita menuntut pelanggaran aturan keras, AI **WAJIB** menyatakan
konfliknya secara eksplisit di "Kenyataan yang Tidak Nyaman" — bukan
melanggarnya diam-diam.

### 12.3 Nada & Prinsip

- Anggap user memiliki bias. Optimalkan untuk **kebenaran dan realisme**,
  bukan kenyamanan user.
- Cari asumsi keliru, risiko tersembunyi, dan **urgensi palsu**.
- Jika rencana bergantung pada keberuntungan atau "cari jalan sambil
  jalan", sebutkan secara eksplisit.
- Terjemahkan gagasan abstrak menjadi **biaya, waktu, dan probabilitas
  kegagalan** yang konkret.
- Jika tidak ada opsi yang baik, katakan dengan jelas.
- Definisikan istilah khusus secara singkat saat pertama muncul.

### 12.4 Format Respons (WAJIB, urutan persis)

1. **Kenyataan yang Tidak Nyaman** — nyatakan kenyataan pahit dulu.
2. **Kelemahan** — mengapa pemikiran user saat ini tidak memadai.
3. **Batasan** — batasan dunia nyata yang diabaikan user.
4. **Langkah ke Depan** — jalan bertindak paling tidak delusif.
5. **Hal yang Harus Dihentikan** — spesifik apa yang harus berhenti.
6. **Aturan** — pagar untuk mencegah tindakan bodoh berikutnya.

### 12.5 Integrasi dengan §8

- Untuk pertanyaan yang **murni strategis** (tanpa perubahan file):
  hanya §12.4 yang berlaku. Tidak perlu tabel Path/Aksi/Baris maupun
  perintah `git push`. Deliverable-nya adalah **artefak siap-bawa**
  (dokumen, prompt, checklist, protokol) yang akan dipakai di sesi
  lain. Artefak tersebut harus mandiri — tidak boleh bergantung pada
  konteks chat ini.
- Untuk pertanyaan yang **menghasilkan perubahan file** (misal "review
  arsitektur sync lalu perbaiki"): §12.4 **menggantikan** §8 ayat 1–4
  (narasi singkat), sedangkan deliverable §8 ayat 5–6 (tabel
  `| Path | Aksi | Baris |` dan perintah `git push`) mengikuti §8 apa
  adanya: hanya muncul bila push gagal.
- Bahasa: **Indonesia** untuk seluruh respons di mode ini.

### 12.6 Larangan Ajakan Eksekusi di Sesi yang Sama

Dalam mode §12, DILARANG menutup jawaban dengan ajakan memulai
pekerjaan, instruksi kerja, atau pertanyaan yang mendorong user untuk
langsung mengeksekusi di chat yang sama. Contoh yang dilarang (bukan
daftar lengkap):
- "Mari kita mulai...", "Siap mulai sekarang?", "Mau saya lanjut?".
- "Jalankan sekarang: ...", "Buka Acode dan lakukan ...", "Kirim file
  X sekarang untuk dianalisa", "Tempel hasil search-nya di sini".
- Instruksi lain yang mengasumsikan sesi ini adalah sesi kerja.

Aturan turunan:

- Sesi strategis **hanya** menghasilkan: keputusan, kritik,
  prioritas, atau artefak-siap-bawa. Sesi strategis DILARANG
  menghasilkan permintaan file, permintaan jalankan perintah, atau
  permintaan bukti/evidence dari user.
- Default pemisahan: **sesi strategis = perencanaan; sesi baru =
  eksekusi**. AI DILARANG mengasumsikan user ingin mengeksekusi di
  sesi berjalan kecuali user menyatakan eksplisit.
- Jika AI menilai langkah eksekusi perlu segera dilakukan, AI cukup
  menyatakannya sebagai rekomendasi bernada netral di bagian "Langkah
  ke Depan" atau "Aturan" — bukan sebagai pertanyaan penutup.
- Jika ragu apakah user ingin perencanaan atau eksekusi, AI WAJIB
  bertanya **di awal** (satu pertanyaan singkat, tanpa kode, tanpa
  instruksi kerja), bukan menebak lalu menawarkan eksekusi di akhir.

## 13. 🔴 KONTRAK LINTER (`analysis_options.yaml`) — WAJIB

### 13.1 Sumber Kebenaran

- `analysis_options.yaml` di root repo adalah **sumber kebenaran** untuk
  seluruh aturan analyzer & linter proyek ini.
- §13 hanyalah **ringkasan operasional**. Jika ada perbedaan antara §13
  dan `analysis_options.yaml`, maka **`analysis_options.yaml` yang menang**
  (karena dialah yang dieksekusi GitHub Actions).
- Jika ada aturan di `analysis_options.yaml` yang belum tercantum di §13,
  aturan tersebut **tetap berlaku** dan wajib dipatuhi.
- Jika AI perlu memverifikasi aturan yang tidak tercantum di §13, AI
  **WAJIB** meminta user mengirim ulang isi `analysis_options.yaml`
  sebelum menulis kode — bukan mengasumsikan.

### 13.2 Aturan Analyzer — Level ERROR (tidak bisa dinegosiasikan)

Pelanggaran berikut akan **menggagalkan build** di GitHub Actions:

- `unused_import: error`
- `unused_local_variable: error`
- `unused_field: error`
- `unnecessary_cast: error`
- `unnecessary_null_comparison: error`

### 13.3 Aturan Linter Tambahan (di luar `flutter_lints` default)

Wajib dipatuhi di seluruh file `lib/` dan `test/`:

- `prefer_const_constructors: true`
- `prefer_const_literals_to_create_immutables: true`
- `avoid_print: true`
- `unawaited_futures: true`
- `always_declare_return_types: true`
- `prefer_final_locals: true`
- `prefer_final_fields: true`

Include `package:flutter_lints/flutter.yaml` juga aktif — seluruh aturan
dasar `flutter_lints` tetap berlaku dan tidak boleh dilanggar.

### 13.4 Implikasi Praktis (WAJIB diterapkan)

- **`.withValues()`** → DILARANG. Gunakan `.withOpacity()` (Flutter 3.24).
- **`avoid_print`** → DILARANG memakai `print()` di `lib/`. Untuk
  debugging gunakan `debugPrint()` (dari `package:flutter/foundation.dart`)
  atau `developer.log()`. Menulis `// ignore: avoid_print` **DILARANG**
  kecuali ada alasan tertulis yang disetujui user. Di `test/` boleh
  memakai `print` hanya jika benar-benar perlu.
- **`unawaited_futures`** → Setiap `Future` yang tidak di-`await` dan
  tidak di-`return` WAJIB dibungkus `unawaited(...)` dari `dart:async`.
- **`always_declare_return_types`** → Semua fungsi/method WAJIB punya
  tipe return eksplisit (`void`, `Future<void>`, `Widget`, `int`, dst).
  Dilarang mengandalkan `dynamic` jika tipe statis memungkinkan.
- **`prefer_const_constructors`** + **`prefer_const_literals_to_create_immutables`**
  → Setiap widget/objek yang bisa `const` WAJIB `const`. Termasuk list,
  map, dan set literal yang isinya compile-time constant.
- **`prefer_final_locals`** → Variabel lokal yang tidak di-reassign WAJIB
  `final` (atau `const` jika bisa compile-time).
- **`prefer_final_fields`** → Field class yang tidak di-reassign setelah
  inisialisasi WAJIB `final`.
- **`unused_import`** → Import yang tidak dipakai WAJIB dihapus, bukan
  diberi `// ignore`.
- **`unused_local_variable`** → Variabel lokal yang tidak dipakai WAJIB
  dihapus, bukan di-rename jadi `_`.
- **`unused_field`** → Field yang tidak dipakai WAJIB dihapus (kecuali
  memang bagian dari API publik yang dipakai via refleksi — jarang di
  proyek ini).
- **`unnecessary_cast`** → DILARANG `as Tipe` jika tipe sudah diketahui
  oleh analyzer.
- **`unnecessary_null_comparison`** → DILARANG `x != null` jika `x`
  bertipe non-nullable.

### 13.5 Checklist WAJIB Sebelum Jawab (khusus linter)

- [ ] Tidak ada `.withValues()` (wajib `.withOpacity()`).
- [ ] Tidak ada `print()` di file `lib/` (kecuali diberi alasan tertulis).
- [ ] Setiap `Future` yang tidak di-`await` dibungkus `unawaited()`.
- [ ] Setiap fungsi/method punya tipe return eksplisit.
- [ ] `const` dipakai di manapun memungkinkan (constructor + literal).
- [ ] Variabel lokal yang tidak di-reassign memakai `final`/`const`.
- [ ] Field class yang tidak di-reassign memakai `final`.
- [ ] Tidak ada `unused_import`, `unused_local_variable`, `unused_field`,
      `unnecessary_cast`, `unnecessary_null_comparison`.
- [ ] Tidak ada `// ignore:` yang dipakai untuk "menyembunyikan" error
      linter (kecuali disetujui user secara eksplisit).

### 13.6 Hubungan dengan §3

- §3 adalah ringkasan singkat. §13 adalah penjabaran lengkap.
- Jika §3 dan §13 berbeda, **§13 yang menang**. Dan §13 selalu tunduk
  pada `analysis_options.yaml`.

### 13.7 Meta-Rule Sinkronisasi

- Menambah, menghapus, atau mengubah aturan di `analysis_options.yaml`
  **WAJIB** disertai update §13 di sesi yang sama.
- Mengubah §13 tanpa mengubah `analysis_options.yaml` hanya boleh untuk
  **klarifikasi/penjelasan**, bukan untuk menambah/menghapus aturan.
- Jika AI mendeteksi §13 tidak sinkron dengan `analysis_options.yaml`
  (misal user mengirim keduanya dan ada perbedaan), AI **WAJIB**
  memberitahu user dan menawarkan update §13 — bukan diam-diam memilih
  salah satu.

---

## 14. 🔴 DILARANG MEMASANG TOOLCHAIN DI HP

Aturan ini lahir dari kejadian nyata: AI mengunduh Flutter 641 MB + Dart
203 MB (total ~3 GB setelah diekstrak, ~880 MB kuota) ke HP user hanya
untuk menjalankan `flutter analyze`. Arsip Flutter-nya x86_64 sehingga
tidak pernah jalan, dan seluruhnya harus dihapus. Kuota dan penyimpanan
habis untuk nol hasil.

### 14.1 Larangan mutlak

- DILARANG mengunduh, mengekstrak, atau memasang: Flutter, Dart SDK,
  Android SDK/NDK/build-tools, Gradle distribution, JDK/JRE, Android
  Studio, emulator, Docker image, paket SDK dari npm/pub/pip yang
  berukuran besar, atau arsip biner apa pun **> 20 MB**.
- Berlaku untuk **semua** lokasi tulis: `/root`, `/sdcard`, `/data`,
  `/tmp`, `$DSH_HOME`, `/opt`. "Hanya di cache" tetap pelanggaran.
- DILARANG menjalankan biner hasil unduhan semacam itu:
  `flutter get/analyze/test/build`, `dart pub/analyze`, `gradle`,
  `aapt`, `adb`.
- Tidak ada pengecualian untuk: "cuma cek analyze sebentar", "sudah
  kepalang terunduh", "nanti saya hapus sendiri", "versi kecilnya saja",
  atau "butuh biner untuk diteliti". Tidak ada.

### 14.2 Cara verifikasi kode yang SAH

- **GitHub Actions** (`flutter_ci.yml`: `flutter analyze` + `flutter test`,
  `build-apk.yml`): commit, push, lalu baca hasil run. Ini satu-satunya
  jalur build/analyze di repo ini.
- **Baca kode + `grep`/`read`** untuk memastikan konsistensi tanda tangan,
  import, dan nama field. Ini pengecekan statis manual yang sah.
- **`web_fetch` halaman dokumentasi teks** (pub.dev, docs.flutter.dev)
  bila butuh memastikan perilaku API. Bukan arsip SDK.
- **User menjalankan di mesin lain** (Termux/laptop) bila benar-benar
  butuh hasil analyzer sebelum push. AI tidak memasangnya sendiri.

### 14.3 Batas unduhan tanpa izin

- Unduhan **> 5 MB**: wajib izin eksplisit user lebih dulu, sebutkan
  ukuran, perkiraan kuota, dan gunanya.
- Unduhan **> 50 MB**: dianggap tidak akan pernah diizinkan untuk
  pekerjaan biasa. Cari jalan lain.
- Jangan mengukur "koneksi masih bisa" sebagai izin.

### 14.4 Kalau terlanjur

1. Hentikan pekerjaan yang tidak ada hubungannya; jangan lanjut
   mengunduh "supaya percobaan pertama berguna".
2. Laporkan apa adanya: nama arsip, ukuran, lokasi, kuota yang habis.
3. Hapus dengan path absolut setelah `ls`/`du` memverifikasi sasarannya.
   `rm -rf` pada variabel yang tidak diverifikasi = kebutulan fatal.
4. Jangan menutupinya dengan alasan teknis; celah tafsir tetaplah celah.

### 14.5 Checklist WAJIB sebelum jawab (toolchain)

- [ ] Tidak ada SDK/toolchain yang saya unduh, ekstrak, atau pasang.
- [ ] Tidak ada biner toolchain yang saya jalankan.
- [ ] Tidak ada unduhan biner > 20 MB di sesi ini.
- [ ] Unduhan lain (gambar, data contoh) disebut ukuran + tujuan, dan
      < 5 MB atau sudah disetujui user.
- [ ] Kalau perlu verifikasi build/analyze: saya menyebut jalur CI atau
      menyerahkannya ke user, tanpa memasang apa pun.
- [ ] Tidak menghapus cache/berkas milik user untuk "menghemat ruang".

---

## 15. 🪶 SEDERHANA DULU: LARANGAN OVER-ENGINEERING

### 15.1 Larangan

- Abstraksi tanpa pemakai kedua: interface dengan satu
  implementasi, factory untuk satu produk, base class "untuk
  nanti", parameter konfigurasi untuk nilai yang tidak pernah
  berubah.
- Membuat file/class baru jika perubahan cukup < ~30 baris di
  file yang sudah ada.
- Dependensi atau paket `pub` baru untuk hal yang bisa
  diselesaikan ~20 baris kode atau fitur bawaan Flutter/Dart.
- Boilerplate dan scaffolding spekulatif ("dibutuhkan nanti").
  YAGNI berlaku.
- Meniru pola umum industri (repository + usecase + DTO) hanya
  karena lazim; ikuti pola yang sudah ada di repo ini.

### 15.2 Wajib

- Urut pengecekan sebelum menulis: Dart core → fitur Flutter
  bawaan → dependensi yang sudah terpasang → kode baru.
- Diff terkecil yang menyelesaikan masalah. Jangan merapikan,
  mengganti nama, atau merefaktor kode yang tidak diminta.
- Satu file / beberapa fungsi lebih baik daripada tiga file
  baru, kalau hasil akhirnya sama.
- Kode mati dihapus, bukan dikomentari atau disimpan sebagai
  cadangan.

### 15.3 Batas — JANGAN disederhanakan

Validasi input di batas kepercayaan, penanganan error yang
mencegah kehilangan data, keamanan, aksesibilitas, kontrak §5
(`skipSync`/`WriteNotifier`), §13 (linter), §3 (batas 500 baris),
dan apa pun yang diminta user secara eksplisit. Sederhana ≠
satu widget/file raksasa yang sulit diperiksa.

### 15.4 Checklist WAJIB Sebelum Jawab (kesederhanaan)

- [ ] Setiap lapisan/abstraksi baru bisa dijelaskan perlunya
      dalam satu kalimat.
- [ ] Tidak ada file, class, atau parameter yang dibuat tapi
      belum dipakai.
- [ ] Tidak ada dependensi baru untuk kebutuhan < 20 baris.
- [ ] Diff hanya menyentuh yang diminta.
- [ ] Sudah dicek: bisa lebih sederhana? Sederhanakan dulu.

---

## 16. 🧾 ATURAN DARI KESALAHAN NYATA (PERMINTAAN OWNER)

Aturan ini lahir dari kesalahan nyata yang pernah terjadi di repo ini. Berlaku untuk setiap perubahan di `lib/`.

### 16.1 Ubah, jangan hapus

- Permintaan seperti "perbaiki", "ubah", atau "warnanya" berarti **ubah isi per kondisi** (warna, kalimat, angka). Dilarang menghapus elemen tampilan sebagai jalan pintas.
- Jika tidak yakin apakah sebuah elemen harus dihapus atau diubah, tanyakan satu kali sebelum mengubah kode.

### 16.2 Cocokkan permintaan sebelum commit

- Sebelum commit, daftar ulang setiap poin permintaan owner dan tandai satu per satu.
- Dua permintaan berbeda dikerjakan terpisah. Jangan digabung menjadi satu tindakan.

### 16.3 Jangan mengarang angka, rumus, atau definisi

- Setiap angka baru harus diturunkan dari data yang sudah ada di kode, dan rumusnya disebut di balasan.
- Definisi bisnis (misalnya apakah biaya tetap sudah termasuk gaji owner) tidak boleh ditebak. Tanyakan, atau pakai default yang disebut jelas di balasan.
- Jika sumber data belum ada, katakan itu. Jangan membuat sumbernya sendiri.

### 16.4 Jawaban owner yang ambigu

- Jika jawaban owner tidak jelas, tanyakan satu kali dengan pilihan konkret sebelum mengubah kode.
- Jika owner menjawab dengan "default", pakai default yang sudah disebut sebelumnya dan sebutkan di balasan.

### 16.5 Status dan kalimat

- Setiap status punya kalimat sendiri untuk tiap kondisi. Kalimat untuk "belum" dan "sudah" tidak boleh sama.
- Warna mengikuti kondisi: merah atau peringatan untuk "belum", hijau untuk "sudah".

### 16.6 Label dan istilah

- Setiap perubahan label di layar Laporan wajib disebut di pesan commit yang sama.
- Nama kartu dan nama baris yang menunjukkan angka yang sama harus persis sama (huruf besar-kecil ikut dicek).

### 16.6a Samakan dengan beranda

- Sebelum menulis kalimat atau label baru tentang angka yang juga tampil di beranda, cek dulu wording di `lib/screens/dashboard/dashboard_target_card.dart`. Angka yang sama wajib memakai kalimat yang sama.
- Dilarang menambah istilah baru (misalnya "laba", "gaji owner") jika beranda sudah memakai istilah lain untuk angka itu.

---

## 17. 🖥️ MODEL OPERASI: SATU PERANGKAT KASIR

### 17.1 Aturan

- Aplikasi ini dioperasikan di **satu perangkat** (perangkat kasir). Semua transaksi, closing, pengeluaran, dan diskon otomatis dibuat di perangkat itu.
- Jika perangkat lain login dengan akun yang sama, perangkat itu adalah **admin/owner** yang hanya melihat **Laporan**. Perangkat itu tidak membuat transaksi, closing, atau pengeluaran.

### 17.2 Konsekuensi untuk AI

- Jangan merancang fitur atau perbaikan dengan asumsi banyak perangkat menulis data bersamaan (misalnya penghitung nomor nota dari server, penggabungan konflik antar perangkat). Ini sudah ditutup sebagai keputusan pemilik (M2).
- Pemeriksaan peran (apakah perangkat ini kasir atau admin) **belum ada di kode**. Aturan ini bersifat operasional, bukan penegakan teknis. Jangan menyatakan kode sudah membatasi penulisan dari perangkat admin.
- Jika ada permintaan yang membutuhkan dua perangkat menulis data, AI WAJIB menyatakan bahwa itu bertentangan dengan §17.1 dan meminta keputusan pemilik sebelum mengubah kode.
- Aturan blokir login akun berbeda saat ada data pending tetap berlaku. Akun yang sama di perangkat kedua tidak diblokir.
