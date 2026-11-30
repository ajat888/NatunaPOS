# Instruksi Proyek — NatunaPOS

Repo ini punya aturan kerja sendiri. Ikuti, jangan disimpulkan dari kebiasaan umum.

1. Sebelum bekerja, baca `AI_RULES.md` dan `docs/PELAJARAN.md`. Patuhi
   `AI_RULES.md` tanpa kecuali; jika bertentangan, `AI_RULES.md` menang.
2. Saat memperbaiki bug yang tidak tertangkap CI atau tes, tambahkan satu
   entri baru di `docs/PELAJARAN.md` pada commit yang sama. Format: gejala,
   penyebab, pengaman. Jangan mengubah entri lama tanpa alasan.
3. Balas dalam bahasa Indonesia. Tabel `| Path | Aksi | Baris |` dan
   perintah git push hanya ditampilkan bila push **gagal**; saat itu
   sertakan pesan errornya. Tanpa perubahan file, tanpa commit, atau
   push berhasil: tidak usah ditampilkan sama sekali.
4. Push dikerjakan sendiri, bukan diserahkan ke user. Setelah perubahan
   di-commit, jalankan `git push origin main` (remote SSH sudah siap),
   lalu laporkan hasilnya. Jika push gagal, tampilkan perintah push
   untuk dijalankan manual beserta pesan errornya.
5. Jangan memasang atau mengunduh toolchain (Flutter, Dart, Android SDK,
   Gradle, emulator) di HP — tidak untuk `analyze`, `build`, atau
   apa pun. Verifikasi lewat GitHub Actions atau mesin lain.
   Aturan lengkap: `AI_RULES.md` §14.
