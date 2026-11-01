# TabungKu Cloud — Praktikum Flutter Pertemuan 8 (Bagian A–F)

Proyek Flutter yang meneruskan TabungKu Pertemuan 7, ditambah Docker Compose, MySQL 8.4, dan FastAPI.
**Belum termasuk bagian tugas tambahan:** Adminer, GET `/info`, cek database dalam `/health`, HTTP 503, dan ubah URL API melalui dialog.

## Teknologi

- Flutter/Dart (kegiatan, laporan, pengaturan lokal tetap memakai SQLite)
- FastAPI dengan Python 3.12
- MySQL 8.4 dalam Docker
- Docker Compose
- Paket `http` dan `MockClient` untuk pemeriksaan status API

## Struktur

- `lib/`: TabungKu Pertemuan 7 dan fitur pemeriksaan server Bagian F
- `backend/app/`: konfigurasi, engine MySQL, endpoint FastAPI
- `docker-compose.yml`: service `mysql` dan `api`
- `.env.example`: contoh variabel lingkungan; salin menjadi `.env`

## Menjalankan (CMD Windows)

Di root proyek `praktikum8`:

```cmd
copy .env.example .env
docker compose up -d --build
docker compose ps
```

Catatan: `.env` dibuat otomatis oleh script setup jika belum ada, **jangan** commit `.env` ke Git.

Buka:

- http://localhost:8000/health (JSON `status: ok` dan `waktu_server`)
- http://localhost:8000/docs (Swagger UI)

Jalankan Flutter pada **Android Emulator**:

```cmd
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

Di aplikasi: **Pengaturan → Status Server**. Di emulator Android alamat default ialah `http://10.0.2.2:8000`.

Untuk HP fisik satu Wi-Fi dengan komputer:

```cmd
flutter run --dart-define=API_URL=http://IP-LAPTOP:8000
```

## Checkpoint Bagian A–F

- A: Kegiatan dan laporan Pertemuan 7 tetap berjalan dengan SQLite.
- B: Endpoint `/` dan `/health` FastAPI membalas JSON.
- C: Dockerfile membangun image Python.
- D: `docker-compose.yml`, volume, `.env`, dan healthcheck MySQL aktif.
- E: `docker compose ps` menunjukkan MySQL healthy dan API Up; Swagger dapat dibuka.
- F: Halaman Status Server menampilkan status, waktu, latensi dan tombol Periksa Lagi. MockClient test lulus.

Simulasi kegagalan server:

```cmd
docker compose stop api
```

Tekan **Periksa Lagi** — tampilkan error koneksi. Hidupkan lagi:

```cmd
docker compose start api
```

**Jangan** memakai `docker compose down -v` bila data MySQL perlu disimpan.

## Pembelajaran

- `image`, `container`, `volume`, `network`, Dockerfile dan Compose.
- Penggunaan environment variable, `healthcheck`, dan `depends_on`.
- REST API sederhana FastAPI dan Swagger `/docs`.
- Flutter `FutureBuilder`, HTTP GET, latensi, dan test MockClient.

## Referensi

Modul Praktikum Flutter Lanjutan, Pertemuan 8, Bagian A–F, serta proyek TabungKu Pertemuan 7.
