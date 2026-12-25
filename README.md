# NatunaPOS

Aplikasi kasir (POS) Flutter offline-first untuk satu perangkat kasir: SQLite lokal sebagai sumber baca/tulis, sinkronisasi background ke Supabase (produk, kategori, transaksi, order terbuka, pengeluaran, closing, diskon otomatis, pengaturan).

- **Aturan kerja agen:** `AI_RULES.md` (wajib), `AGENTS.md` (Codex/agen lain), `CLAUDE.md` (Claude).
- **Status bug:** `BUG_TRACKER.md`; detail arsip di `docs/bug-arsip.md`.
- **Catatan keputusan antar-sesi:** `point.md`; arsip lama di `docs/point-arsip.md`.
- **Verifikasi:** GitHub Actions saja (`flutter analyze` + `flutter test` di `.github/workflows/flutter_ci.yml`; APK di `build-apk.yml`). Tidak ada toolchain Flutter di HP.
- **Web:** mode baca saja (`kIsWeb`), database SQLite via `sqflite_common_ffi_web`.
