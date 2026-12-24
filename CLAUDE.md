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
