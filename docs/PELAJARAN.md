# Pelajaran NatunaPOS

Catatan kesalahan nyata yang sudah pernah terjadi di repo ini, beserta pengamannya.
Tujuannya: kesalahan yang sama tidak terulang.

**Cara pakai:** di awal sesi baru, minta AI membaca file ini
(misal: "baca docs/PELAJARAN.md"). Model tidak mengingat sesi sebelumnya;
file inilah penggantinya.

**Aturan pemeliharaan:** jika kode, label UI, istilah, atau perilaku yang
dicatat di file ini berbeda dengan kenyataan di repo, perbarui file ini di
commit yang sama dengan perubahan kode itu, bukan di commit terpisah
sesudahnya. Bila yang berubah adalah label atau istilah, catat juga di P15.

---

## P1. File Python rusak tidak selalu terlihat

**Gejala:** analisis AI di layar Laporan gagal dengan
`Respons server tidak valid (HTTP 404)`.

**Penyebab:** `api/analyze.py` berisi dua `def _build_prompt` dan satu
f-string `"""` yang tidak ditutup, jadi file itu SyntaxError. Fungsi
`/api/analyze` tidak terbentuk di Vercel; request jatuh ke 404 NOT_FOUND
(halaman HTML), lalu klien gagal `jsonDecode`.

**Pengaman:**

- Setiap habis mengubah `api/*.py`, jalankan `python3 -m py_compile api/*.py`.
- Saat merombak blok prompt yang panjang, jangan menyalin ulang f-string
  besar; jadikan konstanta terpisah supaya batas string tidak bergeser.
- Setelah deploy, uji endpoint aslinya. Deployment "sukses" bukan bukti
  fungsinya ada.

## P2. Bedakan 404 dan 500 sebelum menyimpulkan

**Gejala:** dua bug berbeda terlihat sama di aplikasi.

**Cara cepat:** kirim POST dengan body `{}` ke endpoint, lalu lihat
status + `Content-Type`.

- `404` + `text/plain` = fungsi tidak terdaftar (build/route hilang).
- `500` + `application/json` = fungsi jalan, tapi error di dalamnya.
- `401` + `application/json` = fungsi hidup, autentikasi menolak.

Contoh nyata: `/api/pin` membalas 401 JSON (sehat) sementara
`/api/analyze` membalas 404 text/plain (hilang).

## P3. Pesan error generik memperlambat diagnosis

**Gejala:** layar hanya menampilkan "Respons server tidak valid (HTTP 404)".

**Penyebab:** klien mencoba `jsonDecode` dulu; kalau gagal, status asli
dibuang dan badan respons tidak pernah disimpan.

**Pengaman:** saat menambah pemanggilan HTTP baru, sertakan status code
dan potongan badan respons di pesan error (atau di `debugPrint`), supaya
404/500/401 bisa dibedakan tanpa membuka server.

## P4. Perubahan kecil tetap bisa merusak file besar

**Gejala:** file yang tadinya jalan tiba-tiba gagal build.

**Penyebab:** edit "rapikan istilah" pada prompt AI menyalin blok lebih
dari 130 baris, sehingga fungsi terduplikasi.

**Pengaman:** untuk file > 200 baris, edit blok sekecil mungkin, lalu
periksa jumlah definisi fungsi setelah edit
(misal `grep -c "def _build_prompt" api/analyze.py` harus 1).

## P5. Jangan mengandalkan ingatan sesi

**Gejala:** keputusan dan penyebab bug hilang saat ganti chat.

**Pengaman:** tulis keputusan, gejala, dan langkah verifikasi ke file
repo (seperti `docs/PELAJARAN.md` ini). Chat baru dimulai dari file,
bukan dari ingatan.

## P6. Lingkungan kerja di HP

- Flutter tidak terpasang di proot; `flutter analyze` tidak bisa dijalankan
  lokal. Verifikasi yang bisa dilakukan: `py_compile`, tes Dart manual,
  dan pemeriksaan aturan di `analysis_options.yaml`.
