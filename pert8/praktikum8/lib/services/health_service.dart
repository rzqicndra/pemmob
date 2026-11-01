import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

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

/// Endpoint /health dan pengukuran latensi sesuai Bagian F Modul 8.
Future<StatusServer> cekServer({http.Client? client}) async {
  final koneksi = client ?? http.Client();
  final jam = Stopwatch()..start();

  try {
    final respons =
        await koneksi.get(Uri.parse('$apiUrl/health')).timeout(batasWaktu);

    jam.stop();

    if (respons.statusCode != 200) {
      throw Exception('Server membalas kode ${respons.statusCode}');
    }

    final data = jsonDecode(respons.body) as Map<String, dynamic>;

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
