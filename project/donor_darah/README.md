# Donor Darah untuk Android

Aplikasi Flutter untuk pendonor dan pemohon dari institusi. Petugas bekerja melalui admin Filament di website Laravel. FastAPI menerbitkan JWT dan mengakses MariaDB website. Dalam mode website, pendaftaran, pengajuan, profil, status, jadwal, dan stok menggunakan data dari instalasi Laravel yang dipilih.

Untuk langkah uji di HP, identitas APK dan SHA-1 Google, buka **UJI.md**. Tampilan empat layar tersedia di **Tampilan-Android.png**.

## Memasang proyek lengkap pada satu folder

1. Ekstrak ZIP di folder sementara, misalnya **C:\Data\Downloads\DonorDarah-Android-Studio-Otomatis**.
2. Tutup Android Studio, CMD, dan File Explorer yang sedang membuka proyek lama.
3. Dari hasil ekstraksi, buka folder **DonorDarah**, lalu klik dua kali **Pasang-Proyek-Android-Studio.cmd**.
4. Installer mencadangkan folder lama dan memasang semua komponen ke **C:\Users\Rizqi\pemmob\project\donor_darah**. Jika ditanya apakah proyek akan dibuka, pilih **Y**.

Setelah pemasangan, folder tersebut langsung menjadi root Flutter yang dibuka Android Studio. Susunan pentingnya sebagai berikut.

```text
donor_darah\
  android\                 konfigurasi Android
  lib\                     source Flutter
  test\                    tes Flutter
  backend\                 FastAPI, JWT, SQLAlchemy, dan Alembic
  integrasi\               penghubung Laravel, Filament, dan Nginx
  pubspec.yaml             konfigurasi Flutter
  compose.mobile.yml       layanan API dan pengirim email
  DonorDarah-Website-Uji.apk
  Verifikasi-Proyek-Windows.cmd
  Mulai-Website-dan-HP.cmd
```

Folder **mobile** hanya ada pada paket sumber sebagai bahan installer. Setelah dipasang, isinya dipindahkan ke root **donor_darah**, sehingga semua file yang dipakai tersedia pada satu lokasi.

## Pasang dan uji di HP lewat Windows

Nyalakan Docker dan website Laravel yang biasa dipakai. Aktifkan USB debugging di HP, sambungkan kabel data, lalu izinkan komputer di layar HP. Dari **C:\Users\Rizqi\pemmob\project\donor_darah**, klik dua kali **Mulai-Website-dan-HP.cmd**. Skrip memakai distro WSL default, mencari proyek website yang sedang aktif, memeriksa sambungan database, lalu memasang APK uji. Jika ada beberapa proyek atau lokasi Docker tidak terbaca, masukkan path WSL proyek website saat diminta. HP langsung membuka halaman masuk. Gunakan akun pendonor atau institusi dari website. Pada pemakaian berikutnya cukup jalankan **Coba-HP-Windows.cmd** selama website dan API aktif. Untuk distro WSL yang berbeda dari default, ikuti langkah manual di bawah melalui terminal distro website.

## Menghubungkan website lokal di WSL

1. Gunakan proyek lengkap di `C:\Users\Rizqi\pemmob\project\donor_darah`. Simpan folder tersebut di tempat tetap karena kontainer pengirim email menggunakannya.
2. Di terminal **WSL**, masuk ke folder website lama yang berisi **docker-compose.yml** dan **src/artisan**. Jalankan dua perintah berikut.

```bash
docker compose up -d
bash "/mnt/c/Users/Rizqi/pemmob/project/donor_darah/Hubungkan-Website.sh" "$PWD"
```

Skrip memeriksa tabel dan peran Laravel, menambahkan tabel milik mobile melalui Alembic, memasang akses lampiran untuk Filament, dan memulai layanan API serta pengirim email. Kunci API dan email dibuat pada pemasangan pertama dan disimpan dengan akses terbatas di WSL. Website tetap memakai migrasi Laravel untuk tabel bisnisnya. Jika kode web sudah diubah dan patch lampiran berbenturan, skrip menampilkan file yang perlu dibandingkan sebelum perubahan diterapkan.

3. Di **CMD Windows**, periksa API.

```bat
curl.exe -fsS http://127.0.0.1:18080/health
curl.exe -fsS http://127.0.0.1:18080/ready
```

Hasil yang diharapkan memuat `"mode":"website"` dan `"ready":true`. Jika WSL berhasil mengakses alamat ini tetapi CMD gagal, periksa integrasi Docker Desktop untuk distro WSL serta penerusan port localhost dari WSL ke Windows. Email verifikasi dan pemulihan memakai mailer Laravel. Pada konfigurasi `log`, pesan masuk ke log Laravel. Mailer yang mengirim ke alamat uji akan mengikuti pengaturan penerima website.

## Menjalankan di HP atau Android Studio