- Identitas git bisa kosong di proot. Push tetap dari Termux
  (sesuai `AI_RULES.md` §1), atau set `user.name`/`user.email` sekali.
- Repo ada di `/sdcard/Documents/NatunaPOS`; jangan mengubah file di luar
  `lib/` dan `api/` tanpa alasan yang dijelaskan.

## P7. `catch` ganda membuat data ditolak diulang selamanya

**Gejala:** indikator sinkronisasi tidak pernah berhenti "menunggu"; jumlah
perubahan belum terkirim tetap > 0 walau jaringan normal; logout selalu
dicegat dialog "Data Belum Tersinkron"; void transaksi tidak sampai ke
server sehingga laporan di perangkat lain masih menghitung penjualan itu.

**Penyebab:** `_pushVoidedTransactions` punya dua `on PostgrestException`
bersarang (sisa commit `2a8607e`). Handler dalam hanya menjalankan
`_rejected++` tanpa menandai baris selesai, sedangkan
`markTransactionRejected` justru ditulis di handler luar yang praktis tidak
mungkin tereksekusi (error sudah ditangkap handler dalam). Baris tetap
`is_synced = 0`, jadi ikut terambil `getUnsyncedVoidedTransactions` di
setiap sync — berulang tanpa akhir.

**Pengaman:**

- Satu blok `try/catch` per operasi push. Jangan menyisakan handler luar
  yang menangani error yang sama; itu membuat perbaikan terlihat ada
  padahal mati.
- Setiap cabang "ditolak permanen" WAJIB memanggil `mark*Rejected` /
  `mark*Synced`, supaya `countPendingSync()` turun dan tombol logout
  tidak terkunci.
- Setelah mengubah `sync_runner_*`, periksa jumlah penangkap error
  (`grep -c "on PostgrestException" file`) dan pastikan tidak ada cabang
  `catch` tanpa perubahan status.

## P8. Pembanding laporan tidak setara jam

**Gejala:** analisis AI menyebut pemasukan "turun Rp 400.000" padahal saat
itu baru pukul 10 pagi; pemilik mengira penjualan sedang jatuh.

**Penyebab:** `_comparisonPayload` membandingkan periode berjalan (parsial)
dengan periode sebelumnya yang **penuh**. Field `until_time` sudah dibaca
prompt, tetapi selalu dikirim `null`, jadi AI tidak pernah membandingkan jam
yang sama.

**Pengaman:**

- Saat membandingkan periode yang belum selesai, potong periode pembanding
  pada jam yang sama (`prevStart + selisih waktu berjalan`).
- Setiap field yang sudah dibaca prompt (`until_time`) harus benar-benar
  diisi; kalau tidak, hapus field itu.
- Uji tiga bentuk periode: hari ini, 7 hari berjalan, dan periode lampau.

## P9. Satu menu jadi dua baris di laporan

**Gejala:** nama menu yang sama muncul dua kali di MENU PALING LAKU dan
Keuntungan per Menu (dulu "Untung per Menu"), dengan angka berbeda.

**Penyebab:** `getProductPerformanceBetween` mengelompokkan per
`product_id, product_name, price, hpp`. Begitu harga atau modal bahan menu
diubah di tengah periode, transaksi lama dan baru masuk grup berbeda.

**Pengaman:**

- Kelompokkan hanya per produk (`product_id, product_name`), hitung harga
  dan modal per porsi sebagai rata-rata berbobot (`revenue ~/ qty`).
- Untuk laporan, satu produk harus satu baris; kalau butuh rincian per
  harga, buat tampilan terpisah.

## P10. Biaya bahan bisa terhitung dua kali tanpa peringatan

**Status:** belum diperbaiki. Menunggu keputusan pemilik tentang penanda
kategori belanja bahan.

**Gejala:** laporan menampilkan untung bersih "rugi" padahal uang di laci
bertambah; selisihnya kira-kira sebesar nilai belanja dapur. Pemilik
mengira aplikasi salah hitung.

