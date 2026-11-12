DONORDARAH MOBILE — MOCKUP FIGMA UTS

ISI PAKET
- manifest.json + code.js: Plugin lokal Figma untuk membuat 14 layar mockup sebagai frame, shape, dan teks yang dapat diedit.
- svg/: 14 desain SVG yang dapat diseret langsung ke canvas Figma.
- preview/: gambar preview setiap layar.
- DonorDarah_Mockup_Overview.png: gambaran seluruh desain.
- mockup_schema.json: metadata struktur desain.

CARA TERBAIK: MOCKUP DENGAN LAYER EDITABLE
1. Ekstrak seluruh folder DonorDarah_Figma_UTS_Mockup.
2. Buka Figma desktop dan pilih file Figma Design yang ingin Anda gunakan.
3. Buka menu Plugins > Development > Import plugin from manifest...
4. Pilih file manifest.json di dalam folder ini.
5. Kembali ke file Figma. Pilih Plugins > Development > DonorDarah Mobile UTS Mockup Builder.
6. Plugin membuat 14 frame ukuran 390 x 844 dengan teks dan bentuk editable.
7. Atur ulang frame sesuai kebutuhan. Simpan otomatis ke Figma.

ALTERNATIF CEPAT (TANPA PLUGIN)
Tarik file .svg dari folder svg ke canvas Figma satu per satu.
Catatan: Pada impor SVG, representasi font/teks dapat berbeda-beda. Cara plugin di atas menghasilkan layer TEXT sungguhan.

PENTING
- Desain ini mockup UI/UX, bukan aplikasi yang terhubung database dan API.
- Dibuat dari design system Stitch dan struktur prototype Flutter yang sudah ada.
- Warna utama: #76001C. Font: Plus Jakarta Sans (fallback Inter jika tidak tersedia).
- Frame disusun untuk Pendonor dan Pemohon; panel Petugas/Super Admin tetap di web Filament.
- Tombol di Figma tidak otomatis berfungsi; sambungan prototype Figma dapat dibuat lewat Prototype > Interactions.
- Nama file Figma yang sudah dibuat: DonorDarah Mobile — Mockup UI UX UTS.

Jika Figma meminta plugin ID, pilih Generate ID pada dialog Figma lalu gunakan ID yang dibuat Figma di manifest.json.