**HP fisik.** Aktifkan USB debugging, sambungkan satu HP melalui kabel data, izinkan komputer di layar HP. APK uji dan **Coba-HP-Windows.cmd** berada di folder yang sama. Klik dua kali skrip tersebut. Skrip memeriksa API website di Windows, meneruskan port 18080 melalui USB, memasang APK, dan membuka aplikasi. Jika APK belum ada, skrip mencoba membangunnya dari source Flutter. HP langsung membuka halaman masuk. Gunakan akun pendonor atau institusi dari website. Sambungkan kembali dengan skrip bila kabel atau perangkat terputus.

**Emulator.** Di Android Studio buka folder **C:\Users\Rizqi\pemmob\project\donor_darah** yang berisi **pubspec.yaml**. Pilih emulator, jalankan **lib/main.dart**, dan aplikasi akan memilih alamat emulator secara otomatis. Alamat API untuk Android Emulator adalah `http://10.0.2.2:18080`. Untuk HP melalui USB gunakan `http://127.0.0.1:18080`.

**Pemeriksaan source.** Jalankan **Verifikasi-Proyek-Windows.cmd** dari root proyek. Perintah ini memeriksa struktur, menjalankan `flutter doctor`, `flutter analyze`, dan seluruh tes Flutter. Jika API website sedang aktif, kesiapan koneksi juga diperiksa.

**Demo terpisah.** Mulai-Demo-Windows.cmd menjalankan simulasi SQLite pada port 8000. Untuk emulator gunakan `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`. Untuk HP uji gunakan `adb -d reverse tcp:8000 tcp:8000` dan `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000`. Akun demo hanya ada pada data simulasi.

## Membuktikan koneksi di laptop sendiri

- Di Filament, publikasikan satu jadwal uji dengan lokasi aktif, kuota tersedia, dan masa pendaftaran yang terbuka. Masuk di HP dengan akun pendonor website yang sudah terverifikasi. Cari judul atau kota jadwal, isi skrining, dan simpan nomor pendaftaran.
- Di menu pendaftaran donor Filament, cari nomor yang sama dan setujui. Tarik halaman Riwayat pada HP untuk memuat status **Disetujui**.
- Untuk pemohon, pakai akun institusi terverifikasi. Kirim pengajuan dan lampiran uji. Petugas berizin dapat membaca pengajuan dan mengunduh lampiran dari Filament. Setelah ditinjau, muat ulang pengajuan di HP.
- Akun staf memakai panel web. Link kebijakan privasi dan permintaan penghapusan akun dapat dikonfigurasi saat membuat build publik.

## Rilis publik

APK uji menggunakan kompilasi release dengan ID `id.donordarah.mobile.uji`, nama **Donor Darah Uji 1.1**, dan tanda tangan pengujian. Aplikasi Android Studio memakai ID `id.donordarah.mobile.dev` agar keduanya dapat dipasang bersamaan. Untuk membangun ulang APK uji dari root proyek, jalankan `flutter build apk --release --dart-define=DONOR_UJI_WSL=true`. Uji USB bekerja selama laptop, Docker, dan kabel tersedia. Distribusi ke masyarakat memerlukan API dan website pada hosting yang dapat dijangkau melalui HTTPS, mailer operasional, serta konfigurasi akses database, pencadangan, dan pemantauan oleh pengelola.

Untuk build publik, tentukan application ID milik klien. Siapkan keystore klien secara privat dan file **android/key.properties** dengan `storeFile`, `storePassword`, `keyAlias`, dan `keyPassword`. Dari root proyek, jalankan perintah berikut setelah mengganti tiga URL dengan alamat yang benar. Alamat `.invalid` hanya menunjukkan format.

```bat
flutter analyze
flutter test
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.domain-klien.invalid --dart-define=PRIVACY_URL=https://domain-klien.invalid/privasi --dart-define=ACCOUNT_REQUEST_URL=https://domain-klien.invalid/hapus-akun
```

Dari CMD Windows, pemeriksaan dan pembuatan bundle yang sama dapat dijalankan sekaligus dari folder DonorDarah dengan `Build-Rilis-Windows.cmd "URL_API" "URL_PRIVASI" "URL_PENGHAPUSAN"`. Gunakan URL HTTPS aktif.

Berkas AAB berada di **build/app/outputs/bundle/release/app-release.aab**. Uji build rilis terhadap server pengujian yang setara produksi sebelum menerbitkannya. Tinjau juga izin akses lampiran, prosedur penghapusan akun, pengiriman email ke kotak masuk sungguhan dan kemampuan memulihkan cadangan.

### Reverse proxy pada server

Contoh di **integrasi/nginx-api.conf.example** dan **integrasi/compose.nginx.yml** menggunakan Nginx milik website. Pada server milik pengelola, siapkan DNS untuk subdomain API, sertifikat yang cocok, serta file konfigurasi Nginx dengan nama domain dan lokasi sertifikat yang benar. Konfigurasi contoh menutup port database dan API dari host. Nginx menerima HTTPS dan meneruskan permintaan melalui jaringan privat. Jika subnet contoh **172.30.49.0/28** sudah digunakan, atur **DONOR_PROXY_SUBNET** dan **DONOR_NGINX_IP** ke subnet serta alamat yang tersedia.

