import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

class StatusServer {
  const StatusServer({
    required this.status,
    required this.waktuServer,
    required this.latensi,
  });

  final String status;
  final String waktuServer;
  final Duration latensi;
}

Future<StatusServer> cekServer({http.Client? client}) async {
  final koneksi = client ?? http.Client();
  final jam = Stopwatch()..start();
  try {
    final res = await koneksi
        .get(Uri.parse('${apiUrl.value}/health'))
        .timeout(batasWaktu);
    jam.stop();
    if (res.statusCode != 200) throw ApiException.dariRespons(res);
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return StatusServer(
      status: data['status'] as String,
      waktuServer: data['waktu_server'] as String,
      latensi: jam.elapsed,
    );
  } finally {
    jam.stop();
    if (client == null) koneksi.close();
  }
}
