# TabungKu — Praktikum Flutter Pertemuan 7

## Mini Proyek Terpadu: To-Do List dan Manajemen Keuangan

TabungKu merupakan aplikasi mobile berbasis **Flutter (Dart)** yang dikembangkan sebagai tugas praktikum Flutter Fundamental Pertemuan 7. Proyek ini mengintegrasikan materi Pertemuan 1–6 menjadi sebuah aplikasi yang menggabungkan pengelolaan kegiatan harian (*To-Do List*) dengan pencatatan pemasukan dan pengeluaran.

Aplikasi ini bertujuan membantu pengguna mengatur aktivitas sehari-hari sekaligus memantau kondisi keuangan dan target tabungan harian.

## 1. Tujuan Praktikum

Tujuan pengembangan aplikasi TabungKu adalah:

1. Mengimplementasikan konsep widget dan layout Flutter.
2. Menerapkan form input beserta validasi data.
3. Mengelola perubahan tampilan menggunakan state.
4. Mengimplementasikan operasi CRUD dengan database SQLite.
5. Menggunakan `shared_preferences` untuk menyimpan pengaturan aplikasi.
6. Mengimplementasikan navigasi menggunakan `NavigationBar` dan named routes.
7. Membuat laporan keuangan menggunakan query agregasi SQL.
8. Menggunakan animasi untuk menampilkan perkembangan target tabungan.
9. Mengintegrasikan seluruh materi menjadi aplikasi mobile yang dapat dijalankan.

## 2. Teknologi yang Digunakan

| Teknologi | Keterangan |
|---|---|
| Flutter | Framework pengembangan aplikasi mobile |
| Dart | Bahasa pemrograman utama |
| Android Studio | IDE pengembangan dan pengujian |
| SQLite | Database lokal untuk menyimpan kegiatan |
| sqflite | Package Flutter untuk mengakses SQLite |
| shared_preferences | Penyimpanan preferensi pengguna |
| StatefulWidget | Mengelola perubahan state pada halaman |
| ValueNotifier | Sinkronisasi perubahan data antarlayar |
| Material Design 3 | Komponen antarmuka aplikasi |

## 3. Fitur Aplikasi

### 3.1. Daftar Kegiatan Harian

Halaman **Hari Ini** digunakan untuk menampilkan kegiatan berdasarkan tanggal saat ini.

Fitur yang tersedia:

- Menambahkan kegiatan baru.
- Mengubah informasi kegiatan.
- Menghapus kegiatan dengan dialog konfirmasi.
- Menandai kegiatan yang telah selesai.
- Menampilkan jumlah kegiatan selesai dan keseluruhan kegiatan.
- Menampilkan ringkasan keuangan harian.

### 3.2. Form Kegiatan

Pengguna dapat mencatat aktivitas dengan informasi berikut:

- Nama kegiatan.
- Tanggal kegiatan.
- Jenis keuangan.
- Nominal uang.
- Kategori pengeluaran.

Jenis keuangan dibagi menjadi tiga:

1. **Tidak Melibatkan Uang:** Kegiatan tanpa transaksi keuangan.
2. **Pemasukan:** Kegiatan yang menghasilkan uang.
3. **Pengeluaran:** Kegiatan yang membutuhkan biaya.

Validasi diterapkan untuk memastikan nama kegiatan tidak kosong dan nominal pemasukan atau pengeluaran lebih besar dari nol.

### 3.3. Manajemen Keuangan

Aplikasi menghitung total pemasukan, pengeluaran, dan tabungan berdasarkan kegiatan yang tercatat.

Rumus perhitungan:

`Tabungan Harian = Total Pemasukan - Total Pengeluaran`

Perhitungan mencakup seluruh kegiatan pada tanggal yang dipilih, baik yang telah selesai maupun yang belum selesai, sesuai aturan bisnis Modul 7.

### 3.4. Laporan Keuangan

