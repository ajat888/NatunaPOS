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

## Perbaikan lint gagal di CI (variabel `gap` tidak dipakai) — 2026-12-02 21:30

**Tujuan:** build CI hijau kembali setelah `flutter analyze` gagal.
**Putusan:** hapus deklarasi `final gap = target - contribution;` di `lib/screens/reports/reports_break_even.dart`. Variabel itu tidak dipakai di mana pun; sudah ada di versi sebelum revisi (5814473), jadi bukan efek langsung revisi, tetapi CI tetap gagal karena `unused_local_variable` (error).
**Belum:** verifikasi hasil CI setelah push ini.
**Berkas:** `lib/screens/reports/reports_break_even.dart` (diubah: satu baris dihapus).
**Langkah berikutnya:** commit, push `origin main`, cek run GitHub Actions `build`.
**Catatan:** bug ini tertangkap CI, jadi tidak perlu entri baru di PELAJARAN.md (AGENTS.md §2 hanya untuk bug yang lolos CI).

## Kartu Target Biaya Tetap digabung jadi satu + rumus estimasi diperbaiki — 2026-12-04 09:30

**Tujuan:** owner awam bisa membaca hasil periode, biaya tetap, dan estimasi dalam satu kartu tanpa mencampur hari dengan bulan; rumus estimasi tidak lagi mengabaikan belanja.
**Putusan:**
- Tiga kartu (Lihat Rincian Uang, Target Biaya Tetap, Target Sisa Bulan Ini) digabung jadi satu kartu "Target Biaya Tetap" dengan tiga bagian: Hasil Periode Ini, Biaya Tetap Hari Ini / Periode Ini, Estimasi Bulan Ini. Rincian uang tetap bisa dibuka-tutup di dalam bagian pertama.
- Banner "Kesimpulan" dihapus. Peringatan (Sisa Uang negatif / pengeluaran > 30%) pindah ke bagian Hasil Periode Ini; kalimat kesimpulan pindah ke bagian Biaya Tetap. (Ditolak: membiarkan banner. Alasan: dua tempat untuk satu kesimpulan.)
- Rumus estimasi: pembagi memakai margin setelah belanja `(grossProfit - totalExpenses) / totalSales`, dengan anggapan belanja naik sebanding dengan uang masuk. (Ditolak: membiarkan rumus lama dengan label "tanpa belanja".)
- Estimasi tidak ditampilkan sebelum 7 hari data; layar menampilkan "Belum cukup data untuk estimasi bulan ini".
- Label sementara "Lebih dari target gaji karyawan & sewa" menggantikan "Lebih (uang milik owner)". Gaji owner belum masuk target. Nominal gaji owner belum diketahui.
**Belum:**
- Gaji owner sebagai target terpisah: menunggu nominal dari owner.
- Rata-rata harian masih menghitung hari berjalan penuh (`avgDaily = totalSales / to.day`), dan "Berdasarkan N hari data" memakai `to.day`. Keputusan: mengecualikan hari berjalan atau tidak.
- Kalimat di beranda (`dashboard_target_card.dart`) belum disesuaikan dengan label sementara baru.
- Saldo laci nyata masih belum dikerjakan (lihat entri di atas).
- Verifikasi `flutter analyze` dan `flutter test` belum dijalankan; hanya lewat CI.
**Berkas:**
- `lib/screens/reports/reports_details_card.dart` (dibuat: rincian uang, dipisah dari summary cards)
- `lib/screens/reports/reports_break_even.dart` (diubah: kartu gabungan tiga bagian)
- `lib/screens/reports/reports_remaining_target.dart` (diubah: tanpa kontainer sendiri, rumus margin setelah belanja, pesan 7 hari)
- `lib/screens/reports/reports_summary_cards.dart` (diubah: hanya dua kartu nilai; banner dan rincian dipindah)
- `lib/screens/reports_screen.dart` (diubah: directive `part` untuk details card; pemanggilan `_ReportsRemainingTarget` dihapus dari level layar)
- `docs/PELAJARAN.md` (diubah: P15 dua baris, P19, P20)
- `point.md` (diubah: entri ini)
**Langkah berikutnya:**
1. Cek hasil CI di GitHub Actions untuk commit kode (`flutter analyze`, `flutter test`, `build`).
2. Jika CI gagal, perbaiki di commit baru dan catat di `docs/PELAJARAN.md` bila bug lolos CI.
3. Tanyakan nominal gaji owner per bulan; lalu pisahkan target gaji owner dan sesuaikan label.
4. Sesuaikan kalimat beranda (`dashboard_target_card.dart`) dengan label baru, sesuai aturan §16.6a.
5. Tanyakan keputusan hari berjalan untuk rata-rata harian.
**Catatan:** `reports_summary_cards.dart` sebelumnya 607 baris (melanggar §3); sekarang 112 baris setelah dipecah. Pengecekan statis (referensi menggantung, batas baris, `withValues`, `print`) lolos, tetapi analyzer tidak bisa dijalankan di sesi ini. Angka "12%" di P19 adalah perkiraan dari perbandingan margin 42,2% dan 37,6%; angka sebenarnya 11–12%.

