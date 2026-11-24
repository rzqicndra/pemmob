# TabungKu — Tugas Pertemuan 9

Project mandiri yang melanjutkan konsep Pertemuan 8 dan REST API CRUD A–G Pertemuan 9. Target tugas: dua endpoint laporan berbasis agregasi SQL dan Flutter LaporanApi. Menggunakan Python 3.12, MySQL 8.4, FastAPI, SQLAlchemy, Alembic, Flutter dan Docker Compose. UI Hari Ini/Laporan Lokal tetap SQLite sesuai Bagian G. Tambahan halaman Laporan Server membaca MySQL melalui LaporanApi; tidak melakukan sinkronisasi otomatis dengan SQLite.

## 1. Instalasi Windows CMD

1. Tutup aplikasi praktikum9 yang masih berjalan. Di root praktikum9 jalankan `docker compose down` (tanpa `-v`). Project Tugas 9 memakai port 8000, 3307, 8081 yang sama, tetapi nama Compose dan volume terpisah.
2. Jika belum ada, buat `flutter create tugas9` dari folder pert9. Jika sudah ada, jangan create ulang.
3. Salin `PASANG_TUGAS9_LENGKAP.ps1` ke root tugas9 (sejajar pubspec.yaml). Installer mengecek nama package tugas9, mencadangkan file yang ditimpa dengan ekstensi .bak dan mempertahankan .env lama. Jalankan dari CMD:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File ".\PASANG_TUGAS9_LENGKAP.ps1"
```

Installer memasang semua source, dependencies Flutter, internet permission Android, format, analyze dan test. Jika berhenti, lihat error terakhir; jangan hapus project. Password baru acak hanya dibuat jika .env belum ada. Jangan mengubah kredensial .env pada volume MySQL yang sudah diinisialisasi tanpa menyinkronkan akun database. Jangan commit .env.

## 2. Backend

Buka Docker Desktop, lalu di root tugas9:

```cmd
docker compose config --quiet
docker compose up -d --build
docker compose ps
docker compose exec api alembic current
docker compose exec api alembic check
curl.exe -i "http://localhost:8000/health"
```

Target: mysql healthy, api up, Alembic 0001 (head), tidak ada upgrade operations, health HTTP 200. Bila gagal: `docker compose logs --tail=100 api`. Adminer http://localhost:8081 (MySQL/MariaDB, server mysql, user tabungku, DB tabungku, password MYSQL_PASSWORD dari .env). Swagger http://localhost:8000/docs.

## 3. Data contoh modul dan uji nyata

```cmd
docker compose exec api python -m app.seed_contoh
docker compose exec api python -m app.verifikasi_laporan
```

Seed memasukkan tepat empat kegiatan Modul 7 tanggal 2026-10-06. Bila empat data sudah identik, tidak menambah lagi. Bila tanggal tersebut berisi data berbeda, seed berhenti tanpa menghapus atau mengubah data. Jangan mencampur data uji CRUD praktikum9 dengan data contoh tugas9. Untuk pembuktian hari kosong, tanggal 5 dan 7 Oktober harus tidak berisi kegiatan.

| Kegiatan | Tipe | Nominal | Kategori | Selesai |
|---|---|---:|---|---|
| Kuliah pagi dan makan siang | pengeluaran | 15000 | Makan | true |
| Pulang naik angkot | pengeluaran | 10000 | Transport | true |
| Kerja freelance desain poster | pemasukan | 50000 | - | false |
| Belajar Flutter di perpustakaan | tanpa | 0 | - | false |

Buka Swagger dan jalankan **Try it out > Execute** untuk kedua endpoint:
- GET `/laporan/harian?tanggal=2026-10-06`: 200, jumlah_kegiatan 4, selesai 2, pemasukan 50000, pengeluaran 25000, tabungan 25000, per_kategori Makan 15000 lalu Transport 10000.
- GET `/laporan/rentang?mulai=2026-10-05&sampai=2026-10-07`: 200, tiga tanggal berurutan dengan jumlah kegiatan 0, 4, 0.
- Rentang terbalik atau 32 hari: 400. Rentang tepat 31 hari: 200. Tanggal non-ISO: 422.

Simpan tangkapan layar *Server response* kedua endpoint. Hasil di bagian Example Value bukan hasil pengujian.

## 4. Flutter

```cmd
flutter analyze
flutter test
flutter devices
flutter run
```

Gunakan emulator Android. Alamat API default `http://10.0.2.2:8000`, bisa diubah di Pengaturan. Pilih Laporan > Laporan Server (MySQL). Tanggal demo default 2026-10-06. Mode Harian menampilkan total dan kategori; mode Rentang menampilkan satu ringkasan per tanggal. Hari Ini dan Laporan Lokal tetap memakai SQLite; data lokal tidak otomatis terkirim ke server. Status Server memeriksa API dan MySQL seperti Tugas 8.

## 5. Implementasi SQL dan struktur

- `backend/app/routers/laporan.py`: COUNT, COALESCE, SUM(CASE WHEN ...), GROUP BY kategori, ORDER BY total DESC, dan satu SELECT GROUP BY tanggal untuk rentang. Python hanya membentuk respons, menghitung selisih total dan mengisi maksimal 31 tanggal kosong; tidak mengambil seluruh kegiatan untuk dihitung di Python.
- `backend/app/routers/kegiatan.py`: CRUD dengan validasi Pydantic dan filter/pagination.
- `backend/alembic/versions/0001_buat_tabel_kegiatan.py`: skema awal, otomatis dijalankan saat API start.
- `lib/models/kegiatan.dart`: Ringkasan.fromJson dan Kegiatan JSON.
- `lib/models/laporan_harian.dart`: LaporanHarian dan KategoriTotal.
- `lib/services/laporan_api.dart`: harian, rentang, timeout, ApiException, injeksi HTTP client.
- `test/laporan_api_test.dart`: parsing, query URL, tanggal kosong dan respons error via MockClient.
- `backend/tests/test_api.py`: pengujian HTTP dengan SQLite temporer, Alembic, fixture, CRUD, satu query rentang dan validasi batas. Untuk menjalankan secara opsional dalam Python lokal yang telah dipasang dependencies-dev: dari backend `python -m unittest discover -s tests -v`.

## 6. Pengumpulan

Modul 9 halaman 9 meminta kode, screenshot Swagger kedua endpoint dan tabel hasil uji Bagian F. Gunakan `BUKTI_PENGUJIAN.md` sebagai rekap dari praktikum9 yang sudah diuji; lengkapi bukti pribadi. Jangan menyatakan pengujian di laptop lulus sebelum benar-benar dijalankan.

Hentikan Docker dengan `docker compose down` bila ingin pindah project. Jangan gunakan `down -v` kecuali sengaja ingin menghapus semua data tugas9.
