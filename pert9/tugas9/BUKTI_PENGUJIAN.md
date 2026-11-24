# Rekap Pengujian Pertemuan 9

## Bagian F — Praktikum 9

Berikut rekap berdasarkan output CMD yang telah dikirim dalam percakapan (bukan eksekusi ulang di Tugas 9). ID 7 dan 8 adalah ID aktual pada database praktikum9 saat itu.

| No | Skenario | Target | Hasil aktual | Status |
|---|---|---|---|---|
| 1 | POST pengeluaran Makan 15000 | 201 | 201, ID 7 | Lulus |
| 2 | POST pemasukan 50000 kategori Makan | 201 kategori - | 201, ID 8, kategori - | Lulus |
| 3 | POST judul satu spasi | 422 | 422, judul wajib diisi | Lulus |
| 4 | POST pengeluaran kategori Jajan | 422 | 422, daftar kategori sah | Lulus |
| 5 | PATCH ID 7 selesai true | 200 | 200, selesai true, updated_at berubah | Lulus |
| 6 | PATCH ID 7 nominal 0 | 422, data tetap | 422; GET 200, nominal 15000 | Lulus |
| 7 | GET tanggal 2026-10-06, limit 1 | 200, satu data dan X-Total-Count | 200, satu data, X-Total-Count 8 | Lulus |
| 8 | DELETE ID 7 lalu GET | 204 dan 404 | 204 dan 404, kegiatan tidak ditemukan | Lulus |

Catatan: pengujian dilakukan lewat curl.exe; jika dosen mensyaratkan bukti Swagger UI, lengkapi tangkapan layar atau ulangi pada data percobaan terpisah. Jangan menghapus data contoh laporan Tugas 9.

## Tugas 9 — Lengkapi setelah pengujian di laptop

| Skenario | Target | Hasil aktual |
|---|---|---|
| Harian 2026-10-06 | 200, 4 kegiatan, 2 selesai, pemasukan 50000, pengeluaran 25000, tabungan 25000 | Belum diisi |
| Rentang 2026-10-05 s.d. 2026-10-07 | 200, tiga tanggal, 0/4/0 kegiatan | Belum diisi |
| Rentang terbalik | 400 | Belum diisi |
| Rentang 32 hari | 400 | Belum diisi |
| Rentang 31 hari | 200 | Belum diisi |
| Flutter test | Semua lulus | Belum diisi |
| Flutter analyze | No issues found | Belum diisi |

Simpan screenshot hasil nyata Swagger harian dan rentang. Jangan memakai angka contoh sebagai klaim hasil tanpa menjalankan API.
