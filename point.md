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
