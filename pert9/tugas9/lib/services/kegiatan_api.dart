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

  Future<List<Kegiatan>> daftar({String? tanggal}) async {
    final res = _cek(
      await _client
          .get(_uri('/kegiatan', {'tanggal': ?tanggal}))
          .timeout(batasWaktu),
    );
    return (jsonDecode(res.body) as List<dynamic>)
        .map((e) => Kegiatan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Kegiatan _baca(http.Response res) =>
      Kegiatan.fromJson(jsonDecode(_cek(res).body) as Map<String, dynamic>);

  Future<Kegiatan> tambah(Kegiatan k) async => _baca(
    await _client
        .post(_uri('/kegiatan'), headers: _json, body: jsonEncode(k.toJson()))
        .timeout(batasWaktu),
  );

  Future<Kegiatan> ubah(int id, Kegiatan k) async => _baca(
    await _client
        .put(
          _uri('/kegiatan/$id'),
          headers: _json,
          body: jsonEncode(k.toJson()),
        )
        .timeout(batasWaktu),
  );

  Future<Kegiatan> setSelesai(int id, bool selesai) async => _baca(
    await _client
        .patch(
          _uri('/kegiatan/$id'),
          headers: _json,
          body: jsonEncode({'selesai': selesai}),
        )
        .timeout(batasWaktu),
  );

  Future<void> hapus(int id) async {
    _cek(await _client.delete(_uri('/kegiatan/$id')).timeout(batasWaktu));
  }

  void close() {
    if (_milikSendiri) _client.close();
  }
}
