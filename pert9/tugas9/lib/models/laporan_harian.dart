import 'kegiatan.dart';

class KategoriTotal {
  const KategoriTotal({required this.kategori, required this.total});
  final String kategori;
  final int total;

  factory KategoriTotal.fromJson(Map<String, dynamic> json) => KategoriTotal(
    kategori: json['kategori'] as String,
    total: json['total'] as int,
  );
}

class LaporanHarian {
  const LaporanHarian({
    required this.tanggal,
    required this.ringkasan,
    this.perKategori = const [],
  });
  final String tanggal;
  final Ringkasan ringkasan;
  final List<KategoriTotal> perKategori;

  factory LaporanHarian.fromJson(Map<String, dynamic> json) => LaporanHarian(
    tanggal: json['tanggal'] as String,
    ringkasan: Ringkasan.fromJson(json),
    perKategori: List.unmodifiable(
      (json['per_kategori'] as List<dynamic>? ?? []).map(
        (e) => KategoriTotal.fromJson(e as Map<String, dynamic>),
      ),
    ),
  );
}