Halaman **Laporan** menyediakan:

- Pemilihan tanggal laporan.
- Jumlah kegiatan dan kegiatan yang selesai.
- Total pemasukan harian.
- Total pengeluaran harian.
- Tabungan bersih.
- Pengeluaran berdasarkan kategori.
- Ringkasan keuangan tujuh hari terakhir.

Perhitungan laporan menggunakan query agregasi SQLite seperti `COUNT`, `SUM`, `GROUP BY`, `CASE WHEN`, dan `COALESCE`.

### 3.5. Target Tabungan

Pengguna dapat menentukan target menabung harian.

Target awal aplikasi adalah **Rp20.000**.

Aplikasi menampilkan indikator progres beranimasi untuk menunjukkan pencapaian target.

Apabila tabungan mencapai target, aplikasi menampilkan pesan apresiasi. Apabila pengeluaran lebih besar daripada pemasukan, aplikasi menampilkan peringatan tabungan negatif.

### 3.6. Pengaturan Aplikasi

Halaman **Pengaturan** menyediakan:

- Pengaturan mode terang dan gelap.
- Pemilihan warna tema.
- Pengaturan target tabungan harian.

Pengaturan disimpan menggunakan `shared_preferences` sehingga tetap tersedia ketika aplikasi ditutup dan dibuka kembali.

## 4. Fitur Pengembangan Lanjutan

Mengacu pada ketentuan Modul 7, proyek ini memilih dua fitur tambahan.

### 4.1. Pencarian dan Filter Kegiatan

Pengguna dapat mencari kegiatan berdasarkan nama atau kategori serta memfilter berdasarkan jenis keuangan.

Pencarian diimplementasikan menggunakan query SQLite `LIKE` dan `WHERE`.

Pada implementasi antarmuka, digunakan debounce untuk mengurangi pemanggilan query saat pengguna mengetik.

### 4.2. Salin Laporan ke Clipboard

Pengguna dapat menyalin hasil laporan keuangan dalam bentuk teks menggunakan `Clipboard`.

Informasi yang disalin meliputi ringkasan keuangan, pengeluaran per kategori, dan tabungan tujuh hari terakhir.

## 5. Struktur Folder

