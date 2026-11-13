# TabungKu Cloud — Praktikum Flutter Pertemuan 9 (A–G)

**Acuan:** Modul Praktikum Flutter Lanjutan Pertemuan 9, halaman 1–9.

## Ruang lingkup

- **A:** SQLAlchemy `SessionLocal`, `Base`, `get_db`.
- **B:** Model ORM `Kegiatan`.
- **C:** Alembic revisi `0001` dan `start.sh` migrasi otomatis.
- **D:** Schema/validator Pydantic.
- **E:** CRUD REST dengan GET, POST, PUT, PATCH, DELETE, filter, pagination, header `X-Total-Count`.
- **F:** Delapan skenario Swagger pada `UJI_SWAGGER_F.md`.
- **G:** `KegiatanApi`, `ApiException`, JSON model, dan `MockClient`.
- **Latihan 1–2:** filter `selesai` dan opsi `urut=terbaru|terlama` sudah tersedia. Latihan revisi `0001b` diberikan terpisah karena harus di-downgrade dan dihapus kembali.

UI aplikasi tetap membaca **SQLite lokal**, bukan data cloud, sesuai instruksi Pertemuan 9. UI TabungKu dasar dibuat ulang agar folder hasil `flutter create` dapat langsung dipakai. Halaman Status Server adalah pelengkap dari Pertemuan 8.

## Menjalankan

Buka Docker Desktop dan terminal CMD pada root Flutter:

```cmd
if not exist .env copy .env.example .env
docker compose up -d --build
docker compose ps
docker compose exec api alembic current
docker compose exec api alembic check
```

- Swagger: http://localhost:8000/docs
- Health: http://localhost:8000/health
- Adminer: http://localhost:8081 (System: MySQL, Server: mysql, gunakan user/password dari `.env`)
- MySQL host untuk tool lokal: `localhost:3307`.

Buka proyek Flutter di Android Studio, pilih **Android Emulator** (bukan Windows Desktop), kemudian:

```cmd
flutter pub get
flutter analyze
flutter test
flutter run
```

Alamat API emulator: `http://10.0.2.2:8000`. HP fisik perlu menggunakan IP lokal laptop pada Pengaturan → Alamat API. **API dan database server tidak otomatis menggunakan data SQLite pada Flutter**.

## Keamanan

Jangan commit `.env`. File `.env.example` memakai password contoh untuk latihan lokal; ubah nilai password sebelum dipakai di lingkungan lain. Jangan jalankan `docker compose down -v` kecuali memang ingin menghapus seluruh isi database Docker.

## Pemeriksaan

- `docker compose exec api alembic current` seharusnya menunjukkan `0001 (head)`.
- `docker compose exec api alembic check` seharusnya tidak menemukan operasi migrasi baru.
- Adminer harus menampilkan `kegiatan` dan `alembic_version`.
- Lakukan 8 skenario Swagger sesuai `UJI_SWAGGER_F.md`; isi hasil aktual dan simpan tangkapan layar sendiri.
- `flutter analyze` harus tanpa issue; seluruh `flutter test` harus lulus.

## Batas modul

**Tugas 9 (Bagian 6)** dipasang pada folder `tugas9` tersendiri melalui installer kedua. Tidak ada endpoint `/laporan/harian` maupun `/laporan/rentang` pada folder praktikum sebelum installer tugas.
