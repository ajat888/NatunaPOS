## Hapus PIN owner di halaman Laporan — 2026-12-07 20:20

**Tujuan:** Halaman Laporan (`lib/screens/reports_screen.dart`) tidak lagi meminta PIN owner saat dibuka.
**Putusan:** Belum ada perubahan kode. Menunggu keputusan user soal fitur Analisis AI (lihat "Belum").
**Belum:** Analisis AI (`api/analyze.py`) memverifikasi PIN di server lewat `verify_pin` (tabel Supabase `owner_pins`). Jika PIN hanya dihapus di Flutter, tombol Analisis AI akan gagal atau tidak bisa dipakai karena `_verifiedPin` tidak ada. Pilihan yang terbuka:
  - A (direkomendasikan): hapus gate di Flutter, hapus juga pengecekan PIN di `api/analyze.py` (login JWT Supabase tetap wajib). Ini menyentuh folder `api/` di luar `lib/`.
  - B: hapus gate di Flutter, dan tombol Analisis AI ikut dihapus.
  - C: hapus gate di Flutter, PIN tetap dicek di server (AI tetap butuh PIN, berarti user masih diminta PIN saat memakai AI).
**Berkas:**
  - `lib/screens/reports_screen.dart` (belum disentuh): gate PIN di `initState` → `_checkPinStatus`, `_showPinDialog`, dan `_verifiedPin`.
  - `lib/screens/reports/reports_pin_gate.dart` (belum disentuh, rencana dihapus beserta `part` di `reports_screen.dart` baris 19).
  - `lib/services/ai_report_service.dart` (belum disentuh): field `'pin': pin` di payload dan parameter `pin`.
  - `api/analyze.py` (belum disentuh): blok validasi PIN baris 258–270 (hanya jika pilihan A/C).
  - `lib/services/pin_service.dart` (belum disentuh): tetap dipakai oleh `lock()` di `supabase_service.dart` baris 165, jadi tidak dihapus.
**Langkah berikutnya:**
  1. User memilih A, B, atau C.
  2. Untuk A atau B: edit `reports_screen.dart` (hapus gate dan `part` pin gate), hapus `reports/reports_pin_gate.dart`, edit `ai_report_service.dart` (hapus `pin`).
  3. Untuk A: edit `api/analyze.py` (hapus pengecekan PIN, tetap cek JWT).
  4. Cek tidak ada `unused_*` lint (§13), tidak ada `.withValues()`, tidak ada `print`.
  5. Commit dan push (AGENTS.md: `git push origin main`).
**Catatan:** Tidak perlu SQL Supabase untuk langkah di atas. `owner_pins` tidak dihapus. Jika nanti ingin membersihkan tabel itu, itu permintaan terpisah.

## Pembaruan: keputusan A dieksekusi — hapus PIN owner di Laporan — 2026-12-08 16:50

**Tujuan:** Halaman Laporan tidak meminta PIN owner lagi; Analisis AI tetap jalan dengan JWT Supabase saja.
**Putusan:** Opsi A (user, 2026-12-08). Gate PIN di Flutter dihapus, dan pengecekan PIN di `api/analyze.py` juga dihapus. Login JWT tetap wajib. Opsi B dan C tidak dipilih.
**Belum:** Kode `PinService` di `lib/services/pin_service.dart` (kecuali `lock()`) menjadi kode mati. Endpoint `api/pin.py` dan tabel `owner_pins` masih ada. Keduanya tidak dihapus karena di luar permintaan. Hapus hanya jika user memintanya.
**Berkas:**
  - `lib/screens/reports/reports_pin_gate.dart` (dihapus)
  - `lib/screens/reports_screen.dart` (diubah): import dan `part` pin gate dihapus; `_pinGateLoading`, `_pinGateError`, `_verifiedPin`, `_checkPinStatus`, `_showPinDialog` dihapus; `initState` langsung `_load()`; blok build gate dihapus; `_openAIAnalysis` tidak lagi memeriksa PIN.
  - `lib/services/ai_report_service.dart` (diubah): parameter `pin` dan field `'pin'` di payload dihapus.
  - `api/analyze.py` (diubah): blok validasi PIN dihapus; import `validate_pin`, `verify_pin` dihapus.
  - `lib/services/pin_service.dart` (belum disentuh, sengaja)
  - `api/_shared.py`, `api/pin.py` (belum disentuh, sengaja)
**Langkah berikutnya:**
  1. Commit dan push ke `main`.
  2. Verifikasi lewat GitHub Actions (`flutter analyze` + `flutter test`). Tidak ada toolchain di sandbox, jadi analyze tidak dijalankan lokal.
  3. Jika user ingin, buat permintaan terpisah untuk menghapus `PinService` dan `api/pin.py`.
**Catatan:** Sebelum commit ini, Analisis AI memerlukan PIN di server. Setelah commit, endpoint `/api/analyze` hanya memerlukan JWT. Jika ada build lama yang masih mengirim `pin`, field itu diabaikan server (tidak error).

## Pembersihan kode PIN yang mati — 2026-12-08 17:05

**Tujuan:** Menghapus sisa kode PIN yang tidak lagi dipakai setelah gate PIN di Laporan dihapus.
**Putusan:** Dikerjakan. Hapus `PinService` seluruhnya (termasuk `lock()`), `api/pin.py`, dan fungsi PIN di `api/_shared.py`. `verify_jwt` tetap. Tabel `owner_pins` di Supabase TIDAK dihapus (itu data, bukan kode; butuh keputusan user).
**Belum:** Tabel Supabase `owner_pins` masih ada. Jika ingin dibuang, perlu perintah SQL terpisah dan konfirmasi user. Di perangkat user, SharedPreferences masih menyimpan kunci lama `natunapos_active_pin` (PIN dalam teks biasa). Tidak ada kode yang membacanya lagi, tetapi data itu tidak terhapus otomatis.
**Berkas:**
  - `lib/services/pin_service.dart` (dihapus)
  - `api/pin.py` (dihapus; rute `/api/pin` hilang)
  - `api/_shared.py` (diubah: hanya `verify_jwt` dan konstanta URL/anon key yang tersisa)
  - `lib/services/supabase_service.dart` (diubah: import dan `PinService.instance.lock()` di `logout` dihapus)
  - `pubspec.yaml` (tidak diubah; `shared_preferences` masih dipakai file lain)
**Langkah berikutnya:**
  1. Cek GitHub Actions (`flutter analyze` + `flutter test`) untuk commit ini.
  2. Jika user ingin tabel `owner_pins` dihapus: minta konfirmasi dulu, lalu buat SQL `DROP TABLE` terpisah.
**Catatan:** Setelah ini, endpoint `/api/pin` tidak ada. Build web atau APK lama yang masih memanggilnya akan gagal (hanya untuk pemanggilan PIN, yang sudah tidak ada di UI).