```text
tugas7/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   └── kegiatan.dart
│   ├── data/
│   │   └── db_helper.dart
│   ├── state/
│   │   └── pengaturan.dart
│   ├── utils/
│   │   └── format.dart
│   ├── widgets/
│   │   ├── ringkasan_card.dart
│   │   └── kegiatan_tile.dart
│   └── pages/
│       ├── shell_page.dart
│       ├── beranda_page.dart
│       ├── form_kegiatan_page.dart
│       ├── laporan_page.dart
│       └── pengaturan_page.dart
├── test/
│   ├── kegiatan_test.dart
│   ├── format_test.dart
│   └── widget_test.dart
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

Struktur proyek memisahkan model, database, state, utilitas, widget, dan halaman untuk mempermudah pengembangan serta pemeliharaan kode.

## 6. Rancangan Database

Aplikasi menggunakan database SQLite dengan tabel `kegiatan`.

| Kolom | Tipe Data | Keterangan |
|---|---|---|
| id | INTEGER | Primary Key, Auto Increment |
| judul | TEXT | Nama kegiatan |
| tanggal | TEXT | Tanggal berformat yyyy-MM-dd |
| selesai | INTEGER | Status kegiatan, 0 atau 1 |
| tipe | TEXT | tanpa, pemasukan, pengeluaran |
| nominal | INTEGER | Nominal dalam Rupiah |
| kategori | TEXT | Kategori pengeluaran |

Data kegiatan disimpan secara lokal sehingga tetap tersedia setelah aplikasi ditutup.

## 7. Alur Kerja Aplikasi

1. Pengguna membuka aplikasi dan masuk ke halaman Hari Ini.
2. Aplikasi mengambil daftar kegiatan dan ringkasan keuangan dari SQLite.
3. Pengguna dapat menambahkan kegiatan melalui form.
4. Data yang valid disimpan ke database.
5. `ValueNotifier` memberi notifikasi perubahan data.
6. Halaman yang membutuhkan data memuat ulang informasi dari database.
7. Pengguna dapat melihat laporan keuangan dan perkembangan target tabungan.
8. Preferensi tampilan dan target disimpan melalui `shared_preferences`.

## 8. Cara Menjalankan

### Persyaratan

- Flutter SDK.
- Dart SDK.
- Android Studio.
- Android Emulator atau perangkat Android.
- Dependensi yang tercantum dalam `pubspec.yaml`.

### Instalasi dan Menjalankan Proyek

Buka proyek `tugas7` melalui Android Studio.

Jalankan perintah berikut di terminal proyek:

```bash
flutter pub get
```

Periksa format source code:

```bash
dart format lib test
```

Lakukan analisis kode:

```bash
flutter analyze
```

Jalankan pengujian:

```bash
flutter test
```

Jalankan aplikasi pada emulator atau perangkat Android:

```bash
flutter run
```

File utama aplikasi berada pada:

`lib/main.dart`

## 9. Skenario Pengujian

Modul 7 menetapkan sepuluh skenario pengujian yang harus diperiksa sebelum demonstrasi.

| No. | Skenario Pengujian | Hasil yang Diharapkan |
|---|---|---|
| 1 | Menambahkan kegiatan tanpa uang | Kegiatan muncul dan ringkasan uang tidak berubah |
| 2 | Menambahkan pemasukan Rp50.000 | Pemasukan dan tabungan bertambah |
| 3 | Menambahkan pengeluaran Rp15.000 | Pengeluaran bertambah dan kategori tercatat |
| 4 | Mengisi nama kosong atau nominal tidak valid | Validasi menolak penyimpanan |
| 5 | Menandai dua kegiatan selesai | Jumlah selesai berubah dan judul tercoret |
| 6 | Mengubah nominal kegiatan | Ringkasan dan laporan diperbarui |
| 7 | Menghapus kegiatan | Dialog konfirmasi berfungsi |
| 8 | Menambahkan kegiatan tanggal sebelumnya | Muncul pada laporan tanggal terkait |
| 9 | Mengubah pengaturan dan membuka ulang aplikasi | Pengaturan tetap tersimpan |
| 10 | Membuat pengeluaran melebihi pemasukan | Peringatan tabungan negatif muncul |

**Status Pengujian:** Hasil uji akhir perlu dicatat setelah aplikasi dijalankan dan diperiksa pada emulator Android.

## 10. Dokumentasi Tampilan

Sesuai ketentuan Modul 7, dokumentasi aplikasi minimal terdiri atas enam screenshot:

1. Halaman Hari Ini.
2. Form kegiatan dengan pesan validasi.
3. Halaman Laporan.
4. Halaman Pengaturan.
5. Tampilan Mode Gelap.
6. Tampilan Tabungan Negatif.

Screenshot dilampirkan setelah pengujian aplikasi selesai.

## 11. Kesimpulan

Melalui praktikum Pertemuan 7, konsep dasar Flutter yang telah dipelajari pada pertemuan sebelumnya diintegrasikan ke dalam aplikasi TabungKu.

Proyek ini menerapkan penggunaan widget, pengelolaan state, validasi form, penyimpanan SQLite, query agregasi SQL, preferensi pengguna, navigasi, dan animasi.

Dengan pengembangan aplikasi ini, mahasiswa dapat memahami proses membangun aplikasi mobile yang menggabungkan pengelolaan aktivitas harian dan pencatatan keuangan dalam satu sistem.

## 12. Referensi

- Modul Praktikum Flutter Fundamental — Pertemuan 7.
- Materi Praktikum Flutter Fundamental Pertemuan 1–6.
