const _namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Format ISO agar WHERE, BETWEEN, dan ORDER BY SQLite konsisten.
String formatTanggalDatabase(DateTime tanggal) {
  final tahun = tanggal.year.toString().padLeft(4, '0');
  final bulan = tanggal.month.toString().padLeft(2, '0');
  final hari = tanggal.day.toString().padLeft(2, '0');
  return '$tahun-$bulan-$hari';
}

String formatTanggal(DateTime tanggal) =>
    '${tanggal.day} ${_namaBulan[tanggal.month - 1]} ${tanggal.year}';

String formatTanggalPanjang(DateTime tanggal) =>
    '${_namaHari[tanggal.weekday - 1]}, ${formatTanggal(tanggal)}';

String formatTanggalSingkat(String tanggalDatabase) {
  final tanggal = DateTime.parse(tanggalDatabase);
  return '${tanggal.day} ${_namaBulan[tanggal.month - 1].substring(0, 3)}';
}

String formatRupiah(int nominal) {
  final negatif = nominal < 0;
  final digit = nominal.abs().toString();
  final hasil = StringBuffer();

  for (var index = 0; index < digit.length; index++) {
    final digitDariKanan = digit.length - index;
    hasil.write(digit[index]);
    if (digitDariKanan > 1 && digitDariKanan % 3 == 1) {
      hasil.write('.');
    }
  }

  return '${negatif ? '-' : ''}Rp ${hasil.toString()}';
}
