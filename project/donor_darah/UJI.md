# Uji Donor Darah 1.1 pada HP

Buka Docker Desktop dan jalankan website Laravel di WSL. Gunakan folder website yang biasa dipakai masuk ke Filament.

1. Ekstrak paket lengkap ke Downloads. Tutup Android Studio dan jendela yang memakai proyek lama. Klik **Pasang-Proyek-Android-Studio.cmd** dari folder hasil ekstraksi. Skrip menyimpan proyek lama sebagai cadangan.
2. Sambungkan satu HP Android melalui kabel data. Aktifkan **USB debugging** dan izinkan komputer pada layar HP.
3. Buka **C:\Users\Rizqi\pemmob\project\donor_darah** dan jalankan **Mulai-Website-dan-HP.cmd**. Skrip menghubungkan API website, memeriksa kesiapan, memasang APK dan membuka layar masuk. Skrip **Coba-HP-Windows.cmd** dapat dipakai kembali saat API sudah berjalan.

Untuk menguji perubahan admin, buat satu jadwal uji yang sudah dipublikasikan, memiliki kuota dan sedang menerima pendaftaran. Gunakan akun pendonor website di HP. Buka **Jadwal**, ketuk **Daftar donor**, isi formulir, lalu catat nomor pendaftaran. Di Filament, setujui nomor yang sama, lalu muat ulang **Riwayat** di HP. Statusnya harus berubah menjadi **Disetujui**.

## Identitas APK dan login Google

| Pengaturan | Nilai untuk APK terlampir |
| --- | --- |
| Aplikasi | Donor Darah Uji 1.1 |
| Package name OAuth Android | `id.donordarah.mobile.uji` |
| Versi Android | `1.1.0-uji` (versionCode 3) |
| SHA-1 sertifikat untuk OAuth Android | `E7:1F:89:E8:90:4D:BE:36:27:EE:D2:72:0D:8F:93:06:0E:5A:B0:7B` |
| SHA-256 berkas APK untuk pemeriksaan unduhan | `359f0700c2c9396fe3b65008b68ceafc73da6b9e720c1bc308008dd7d5c5166f` |

Daftarkan pasangan **package name + SHA-1 sertifikat** di project Google yang dipakai website. Skrip mengambil Web client ID dari konfigurasi Laravel jika tersedia. Untuk menyediakan Web client ID sendiri, tulis satu baris ID tersebut ke **google-client-id.txt** di root proyek terpasang dan jalankan kembali **Mulai-Website-dan-HP.cmd**. Jika aplikasi Google berada pada status *Testing*, tambahkan email penguji. Buka kembali aplikasi. Tombol **Masuk dengan Google** dan **Daftar dengan Google** tersedia ketika FastAPI telah menerima konfigurasi Google. Petunjuk Android Studio dan Google Play ada di README.md.

Jika membangun ulang APK di laptop, gunakan SHA-1 sertifikat APK hasil build tersebut.

Untuk verifikasi email, daftar memakai alamat yang bisa kamu akses. Aplikasi langsung membuka formulir kode. Saat mailer Laravel disetel ke `log`, kode uji berada di log Laravel. Saat mailer memakai SMTP, buka kotak masuk alamat pendaftaran.

## Cakupan pemeriksaan

Pemeriksaan pada kode yang disertakan menghasilkan hasil berikut.

| Pemeriksaan | Hasil |
| --- | --- |
| Analisis statis Flutter | Lulus |
| Flutter dengan layanan demo dan uji antarmuka | 16 tes lulus |
| Klien Flutter dengan FastAPI, MariaDB dan aksi Filament | 1 tes integrasi lulus secara terpisah |
| FastAPI pada MariaDB | 15 tes lulus, termasuk pendaftaran bersamaan saat kuota tinggal satu |
| Alur pendonor dan institusi pada skema website | Nomor pendaftaran, persetujuan, akses lampiran, dan bukti PDF berhasil diperiksa |

Keempat layar di bawah dirender dari widget aplikasi pada lebar 360 dp dengan data contoh. Urutannya adalah masuk, pemulihan akun, jadwal, dan ubah profil.

![Empat layar aplikasi Android](Tampilan-Android.png)

APK ini memakai koneksi lokal melalui USB untuk menguji website. Sertifikat dan konfigurasi untuk distribusi publik disiapkan oleh pemilik aplikasi. Pengujian integrasi menggunakan salinan kode website dan database uji terpisah. Persetujuan OAuth interaktif, pengiriman ke kotak masuk sungguhan, dan pemasangan USB dari laptop Windows milik pengelola perlu dicoba di perangkat pengelola.