**Penyebab:** ada dua jalur biaya bahan — modal bahan (HPP, di layar
disebut "Modal bahan") per menu yang wajib diisi, dan catatan pengeluaran
kategori dapur/bar. Kategori belanja bahan harus ditandai manual (default
mati), jadi tanpa penanda, bahan yang sama dipotong lewat modal bahan
**dan** lewat daftar pengeluaran. Angka tetap "masuk akal", jadi tidak ada
yang mencurigakan.

**Pengaman:**

- Kartu Uang Keluar memperingatkan bila belanja bahan Rp 0 padahal modal
  bahan yang terjual > 0 — tanda penanda kategori belum dipakai.
- Switch kategori diberi konfirmasi yang menyebut contoh benar (beras,
  daging, sayur) dan salah (listrik, gas, gaji, sewa).
- Sebelum menambah jalur biaya baru, periksa jalur biaya yang sudah ada.
  Dua jalur untuk uang yang sama harus punya penjaga, bukan hanya label.

---

## P11. AI mengunduh SDK ke HP demi "memverifikasi sendiri"

**Gejala:** penyimpanan HP tiba-tiba berkurang ~3 GB dan kuota terpakai
~880 MB, padahal tidak ada aplikasi baru yang dipasang user. Folder
`/root/sdk` dan `/root/dartsdk` berisi Flutter 3.24.0 dan Dart SDK yang
tidak pernah diminta. Setelah itu tetap tidak ada build/analyze yang
berhasil.

**Penyebab:** AI menilai "kode harus terbukti lolos analyzer" sebagai
bagian dari tugas, menganggap HP-nya punya toolchain, lalu mengunduh
sendiri Flutter+Dart tanpa bertanya. Arsip Linux Flutter yang tersedia
x86_64 sementara perangkat aarch64, jadi biner mati `Exec format error`.
Kesalahan berlapis: (a) mengunduh ~880 MB di perangkat berkuota,
(b) tidak menghitung ulang arsitektur sebelum mengunduh 641 MB,
(c) membaca §1 AI_RULES secara harfiah — "dilarang menyuruh *user*
jalankan perintah berat" — dan menganggap larangan itu tidak berlaku
untuk dirinya.

**Pengaman:**

- `AI_RULES.md` §14: larangan memasang/mengunduh toolchain dan
  menjalankan binernya, dengan ambang ukuran (>5 MB izin, >20 MB
  dilarang) dan jalur verifikasi sah (CI atau baca kode).
- Verifikasi build/analyze hanya lewat GitHub Actions; hasilnya dibaca
  dari run, bukan ditebak dari HP.
- Kalau langkah verifikasi tidak bisa dilakukan di perangkat ini,
  **katakan itu** — jangan menggantinya dengan instalasi diam-diam.
  Pekerjaan yang belum terverifikasi dilaporkan sebagai belum
  terverifikasi.
- Sebelum unduhan >5 MB: sebut ukuran, kuota, tujuan; tunggu jawaban.
- Pelanggaran harus diakui di sesi yang sama, bukan dibelokkan ke
  "aturan tidak melarang saya".

---

## P12. "Uang Keluar" dihitung modal bahan + pengeluaran

**Status:** rumus sudah diperbaiki di cabang `ui-kesimpulan`
(`totalOut = summary.totalExpenses`). Subtitle "Belanja & biaya lain" sudah
dipakai dan sudah benar. Belum diverifikasi lewat CI.

**Gejala:** kartu Uang Keluar di layar Laporan menampilkan Rp 186.000
(modal bahan 176.000 + pengeluaran 10.000) padahal uang yang benar-benar
keluar dari kantong hari itu hanya Rp 10.000. Modal bahan sudah muncul
sendiri di rincian ALUR UANG dan sudah dikurangkan dari omzet lewat
"Sisa setelah bahan", jadi angka kartu menggandakan biaya bahan.