## Hapus kartu Biaya Tetap dan docs/PELAJARAN.md — 2026-12-05 18:45

**Tujuan:** layar Laporan lebih sederhana untuk owner awam; hapus data usang di `docs/PELAJARAN.md`.
**Putusan:** dihapus kartu Target Biaya Tetap, Hasil Periode Ini (termasuk peringatan "Sisa Uang negatif" dan "pengeluaran > 30%", dibiarkan hilang atas keputusan owner), Biaya Tetap Hari Ini / Periode Ini, dan Estimasi Bulan Ini. Lihat Rincian Uang dipertahankan sebagai kartu sendiri. `docs/PELAJARAN.md` dihapus; referensinya di `AGENTS.md` dan `AI_RULES.md` diubah. Aturan `AI_RULES.md` §16.6 mengganti kewajiban tabel P15 dengan kewajiban menyebut perubahan label di pesan commit. Kalimat beranda (`dashboard_target_card.dart`) dibiarkan.
**Belum:** tidak ada.
**Berkas:**
- `lib/screens/reports_screen.dart` (diubah: import `fixed_cost_settings` dan dua `part` dihapus, pemanggilan kartu diganti `_ReportsDetailsCard`)
- `lib/screens/reports/reports_break_even.dart` (dihapus)
- `lib/screens/reports/reports_remaining_target.dart` (dihapus)
- `docs/PELAJARAN.md` (dihapus; riwayat tetap ada di commit `440e4ed`)
- `AGENTS.md` (diubah: referensi PELAJARAN dihapus, nomor disesuaikan)
- `AI_RULES.md` (diubah: §14.4, §16 pembuka, §16.6 disesuaikan)
- `point.md` (diubah: entri ini)
**Langkah berikutnya:** (1) commit dan push; (2) cek run GitHub Actions (`flutter analyze`, `flutter test`, `build`) untuk commit tersebut; (3) bila ada keputusan baru, tambah entri di bawah.
**Catatan:** entri lama di atas yang menyebut `docs/PELAJARAN.md` tetap dibiarkan sebagai riwayat. File itu sudah tidak ada di repo. Commit pertama dari perubahan kode ini adalah `cb056d6` (sudah di-push); commit untuk perubahan dokumen ini menyusul.

## Lihat Rincian Uang dibuat seperti kartu Menu Terlaris dan Transaksi — 2026-12-05 18:55

**Tujuan:** kartu rincian uang tampil seragam dengan kartu daftar lain di layar Laporan.
**Putusan:** kartu dibungkus Container bergaris dan ExpansionTile dengan padding seperti kartu Transaksi. Judul "Lihat Rincian Uang" tetap, ukuran dan warna mengikuti judul Transaksi. Kotak bergaris di dalam kartu (ALUR UANG) dihapus agar tidak bersarang. Pilihan lain (mempertahankan kotak dalam) ditolak karena menghasilkan dua kotak bertumpuk.
**Belum:** tidak ada.
**Berkas:** `lib/screens/reports/reports_details_card.dart` (diubah), `point.md` (diubah).
**Langkah berikutnya:** cek tampilan di APK setelah build CI; cek run GitHub Actions untuk commit ini.
**Catatan:** perubahan belum diverifikasi dengan `flutter analyze` karena analyzer tidak bisa dijalankan di sesi ini.
