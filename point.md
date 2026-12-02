# Catatan Diskusi NatunaPOS

## Revisi layar Laporan: basis target dan label laci — 2026-12-02 21:25

**Tujuan:** laporan mudah dipahami owner awam; hilangkan dua basis target dan label laci yang menyesatkan.
**Putusan:** basis target prorata untuk semua periode (`monthly * days / daysInMonth`, parameter `wholeMonth` dihapus). Label "Uang tunai seharusnya di laci" diganti "Penjualan tunai" (angka tidak berubah). Pilihan yang ditolak: target utuh untuk semua periode (membuat awal bulan selalu tampak gagal); menghitung saldo laci nyata (butuh penanda belanja tunai yang belum ada di data).
**Belum:** saldo laci nyata (tunai masuk dikurangi belanja tunai) belum dikerjakan; perlu penanda belanja tunai di data.
**Berkas:**
- `lib/screens/reports/reports_break_even.dart` (diubah: parameter `wholeMonth` dihapus, target prorata)
- `lib/screens/reports/reports_summary_cards.dart` (diubah: parameter `wholeMonth` dihapus, label dan dialog "Penjualan tunai")
- `lib/screens/reports_screen.dart` (diubah: dua argumen `wholeMonth` dihapus)
- `docs/PELAJARAN.md` (diubah: P15 baris baru, P17, P18)
- `point.md` (dibuat)
**Langkah berikutnya:** (1) commit; (2) push `origin main`; (3) verifikasi di CI (`flutter analyze`, `flutter test`), karena analyzer tidak bisa dijalankan di sesi ini; (4) cek layar Laporan di APK setelah build.
**Catatan:** repo di sesi ini hanya bisa dibaca; push butuh sesi yang di-attach dengan akses push. `lib/screens/reports/reports_summary_cards.dart` sudah 607 baris, melebihi batas 500 baris (AI_RULES §3) sebelum perubahan ini; belum di-split.
