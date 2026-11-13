import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.pesan, {this.kode});

  final int? kode;
  final String pesan;

  factory ApiException.dariRespons(http.Response res) {
    var pesan = 'Server membalas kode ${res.statusCode}';
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final detail = body['detail'];
      if (detail is String) {
        pesan = detail;
      } else if (detail is List) {
        pesan = detail
            .map((item) => (item as Map<String, dynamic>)['msg'] as String)
            .map((teks) => teks.replaceFirst('Value error, ', ''))
            .join('\n');
      }
    } catch (_) {
      // Respons tidak selalu berbentuk JSON.
    }
    return ApiException(pesan, kode: res.statusCode);
  }

  @override
  String toString() => pesan;
}
