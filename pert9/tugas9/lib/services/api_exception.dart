import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.pesan, {this.kode});
  final String pesan;
  final int? kode;

  factory ApiException.dariRespons(http.Response res) {
    var pesan = 'Server membalas kode ${res.statusCode}';
    try {
      final detail = (jsonDecode(res.body) as Map<String, dynamic>)['detail'];
      if (detail is String) {
        pesan = detail;
      } else if (detail is List) {
        pesan = detail
            .map((e) => (e['msg'] as String).replaceFirst('Value error, ', ''))
            .join('\n');
      }
    } catch (_) {
      // Respons non-JSON menggunakan pesan HTTP di atas.
    }
    return ApiException(pesan, kode: res.statusCode);
  }

  @override
  String toString() => pesan;
}