Setelah pemasangan integrasi pada server dan konfigurasi sertifikat, jalankan perintah berikut dari folder website pada server tersebut. Ganti dua path pada baris pertama dan kedua. Gunakan rilis Docker Compose yang mendukung `!reset` dan jalankan pemeriksaan konfigurasi sebelum mengaktifkannya.

```bash
export DONOR_MOBILE_DIR="/lokasi/paket/DonorDarah"
export DONOR_NGINX_CONF="/lokasi/konfigurasi/donor-mobile.conf"
state="${XDG_CONFIG_HOME:-$HOME/.config}/donordarah/$(printf '%s' "$(pwd -P)" | sha256sum | cut -c1-16)"
export DONOR_ENV_FILE="$state/api.env" DONOR_MAIL_ENV="$state/mail.env"
export DONOR_PHP_IMAGE="$(docker inspect --format '{{.Config.Image}}' "$(docker compose ps -q php)")"
stack=(docker compose -f docker-compose.yml -f "$DONOR_MOBILE_DIR/compose.mobile.yml" -f "$DONOR_MOBILE_DIR/integrasi/compose.nginx.yml")
"${stack[@]}" config --quiet
```

Aktifkan konfigurasi dalam jadwal deploy pengelola dengan `"${stack[@]}" up -d`. Perubahan port database dapat membuat Compose membuat ulang kontainer database dengan volume data website. Pastikan cadangan dapat dipulihkan dan periksa layanan lain yang mengandalkan port lama. Periksa `/health` dan `/ready` melalui alamat HTTPS API yang akan dimasukkan saat build Android.

## Akun dan verifikasi

Saat membuat akun dengan email, isi profil, lalu ketuk **Daftar**. FastAPI membuat akun dan mengirim kode melalui mailer website. Aplikasi langsung menampilkan kolom enam digit. Jika pengguna keluar sebelum verifikasi, masuk lagi dengan email dan sandi untuk melanjutkan. Untuk mengganti kata sandi, ketuk **Lupa kata sandi?**, isi email, lalu **Kirim kode ke email**.

## Aktifkan Google untuk HP uji

1. Di Google Auth Platform, siapkan layar persetujuan dan OAuth client bertipe **Android**. Gunakan package name `id.donordarah.mobile.uji` dan SHA-1 sertifikat APK uji. Untuk melihat SHA-1 pada CMD, jalankan `"%LOCALAPPDATA%\Android\sdk\build-tools\37.0.0\apksigner.bat" verify --print-certs DonorDarah-Website-Uji.apk` dari folder proyek. Sesuaikan nomor build-tools jika berbeda. Untuk Android Studio buat client Android tersendiri untuk `id.donordarah.mobile.dev` dengan SHA-1 kunci debug laptop (jalankan `gradlew.bat signingReport` dari folder `android`). Saat rilis di Google Play, daftarkan `id.donordarah.mobile` dengan SHA-1 dari **app signing certificate**.
2. Jika login Google website sudah aktif, skrip mengambil **Web client ID** publik dari konfigurasi Laravel. Gunakan proyek Google yang sama untuk client Android. Jika Web client ID belum tersedia atau perlu diganti, buat OAuth client bertipe **Web application**. Di root proyek yang sudah terpasang, buat **google-client-id.txt** berisi satu baris Web client ID berakhiran `.apps.googleusercontent.com`. Saat statusnya *Testing*, tambahkan alamat pengguna uji pada Google Auth Platform.
3. Jalankan kembali **Mulai-Website-dan-HP.cmd**. Buka ulang halaman masuk di HP. Tombol Google pada halaman masuk dan daftar muncul saat API mengumumkan Google aktif. Untuk menonaktifkannya, kosongkan file tersebut dan jalankan kembali skrip.
4. Pendonor yang sudah menautkan Google di website dapat langsung masuk menggunakan akun Google yang sama. Akun Google baru melengkapi profil. Pemilik akun website yang sudah ada mengonfirmasi kata sandi sebelum menautkan Google. Jika Google tidak mengelola alamat email tersebut, akun baru melanjutkan verifikasi kode email. Persetujuan institusi dikelola petugas Filament.

Jika mengoperasikan FastAPI sendiri, isi `GOOGLE_WEB_CLIENT_ID` pada environment backend. Untuk memeriksa, buka `http://127.0.0.1:18080/v1/auth/providers` di laptop. Nilai `null` berarti opsi Google dinonaktifkan.

## Kode dan pengujian

Root proyek berisi Flutter dengan Provider dan repository. Folder **backend** berisi FastAPI, SQLAlchemy, JWT, migrasi Alembic khusus tabel mobile, dan tes API. Folder **integrasi** berisi perubahan Filament, pengiriman email melalui Laravel, dan contoh reverse proxy Nginx. **integrasi/uji** berisi pemeriksaan lintas aplikasi untuk pemasangan QA dengan database khusus `donor_qa_website` dan `APP_ENV=testing`.
