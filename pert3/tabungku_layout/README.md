# TabungKu — Ringkasan Tabungan

**Mata kuliah:** TI505 Pemrograman Mobile — Tugas Minggu 3  
**Nama:** Muhamad Rizqi Candra  
**NIM:** 20240801035

## Deskripsi

TabungKu adalah contoh layout halaman **Ringkasan Tabungan** menggunakan widget dasar Flutter. Halaman menampilkan satu kartu tabungan dengan saldo dan target, tiga ikon kategori, serta tiga transaksi contoh.

Proyek ini berfokus pada penyusunan antarmuka. Data yang tampil **statis (hard-coded)**; belum ada database, API, autentikasi, ataupun proses transaksi nyata. Ikon Menabung, Tarik, dan Riwayat merupakan **penanda kategori** dan tidak memiliki fungsi navigasi.

## Teknologi

- Flutter dan Dart
- Material Widgets bawaan Flutter
- Tanpa package pihak ketiga tambahan

## Cara Menjalankan

1. Buka folder proyek `tabungku_layout` menggunakan Android Studio.
2. Pastikan Flutter SDK tersedia dan emulator Android telah berjalan.
3. Di terminal root proyek jalankan:

   ```bash
   flutter pub get
   flutter run
   ```

4. Atau pilih emulator lalu tekan tombol **Run** pada Android Studio.

## Cara Memeriksa Kode

```bash
flutter analyze
flutter test
```

> `flutter test` menjalankan pengujian layout otomatis dengan ukuran simulasi 360 × 800 (ponsel) dan 800 × 1280 (tablet). Untuk memenuhi bukti penilaian, tetap diperlukan screenshot dari emulator/device preview.

## Struktur File yang Relevan

```text
tabungku_layout/
├── lib/
│   └── main.dart
├── test/
│   └── widget_test.dart
├── docs/
│   ├── README.md
│   ├── screenshot_mobile.png   # ditambahkan setelah pengujian
│   └── screenshot_tablet.png   # ditambahkan setelah pengujian
├── RUBRIK_CHECKLIST.md
├── pubspec.yaml
└── README.md
```

## Dokumentasi Tampilan

Tangkapan layar harus dibuat sendiri setelah aplikasi dijalankan:

- `docs/screenshot_mobile.png` — tampilan pada emulator ponsel mode portrait.
- `docs/screenshot_tablet.png` — tampilan pada emulator tablet.

Lihat panduan rinci di [`docs/README.md`](docs/README.md).

## Catatan Responsivitas

- `SingleChildScrollView` mengakomodasi layar dengan tinggi terbatas.
- `ConstrainedBox(maxWidth: 640)` membatasi lebar konten pada layar tablet.
- `Expanded` mengatur pembagian ruang horizontal; teks tertentu menggunakan `maxLines` dan `TextOverflow.ellipsis`.

## Pengumpulan

Unggah seluruh proyek Flutter beserta dua screenshot asli ke repository **GitHub/GitLab publik**, lalu kirimkan **satu tautan repository** melalui LMS sesuai instruksi dosen.
