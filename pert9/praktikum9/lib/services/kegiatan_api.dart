import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kegiatan.dart';
import 'api_exception.dart';

class KegiatanApi {
  KegiatanApi({http.Client? client})
    : _client = client ?? http.Client(),
      _milikSendiri = client == null;

  final http.Client _client;
  final bool _milikSendiri;
  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${apiUrl.value}$path').replace(queryParameters: query);

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<List<Kegiatan>> daftar({
    String? tanggal,
    Tipe? tipe,
    bool? selesai,
    String? q,
    int limit = 50,
    int offset = 0,
  }) async {
    final params = <String, String>{
      if (tanggal != null) 'tanggal': tanggal,
      if (tipe != null) 'tipe': tipe.name,
      if (selesai != null) 'selesai': selesai.toString(),
      if (q != null && q.isNotEmpty) 'q': q,
      'limit': '$limit',
      'offset': '$offset',
    };
    final res = _cek(
      await _client.get(_uri('/kegiatan', params)).timeout(batasWaktu),
    );
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((item) => Kegiatan.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Kegiatan> detail(int id) async {
    final res = _cek(
      await _client.get(_uri('/kegiatan/$id')).timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> tambah(Kegiatan kegiatan) async {
    final res = _cek(
      await _client
          .post(
            _uri('/kegiatan'),
            headers: _json,
            body: jsonEncode(kegiatan.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> ubah(int id, Kegiatan kegiatan) async {
    final res = _cek(
      await _client
          .put(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode(kegiatan.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> setSelesai(int id, bool selesai) async {
    final res = _cek(
      await _client
          .patch(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode({'selesai': selesai}),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> hapus(int id) async {
    _cek(await _client.delete(_uri('/kegiatan/$id')).timeout(batasWaktu));
  }

  void tutup() {
    if (_milikSendiri) _client.close();
  }
}
