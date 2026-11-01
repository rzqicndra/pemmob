# DonorDarah Mobile — UI/UX Flutter (Dart)

Prototype antarmuka **Android Flutter** yang diadaptasi dari ZIP Stitch `stitch_donordarah_ui_design_system (1).zip`. Tujuannya menerjemahkan konsep desktop + mockup mobile menjadi navigasi dan widget Flutter untuk **Pendonor** dan **Pemohon Donor**.

> **Status: UI prototype dengan data lokal.** Ini bukan hasil build APK dan belum memakai autentikasi, REST API, MariaDB, notifikasi push, layanan pengiriman, akses lokasi, atau dokumen PDF asli. Aksi menyimpan formulir hanya mengubah data simulasi selama aplikasi masih berjalan; data hilang setelah restart. Teks kesehatan pada skrining adalah contoh UI, **bukan penilaian kelayakan donor**.

## Cara menjalankan di Android Studio (Windows)

1. Pastikan Flutter SDK, Android Studio, Android SDK, emulator/ponsel Android, dan plugin Flutter & Dart sudah terpasang.
2. Ekstrak arsip ini ke folder, misalnya `C:\Projects\donordarah_flutter_mobile_ui`.
3. Di terminal pada root project, jalankan:

   ```powershell
   flutter doctor
   flutter create . --platforms=android
   flutter pub get
   flutter run
   ```

4. Buka folder tersebut sebagai project di **Android Studio**, pilih emulator atau ponsel, lalu jalankan `lib/main.dart`.
5. Login hanya prototipe: pilih **Pendonor** atau **Pemohon**, lalu tekan **Masuk ke Prototype**. Kolom email/password tidak melakukan autentikasi.

`flutter create` dibutuhkan karena kode awal yang dikemas mencakup bagian Flutter (lib, tema, assets, pubspec, test), bukan boilerplate native Android yang bergantung pada versi SDK lokal.

## Halaman yang tersedia

| Pengguna | Navigasi & halaman | Sumber rancangan Stitch |
|---|---|---|
| Pendonor | Beranda; status; dampak; jadwal | dashboard_pendonor_donordarah |
| Pendonor | Daftar jadwal + pencarian/filter | jadwal_donor_donordarah |
| Pendonor | Pendaftaran 3 langkah + skrining | daftar_donor_donordarah, form_pendaftaran_donor_donordarah |
| Pendonor | Riwayat & detail pendaftaran | riwayat_pendaftaran_1/2, detail_pendaftaran_1/2 |
| Pendonor | Profil dan pengaturan | profil_donordarah, profil_pendonor_donordarah |
| Pemohon | Dashboard + ringkasan | dashboard_pemohon_donor_donordarah_1/2/3 |
| Pemohon | Daftar, detail, formulir pengajuan | daftar_pengajuan, detail_pengajuan, form_pengajuan_1/2 |
| Pemohon | Riwayat & detail distribusi | riwayat_distribusi, detail_distribusi |
| Pemohon | Notifikasi & profil | dashboard_pemohon_donor_donordarah_1, profil |
| Bersama | Login pemilih role | masuk_donordarah |

Layar **surat_jalan_distribusi_donordarah_print** adalah dokumen/print di desain sumber; pada prototype disiapkan titik integrasi tombol PDF, tetapi berkas PDF belum dihasilkan.

## Design tokens yang dipertahankan

- Warna utama: `#76001C`, merah identitas `#991B2F`, aksi `#C52A3D`.
- Latar: `#FAF9F7`, kartu `#FFFFFF`, border `#E6E3DF`.
- Radius kartu 16dp, tombol 12dp, sistem spasi kelipatan 8dp.
- Font **Plus Jakarta Sans** melalui paket `google_fonts` (pertama kali menjalankan mungkin memerlukan akses internet untuk font).
- Navigasi **bottom navigation** untuk masing-masing role; komponen form satu kolom dan progress bertahap agar muat pada layar smartphone.

## Rencana integrasi Laravel 12 + Filament V3

Disarankan **tetap menggunakan backend website yang sama** dan menyediakan REST API terlindungi Laravel Sanctum untuk Flutter. Endpoint berikut adalah **kebutuhan API yang diusulkan** (bukan endpoint yang sudah dipastikan tersedia):

| Modul | Operasi API yang dibutuhkan |
|---|---|
| Autentikasi | login, logout, profil aktif, refresh/revoke sesi sesuai strategi token |
| Pendonor | baca/update profil, daftar/filter jadwal, buat pendaftaran dengan skrining, status & riwayat |
| Pemohon | baca/update profil, buat & baca pengajuan, baca rincian alokasi, distribusi dan PDF berizin |
| Data publik | lokasi/jadwal kegiatan dan stok agregat sesuai kebijakan publikasi |

### Aturan keamanan minimal

- Gunakan HTTPS, token tersimpan aman di perangkat, backend validasi role/kepemilikan setiap resource.
- **Jangan** hubungkan Flutter langsung ke MariaDB dan jangan menyimpan password database di aplikasi.
- Data skrining kesehatan dan dokumen pengajuan adalah informasi sensitif: minimalkan data tersimpan lokal dan terapkan otorisasi download dokumen.
- Endpoint registrasi & alokasi perlu validasi transaksi/kuota server untuk mencegah pendaftaran ganda dan race condition.
- Perubahan tanggal, stok, status harus selalu mengacu respons backend, bukan data UI simulasi.

## Struktur file

```
lib/
  main.dart                 # Entry point
  core/app_theme.dart      # Design tokens dan ThemeData
  data/demo_data.dart      # Model dan state simulasi
  widgets/ui.dart          # Komponen UI reusable
  screens/login_screen.dart
  screens/main_shell.dart
  screens/donor_screens.dart
  screens/request_screens.dart
assets/reference/logo.png     # Aset logo dari Stitch
```

## Yang belum dikerjakan

- Implementasi REST API Laravel dan penggantian `DemoRepository` dengan API repository asli.
- Autentikasi Google yang sesuai dengan Android OAuth dan session lifecycle.
- Upload dokumen medis, unduh PDF asli, notifikasi push, peta, aksesibilitas, dan pengujian perangkat nyata.
- Integrasi fitur petugas & super admin tetap menggunakan **Filament V3 website** (bukan aplikasi mobile).

## Test

```powershell
flutter test
flutter analyze
```

> Kode disusun untuk Flutter/Dart modern, tetapi SDK Flutter tidak tersedia di lingkungan penyusunan ini. Karena itu, build, `flutter analyze`, dan pengujian emulator belum dijalankan di sini. Jalankan perintah di atas di komputer Anda sebelum menggunakan lebih lanjut.
