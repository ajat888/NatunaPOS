# BUG TRACKER — NatunaPOS

**Terakhir diperbarui:** 2026-12-25
**Status:** Semua bug sudah SELESAI/DITUTUP. Detail lengkap tiap bug (penyebab, dampak, berkas, langkah perbaikan, data server) ada di `docs/bug-arsip.md`.

**Cara pakai di sesi berikutnya:** Baca tabel ini dulu. Jangan buka arsip kecuali butuh detail bug tertentu. Jangan menganggap bug sudah diperbaiki kecuali status diubah dengan bukti (commit, hasil tes, atau hasil query).

## Legenda status

- **BELUM** — belum diperbaiki, belum ada kode.
- **PERLU VERIFIKASI** — dugaan dari kode, belum dibuktikan (perlu tes manual atau kode tambahan).
- **TERKONFIRMASI** — bukti kode/data server ada, perbaikan belum dikerjakan.
- **SEDANG DIKERJAKAN** — ada sesi aktif untuk bug ini.
- **SELESAI** — diperbaiki (commit + CI hijau; tes perangkat ditulis apa adanya).
- **DITUTUP** — diterima/dianggap tidak berlaku atas keputusan owner.

## Daftar bug

| ID | Judul | Status | Bukti (commit) |
|---|---|---|---|
| P1-01 | Edit saat sync tertimpa (lost update); produk tanpa client_uuid bisa terduplikasi | SELESAI | `9daced0`, `545f7ed`, `7137075`, `a840444`; CI hijau + tes owner |
| P1-02 | Pesanan terbuka kehilangan flag pending jika berubah saat upload | SELESAI | `06eee20`; CI hijau + tes owner |
| P1-03 | Pembayaran tercatat dua kali jika BAYAR diulang setelah error pasca-simpan (split bill) | SELESAI | `658e9c9`, `294ddbc`; CI hijau + tes owner |
| P1-04 | Sinkronisasi macet karena mapping kategori negatif hilang | SELESAI | `658e9c9`, `908a8ad`; CI hijau + tes owner |
| P1-05 | Transaksi bisa tersimpan di server tanpa item (partial write) | SELESAI | `9060fa3`; CI hijau + tes owner |
| P1-06 | Edit pengeluaran dengan ID positif tidak dikirim | DITUTUP | tidak terjangkau (tidak ada jalur edit pengeluaran) |
| P1-07 | `voided_open_orders` hanya lokal dan tidak tersinkron | SELESAI | `c7181e4`; CI hijau + tes owner |
| P1-08 | `clearAllData` menghapus data pending tanpa pengecekan dan tidak mereset watermark | SELESAI | `2536ca0`; metode dihapus |
| P1-09 | Void pengeluaran yang masuk saat insert sync bisa hilang di server | SELESAI | `a840444`; CI hijau + tes owner |
| P1-10 | Duplikasi saat retry untuk kategori dan item (edit nama saat retry) | SELESAI | `85144bd`; CI hijau + tes owner |
| P1-11 | Void transaksi bisa hilang saat transaksi sedang dikirim | SELESAI | `c5f98b8`; CI hijau |
| P1-12 | Edit atau hapus diskon otomatis hilang saat push | SELESAI | `c5f98b8`; CI hijau |
| P1-13 | Restore data saat push hapus berjalan tertimpa `is_synced = 1` | SELESAI | `8c60261`; CI hijau |
| P2-01 | Produk yang gagal parsing dilewati permanen karena watermark tetap maju | SELESAI | `1c265a7`; CI hijau |
| P2-02 | Void yang tidak mengenai baris server dianggap berhasil | SELESAI | `c33e608`; CI hijau + tes owner |
| P2-03 | Restore produk dan kategori tidak mengirim `is_active = true` | SELESAI | `44ee1cf`; tes owner |
| P2-04 | Total yang dibayar bisa berbeda dari yang ditampilkan | SELESAI | `304388d`; ditutup owner |
| P2-05 | `countPendingSync` tidak menghitung pesanan pending | SELESAI | `74c0e01`; CI hijau + tes owner |
| P2-06 | Satu transaksi gagal memblokir pull dan closing | SELESAI | `1c265a7`; CI hijau |
| P2-07 | Pengeluaran dengan kategori negatif di-defer diam-diam | SELESAI | `e993299`; CI hijau |
| P2-08 | Probe idempotensi transaksi lemah, server tanpa unique constraint | SELESAI | `e6eb7b1`, `df6d6d6`; CI hijau + tes owner |
| P2-09 | `payOpenOrderAtomic` menghapus seluruh item order | SELESAI | validasi item di dalam transaksi; tes owner |
| P2-10 | Nomor nota dibuat di luar transaksi dan tidak dijamin unik di server | SELESAI | `081ef2f` + unique index `transactions_user_nota_no` |
| P2-11 | Penolakan permanen menandai data synced tanpa daftar yang bisa dilihat pengguna | SELESAI | commit P2-11 (`baf465e`); CI hijau + tes owner |
| P2-12 | Key pending order tertinggal saat order dibayar atau di-void | SELESAI | `050c975`; CI hijau + tes owner |
| P2-13 | Sinkron bisa macet tanpa batas waktu; status berjalan tidak pernah dibersihkan | SELESAI | `392737f`; timeout 15 dtk per request |
| P2-14 | Omzet dan untung per menu tidak dikurangi diskon | SELESAI | `f38f59e`, `873c34e`; CI hijau + tes owner |
| P2-15 | Kartu Pengeluaran hanya membaca 200 baris pertama | SELESAI | `f38f59e`; CI hijau + tes owner |
| P2-16 | Perubahan order terbuka dari perangkat lain tidak diterapkan ke order yang sudah ada lokal | SELESAI | `5fa0fee`; CI hijau |
| P2-17 | Tombstone hapus order bisa menghapus order baru dengan key yang sama | SELESAI | `e46794b`; CI hijau |
| P2-18 | Baris yang ditolak server masih bisa tertimpa pull | SELESAI | `5fa0fee`; CI hijau |
| P3-01 | Cache `_dbFuture` menyimpan future yang gagal | SELESAI | `1c265a7`; CI hijau |
| P3-02 | Struk dicetak dari transaksi terbaru berdasarkan `created_at` | SELESAI | `5fa0fee`; CI hijau |
| P3-03 | Password tersimpan di secure storage untuk login offline | DITUTUP | sisa risiko diterima (password dibutuhkan auto-login); secure storage terenkripsi OS |
| P3-04 | Watermark pull global tanpa overlap untuk tabel selain transaksi | SELESAI | `5fa0fee`; CI hijau |
| P3-05 | `replaceAllProducts` dan `replaceAllCategories` bersifat destruktif | SELESAI | `0ea02f3`; metode dihapus |
| P3-06 | Menu terlaris bisa terpecah jika nama produk pernah berubah | SELESAI | `5fa0fee`; CI hijau |
| P3-07 | Closing tersimpan di tanggal salah jika layar lewat tengah malam | SELESAI | `5fa0fee`; CI hijau |
## Ringkasan status

| Prioritas | Jumlah | Belum diperbaiki | Selesai / ditutup |
|---|---|---|---|
| P1 | 13 | 0 | 13 (12 SELESAI, 1 DITUTUP) |
| P2 | 18 | 0 | 18 (SEMUA SELESAI) |
| P3 | 7 | 0 | 7 (6 SELESAI, 1 DITUTUP) |

## Catatan untuk sesi berikutnya

- Ikuti `AGENTS.md` dan `AI_RULES.md` sebelum mengubah kode apa pun.
- Jangan ubah status menjadi SELESAI tanpa bukti (commit hash, hasil tes, atau hasil query).
- Kerjakan satu bug per permintaan kecuali user meminta lebih banyak.
- Semua bug P1, P2, P3 sudah ditutup; sebagian besar tanpa tes perangkat, lihat kolom Bukti atau `docs/bug-arsip.md`.
- Setiap perubahan pada `lib/models` wajib memperbarui file tes di `test/`.
