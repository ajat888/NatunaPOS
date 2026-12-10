# Catatan Diskusi NatunaPOS

## Fitur diskon otomatis — 2026-12-10 20:35

**Tujuan:** Menu Pengaturan > Diskon Otomatis. Daftar diskon aktif + tombol tambah. Form: judul, berlaku sampai (tanggal akhir), pilih beberapa menu, diskon nominal (Rp), simpan. Saat bayar, jika SEMUA menu terpilih ada di pesanan, potongan Rp dihitung sekali per transaksi dan ditampilkan satu baris tepat sebelum total di struk (contoh: "Diskon Jumat Berkah -Rp xxx"). Setelah tanggal berakhir, harga kembali normal.

**Putusan:**
- Syarat valid: semua menu terpilih wajib ada di pesanan (AND). Berlaku juga untuk menu ke-3 dan seterusnya.
- Hitung: nominal sekali per transaksi, bukan per menu, bukan per porsi.
- Batas potongan: tidak ada batas khusus; dibatasi default `clamp(0, subtotal)` seperti logika diskon manual yang ada.
- Struk: satu baris sebelum total.
- Diskon berakhir: transaksi lama tidak berubah; diskon baru tidak berlaku setelah tanggal akhir.
- Digabung dengan diskon manual: ya, dengan syarat tidak mencampur kolom. Usulan: `bill_discount` tetap untuk diskon manual; diskon otomatis disimpan di kolom terpisah. Alternatif (menggabung ke `bill_discount`) DITOLAK karena merusak arti `discount_type`/`discount_value` dan membuat laporan tidak bisa membedakan keduanya.

**Belum:**
- Konfirmasi usulan kolom terpisah untuk diskon otomatis (nama + nominal) di `transactions`.
- Cek RLS dan kolom `store_id`/`user_id` untuk tabel aturan diskon baru di Supabase (belum ada datanya).
- Dampak ke laporan (`report_service.dart`, `reports_*`) dan dasar pajak (`dasarPajak` di `supabase_service_data.dart`) belum diputuskan.

**Berkas:** belum ada yang disentuh; `point.md` ini baru dibuat.

**Langkah berikutnya:**
1. Konfirmasi kolom terpisah untuk diskon otomatis.
2. Jalankan SQL cek RLS dan kolom store (sudah saya siapkan di balasan chat).
3. Setelah 1 dan 2, baru susun daftar file yang akan disentuh dan minta persetujuan sebelum menulis kode (AI_RULES §9).

**Catatan:** `point.md` ini belum memuat perubahan kode. Jangan menganggap fitur sudah dibuat.

## Fitur diskon otomatis — jawaban pemilik, 2026-12-10 20:45

**Tujuan:** tidak berubah dari entri sebelumnya.

**Putusan (tambahan):**
- Kolom baru di `transactions`: `auto_discount` (integer, nominal) dan `auto_discount_name` (text, judul). Diskon manual tetap di `bill_discount`/`discount_type`/`discount_value`. Total = subtotal − auto_discount − bill_discount.
- Dasar pajak dikurangi diskon otomatis hanya jika pajak diaktifkan (sama seperti diskon manual).
- Laporan: diskon otomatis ditampilkan sebagai label terpisah, tidak digabung ke angka diskon manual.
- Batas potongan: tidak boleh melebihi subtotal; total tidak boleh minus.
- Perhitungan diskon dilakukan saat pembayaran, bukan saat pesanan masih dibuka.
- Hanya pemilik akun yang boleh membuat diskon otomatis.
- Duplikasi: dilarang membuat diskon dengan himpunan menu yang sama persis dengan diskon yang sudah ada (tampilkan peringatan). Himpunan yang hanya beririsan (A+C, B+C terhadap A+B) boleh dibuat.
- Tabel aturan diskon baru wajib punya `user_id` dengan policy RLS `users_own_data` (`auth.uid() = user_id`), sama seperti tabel lain.

**Belum:**
- Saat pembayaran A+B+C dan ada dua diskon valid (A+B dan B+C), apakah keduanya diterapkan (menu B terpotong dua kali), atau hanya satu? Jika hanya satu, aturan pemilihannya apa?

**Berkas:** belum ada yang disentuh.

**Langkah berikutnya:**
1. Jawab pertanyaan "Belum".
2. Susun daftar berkas yang akan disentuh, lalu minta persetujuan sebelum menulis kode (AI_RULES §9).

## Fitur diskon otomatis — jawaban pemilik, 2026-12-10 20:47

**Putusan (tambahan):**
- Dua diskon yang sama-sama valid (A+B dan B+C pada pesanan A+B+C) diterapkan keduanya. Harga menu B tidak diubah; masing-masing diskon mengurangi total transaksi sekali dengan nominalnya sendiri.
- Total diskon otomatis = jumlah nominal semua diskon yang valid, dibatasi maksimal subtotal.
- Struk menampilkan satu baris per diskon yang diterapkan, di atas total, dengan judul masing-masing.

**Belum:**
- Konfirmasi: total diskon otomatis = jumlah semua diskon yang valid, dibatasi subtotal. Benar?

**Berkas:** belum ada yang disentuh.

## Fitur diskon otomatis — konfirmasi akhir, 2026-12-10 20:51

**Putusan (final):**
- Total diskon otomatis = jumlah nominal semua diskon yang valid untuk pesanan, dibatasi maksimal subtotal. Dikonfirmasi pemilik.

**Belum:**
- Daftar berkas yang akan disentuh dan persetujuan sebelum menulis kode (AI_RULES §9).

**Berkas:** belum ada yang disentuh.
