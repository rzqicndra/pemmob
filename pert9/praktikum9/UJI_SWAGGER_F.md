# Pengujian Swagger — Bagian F Modul 9

Buka http://localhost:8000/docs. Jalankan skenario **secara berurutan pada database kosong**. Pada beberapa skenario, ID `1` dan `2` harus disesuaikan dengan ID aktual jika database sudah pernah digunakan.

| No | Permintaan | Hasil yang harus muncul | Hasil aktual / screenshot |
|---|---|---|---|
| 1 | POST pengeluaran Rp15.000, kategori Makan, tanggal 2026-10-06 | 201, `id`, `created_at` | Belum diuji |
| 2 | POST pemasukan Rp50.000 dengan `kategori: "Makan"` | 201, kategori normalisasi `"-"` | Belum diuji |
| 3 | POST judul berupa satu spasi | 422 | Belum diuji |
| 4 | POST pengeluaran kategori `"Jajan"` | 422, daftar kategori sah | Belum diuji |
| 5 | PATCH kegiatan pertama `{"selesai":true}` | 200, selesai berubah | Belum diuji |
| 6 | PATCH pengeluaran pertama `{"nominal":0}` | 422, data tetap | Belum diuji |
| 7 | GET `/kegiatan?tanggal=2026-10-06&limit=1` | 200, 1 data, header `x-total-count` berisi total | Belum diuji |
| 8 | DELETE kegiatan kedua, lalu GET id yang sama | 204, kemudian 404 | Belum diuji |

Contoh body nomor 1:

```json
{
  "judul": "Makan siang",
  "tanggal": "2026-10-06",
  "selesai": false,
  "tipe": "pengeluaran",
  "nominal": 15000,
  "kategori": "Makan"
}
```

Contoh body nomor 2:

```json
{
  "judul": "Uang saku",
  "tanggal": "2026-10-06",
  "selesai": false,
  "tipe": "pemasukan",
  "nominal": 50000,
  "kategori": "Makan"
}
```

Buka Adminer untuk membandingkan hasil GET dan isi tabel `kegiatan`. Jangan mengklaim pengujian selesai sebelum endpoint benar-benar dieksekusi.