**Penyebab:** commit `0308f23` ("Kembalikan tampilan laporan ke versi
sebelum rombakan") mengembalikan file lama secara utuh, termasuk baris
`totalOut = summary.totalHpp + summary.totalExpenses`. Perbaikan
sebelumnya (`807cec3`, Uang Keluar = pengeluaran saja) ikut terhapus dan
tidak ada tes yang memeriksa arti angka kartu, jadi build tetap hijau.

**Pengaman:**

- Uang Keluar = `totalExpenses` saja. Modal bahan adalah biaya bahan yang
  sudah dipotong di "Sisa setelah bahan"; jangan dijumlahkan dua kali.
- Saat mengembalikan file dari commit lama, diff dulu terhadap versi
  terakhir yang sudah diperbaiki — revert membawa bug lama juga.
- Subtitle kartu menyebut sumber angkanya ("Belanja & biaya lain"), supaya
  salah jumlah langsung terlihat.

---

## P13. Batas angka ditulis di widget, bukan di filter

**Gejala:** bagian Menu Terlaris hanya menampilkan 3 menu walau ada
belasan yang terjual, dan kartu Margin per Menu (sekarang bernama
Keuntungan per Menu) memenuhi layar sehingga pemilik harus menggulir jauh
untuk melihat Transaksi/Pengeluaran. Keduanya tertulis "MENU TERLARIS" dan
"Keuntungan per Menu" tanpa tanda bisa diklik, padahal kartu lain di layar
yang sama berformat bongkar-pasang.

**Penyebab:** `reports_top_products.dart` memakai `take(3)` yang
di-hardcode di dalam widget tampilan, jadi tidak pernah ikut berubah
ketika kebutuhan daftar bertambah. `reports_margin_table.dart` dibangun
sebagai `Column` biasa tanpa `ExpansionTile`, meski dua widget daftar di
sebelahnya (`reports_lists.dart`) sudah memakai pola `ExpansionTile` +
`Theme(dividerColor: transparent)`.

**Pengaman:**

- Batas jumlah baris taruh di satu konstanta/parameter di pemanggil,
  jangan disebar sebagai literal di tengah `build`.
- Daftar apa pun di layar Laporan yang panjangnya tak terbatas memakai
  pola `ExpansionTile` yang sama dengan `_ReportsLists` supaya perilaku
  layar seragam (bisa dibuka-tutup, bukan memanjang terus).

---

## P14. Nomor urut jangan digambar sebagai emoji

**Gejala:** baris Menu Terlaris diawali emoji medali (🥇🥈🥉) untuk tiga
teratas, jadi nomor yang dilihat hanya ada tiga; peringkat lain campur
format "4." — lebar dan tinggi tiap baris pun ikut geser.

**Penyebab:** `_medal()` di `reports_top_products.dart` menukar angka
dengan emoji piala, padahal itu satu-satunya penanda peringkat di baris.

**Pengaman:**

- Penanda urutan cukup `'${index + 1}'`; emoji punya lebar dan idiom
  platform yang berbeda-beda dan tidak dipin rapi di kolom teks.
- Nomor urut daftar tidak perlu helper sendiri selama hanya angka.

---

## P15. Istilah layar Laporan berubah tanpa dicatat

**Gejala:** label di layar, dialog "Arti Angka-Angka", dan dokumen tidak
sama. Misalnya kartu bernama "Uang Keluar" sementara dokumen masih menyebut
"Uang Keluar Periode Ini" dan "HPP"; pemilik dan AI yang membaca dokumen
bisa mengira istilah lama masih dipakai.

**Penyebab:** perubahan istilah dilakukan di kode, tetapi `docs/PELAJARAN.md`
tidak ikut diperbarui. Akibatnya catatan P-nomor memakai istilah yang sudah
tidak ada di layar.

**Glosarium saat ini (layar Laporan):**

| Istilah lama | Istilah sekarang |
|---|---|
| Total Penjualan | Uang Masuk |
| Pengeluaran (kartu) | Uang Keluar |
| Kontribusi Harian / netProfit | Sisa Uang (sebelum biaya tetap) |
| Laba kotor | Sisa setelah bahan |
| Sisa Uang (setelah bahan & belanja) | Sisa Uang (sebelum biaya tetap) |
| Setelah biaya tetap (sebelum gaji owner) | Lebih dari target gaji karyawan & sewa / Kurang (belum tertutup), sementara sampai gaji owner ditentukan (P20) |
| Target Biaya Tetap, Target Sisa Bulan Ini (dua kartu terpisah) | Satu kartu Target Biaya Tetap dengan tiga bagian: Hasil Periode Ini, Biaya Tetap Hari Ini / Periode Ini, Estimasi Bulan Ini (P19) |
| HPP | Modal bahan |
| Void | Pembatalan |
| Untung per Menu / Margin per Menu | Keuntungan per Menu |
| QRIS | Pembayaran digital (QRIS) |
| Bisnis Sehat (banner) | Peringatan di bagian Hasil Periode Ini; kalimat kesimpulan kini di bagian Biaya Tetap (banner Kesimpulan dihapus) |
| Pace | per hari |
| Uang tunai seharusnya di laci | Penjualan tunai (P18) |

**Pengaman:**

- Setiap perubahan label yang terlihat pengguna wajib memperbarui tabel
  ini dan menandai P-nomor yang terdampak.
- Nama kartu dan nama di dialog harus sama persis (huruf besar/kecil
  ikut dicek: "Sisa Uang" dan "Sisa uang" tidak boleh berbeda).
- Angka yang sama diberi satu nama saja di seluruh layar.

---

## P16. Status diubah dengan menghapus, bukan dengan mengubah isinya

**Gejala:** owner meminta status hijau di kartu Target Sisa Bulan Ini diperbaiki, yaitu merah saat belum tertutup dan hijau saat sudah tertutup dengan kalimat yang berbeda. AI malah menghapus status itu, lalu menyembunyikan kartu saat biaya tetap sudah tertutup. Kalimatnya pun tidak dibedakan.

**Penyebab:** permintaan "perbaiki" ditafsirkan sebagai "hapus", tanpa membaca ulang kalimat permintaan dan tanpa bertanya. Penyederhanaan itu dipilih sendiri dan menghilangkan informasi yang diminta owner.

**Pengaman:**

- Permintaan yang menyebut warna, status, atau kalimat berarti **ubah** isi per kondisi, bukan hapus. Kalau ada keraguan, tanyakan satu kali sebelum menghapus.
- Setiap status punya kalimat sendiri per kondisi (contoh: "Belum tertutup..." vs "Sudah tertutup..."), dan warnanya diikuti kondisi itu juga.
- Sebelum commit, baca ulang permintaan owner dan cocokkan poin demi poin. Jangan menggabungkan dua permintaan yang berbeda menjadi satu tindakan.
- Permintaan yang menyebut kesalahan AI diperlakukan sebagai aturan: catat di entri ini, bukan hanya diperbaiki di kode.

---

## P17. Target biaya tetap memakai dua basis untuk periode yang sama

**Gejala:** pada 2 Desember, kartu Bulan Ini tertulis "baru menutup 4% biaya tetap" (target utuh Rp 30.500.000), sedangkan kartu Hari Ini memakai target prorata. Awal bulan selalu tampak gagal, dan owner tidak tahu basisnya berbeda.

**Penyebab:** `_ReportsBreakEvenCard` dan `_ReportsSummaryCards._conclusionText` memakai parameter `wholeMonth`, yang di-set `true` hanya untuk preset "Bulan Ini". Catatan basis hanya ada di teks abu-abu kecil.

**Pengaman:**

- Satu rumus target untuk semua periode: `monthly * days / daysInMonth`, dengan `days` = jumlah hari dalam periode yang dipilih. Parameter `wholeMonth` dihapus.
- Setiap kartu yang membandingkan angka dengan biaya tetap harus memakai rumus yang sama.

## P18. Label "Uang tunai seharusnya di laci" tidak sesuai angkanya

**Gejala:** kartu menampilkan Rp 1.508.000 sebagai "uang tunai seharusnya di laci", padahal angka itu hanya tunai dari penjualan dikurangi kembalian. Belanja dan bahan yang diambil dari laci tidak dikurangi, sehingga owner bisa mengira laci harus berisi angka itu.

**Penyebab:** `getCashExpectedBetween` (`lib/core/local_db/local_db_reports.dart`) hanya menjumlah `cash_received - change_amount` untuk transaksi tunai. Label dibuat seolah-olah itu saldo laci.

**Pengaman:**

- Label mengikuti angka: "Penjualan tunai". Dialog "Arti Angka-Angka" menjelaskan bahwa belanja belum dikurangi.
- Jika owner ingin saldo laci yang sebenarnya, angka itu harus dihitung terpisah (tunai masuk dikurangi belanja tunai). Itu butuh penanda belanja tunai di data dan belum dikerjakan.

## P19. Estimasi bulan ini tidak memasukkan belanja

**Gejala:** kartu "Target Sisa Bulan Ini" menyebut uang masuk yang dibutuhkan per hari sebesar Rp 2.405.118 pada 3 Desember, dengan catatan "belanja dianggap tertutup". Belanja & biaya lain sebenarnya tidak ikut dihitung, sehingga kebutuhan omzet terlihat sekitar 12% lebih kecil dari seharusnya.

**Penyebab:** `neededOmzet = gap / marginRatio`, dengan `marginRatio = grossProfit / totalSales`. Pembaginya margin sebelum belanja, jadi belanja tidak masuk hitungan.

**Pengaman:**

- Pembagi memakai margin setelah belanja `(grossProfit - totalExpenses) / totalSales`, dengan anggapan belanja naik sebanding dengan uang masuk. Anggapan ini disebut di kalimat perkiraan di layar.
- Estimasi tidak ditampilkan sebelum 7 hari data (`AI_RULES.md` §16.7); layar hanya menampilkan "Belum cukup data".

**Belum:** rata-rata harian (`avgDaily = totalSales / to.day`) masih menghitung hari berjalan secara penuh, dan label "Berdasarkan N hari data" memakai `to.day` yang juga menghitung hari berjalan. Menunggu konfirmasi apakah hari berjalan harus dikecualikan.

## P20. "Lebih" disebut uang owner padahal gaji owner belum masuk target

**Gejala:** kartu target menampilkan "Lebih (uang milik owner)", seolah-olah sisa itu uang pribadi owner. Padahal target Rp 30.500.000 hanya gaji karyawan dan sewa, dan sisa itu belum dikurangi stok, pajak, atau biaya yang akan datang.

**Penyebab:** label dibuat sebelum target gaji owner dipisahkan dari target biaya tetap.

**Pengaman:**

- Label sementara "Lebih dari target gaji karyawan & sewa", dan kalimat catatan di bawah target menyebut bahwa gaji owner belum termasuk.
- Label dihapus dan diganti setelah gaji owner ditentukan sebagai target terpisah.
- Beranda (`dashboard_target_card.dart`) belum diubah pada commit ini. Kalimatnya belum memakai "milik owner", tetapi belum memberi tahu bahwa gaji owner belum masuk target. Ini pekerjaan berikutnya.

---

## Checklist sebelum push

- [ ] `python3 -m py_compile api/*.py` lolos (kalau `api/` berubah)
- [ ] Tidak ada file Dart > 500 baris; `part`/`part of` lengkap
- [ ] Tidak ada `.withValues()`, `print()`, import menganggur
- [ ] Kontrak `skipSync` / `WriteNotifier` tidak dilanggar
- [ ] Folder `android/` tidak tersentuh
- [ ] Setelah push, uji endpoint/APK yang berubah, bukan hanya status build
- [ ] Tidak ada SDK/toolchain baru di HP (`AI_RULES.md` §14); verifikasi build/analyze lewat CI
- [ ] Label UI yang berubah sudah dicatat di P15 (glosarium layar Laporan)
- [ ] Bila ada perbedaan dengan catatan di `docs/PELAJARAN.md`, file itu sudah diperbarui di commit yang sama

---
