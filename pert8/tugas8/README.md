# TabungKu — Tugas Pertemuan 8

Implementasi Bagian 7 modul Pertemuan 8. Data kegiatan Flutter tetap disimpan di SQLite. MySQL digunakan untuk pemeriksaan status database, bukan CRUD kegiatan server (materi Pertemuan 9). Paket ini menggunakan root Flutter `tugas8`, dengan backend di subfolder, dan volume Compose terpisah agar database Praktikum 8/Tugas 9 tidak tertimpa.

## Instalasi Windows CMD

Di `C:\Users\Rizqi\pemmob\pert8`, buat `flutter create tugas8` jika belum ada. Letakkan `PASANG_TUGAS8_LENGKAP.ps1` di root `tugas8` dan jalankan:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File ".\PASANG_TUGAS8_LENGKAP.ps1"
```

Installer membuat `.env` berisi password acak bila belum ada, memasang source dan dependensi Flutter, serta menjalankan analyze/test. Jangan commit `.env`. File yang ditimpa dibackup lokal. Gunakan project baru; jangan jalankan pada praktikum8 atau tugas9.

Hentikan Compose project lain yang memakai port 8000/3307/8081 tanpa `-v`. Buka Docker Desktop lalu jalankan dari root tugas8:

```cmd
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl.exe -i http://localhost:8000/health
flutter devices
flutter run
```

Swagger: http://localhost:8000/docs. Adminer: http://localhost:8081, System MySQL, Server `mysql`, username/database `tabungku`, password MYSQL_PASSWORD dari `.env` lokal (jangan unggah screenshot password).

Pada emulator: Pengaturan > Status Server. Alamat default http://10.0.2.2:8000. Ubah melalui Pengaturan > Alamat API jika menggunakan HP fisik (IP laptop) atau port lain. Cleartext HTTP hanya untuk pengembangan.

## Skenario tugas

1. MySQL sehat: GET /health HTTP 200, database ok, mysql_version terisi. Flutter API terhubung, Database sehat.
2. `docker compose stop mysql`, biarkan API berjalan. GET /health HTTP 503 dengan database error dan detail. Tekan Periksa lagi: API terhubung, Database tidak terhubung.
3. `docker compose start mysql`, tunggu sehat, ulangi health check. Jangan gunakan down -v.
4. Ubah URL valid, restart aplikasi dan cek alamat tersimpan. URL seperti ftp://example.org atau alamat tanpa skema ditolak. Kembalikan alamat awal setelah menguji.
5. `flutter analyze` dan `flutter test` (MockClient sehat, 503, kode lain; tes tambahan URL/persistensi/format/widget).
6. Opsional backend unit test lokal dalam container: `docker compose exec api pip install -r requirements-dev.txt` lalu `docker compose exec api python -m pytest -q`.

## Pengumpulan

Source/repo tanpa .env, screenshot docker compose ps, Swagger /docs, Adminer, Status Server sehat dan saat MySQL mati, README ini. Isi BUKTI_PENGUJIAN.md setelah menjalankan pengujian; jangan mengisi hasil sebelum benar-benar diuji.

Latihan mandiri dan checkpoint A–F di praktikum8 merupakan bagian terpisah. Endpoint /info turut tersedia, tetapi perubahan port, volume, dan ukuran image harus diuji sendiri pada project praktikum.
