import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class StatusServer {
  const StatusServer({
    required this.status,
    required this.waktuServer,
    required this.latensi,
    required this.apiTerhubung,
    required this.database,
    this.mysqlVersion,
    this.detail,
  });

  final String status;
  final String waktuServer;
  final Duration latensi;
  final bool apiTerhubung;
  final String database;
  final String? mysqlVersion;
  final String? detail;

  bool get databaseSehat => database == 'ok';
}

Future<StatusServer> cekServer({http.Client? client}) async {
  final koneksi = client ?? http.Client();
  final jam = Stopwatch()..start();

  try {
    final response = await koneksi
        .get(Uri.parse('${apiUrl.value}/health'))
        .timeout(batasWaktu);

    if (response.statusCode != 200 && response.statusCode != 503) {
      throw Exception('API membalas HTTP ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return StatusServer(
      status: (data['status'] as String?) ?? 'unknown',
      waktuServer: (data['waktu_server'] as String?) ?? '-',
      latensi: jam.elapsed,
      apiTerhubung: true,
      database: (data['database'] as String?) ?? 'unknown',
      mysqlVersion: data['mysql_version'] as String?,
      detail: data['detail'] as String?,
    );
  } finally {
    jam.stop();
    if (client == null) {
      koneksi.close();
    }
  }
}
