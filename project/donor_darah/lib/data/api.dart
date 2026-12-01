import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

typedef Data = Map<String, dynamic>;
const device = MethodChannel('donordarah/device');
const localWebsiteBuild = bool.fromEnvironment('DONOR_UJI_WSL');
const localTesting = kDebugMode || localWebsiteBuild;
const fixedBase = String.fromEnvironment('API_BASE_URL');
const privacyUrl = String.fromEnvironment('PRIVACY_URL');
const deletionUrl = String.fromEnvironment('ACCOUNT_REQUEST_URL');

class ApiError implements Exception {
  const ApiError(this.message, [this.status = 0, this.action]);
  final String message;
  final int status;
  final String? action;
  @override
  String toString() => message;
}

String clean(Object e) => e is ApiError
    ? e.message
    : e is PlatformException
    ? (e.message ?? 'Operasi perangkat gagal.')
    : 'Terjadi kendala. Coba lagi.';
String uuid() {
  final rng = Random.secure();
  final v = List.generate(16, (_) => rng.nextInt(256));
  v[6] = (v[6] & 15) | 64;
  v[8] = (v[8] & 63) | 128;
  final h = v.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

String baseUrl(String value, {bool development = localTesting}) {
  final u = Uri.tryParse(value.trim());
  if (u == null ||
      !u.isAbsolute ||
      u.host.isEmpty ||
      u.userInfo.isNotEmpty ||
      u.hasQuery ||
      u.hasFragment) {
    throw const ApiError('Masukkan alamat API yang valid.');
  }
  final ip = InternetAddress.tryParse(u.host)?.rawAddress;
  final local =
      u.host == 'localhost' ||
      (ip != null &&
          ip.length == 4 &&
          (ip[0] == 10 ||
              ip[0] == 127 ||
              (ip[0] == 192 && ip[1] == 168) ||
              (ip[0] == 172 && ip[1] >= 16 && ip[1] <= 31)));
  final allowedLocal = localWebsiteBuild
      ? {'127.0.0.1', '10.0.2.2', 'localhost'}.contains(u.host)
      : local;
  if (u.scheme != 'https' &&
      !(development && allowedLocal && u.scheme == 'http')) {
    throw const ApiError(
      'Gunakan HTTPS atau alamat jaringan lokal untuk pengujian.',
    );
  }
  return u.toString().replaceFirst(RegExp(r'/+$'), '');
}

class Attachment {
  const Attachment(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

class Api {
  Api(this.base, {http.Client? client}) : client = client ?? http.Client();
  final String base;
  final http.Client client;
  Future<http.Response> send(
    String method,
    String path, {
    Data? body,
    String? token,
    String? key,
    bool multipart = false,
    Attachment? file,
  }) async {
    if (!path.startsWith('/') || path.startsWith('//')) {
      throw ArgumentError('Rute tidak valid.');
    }
    final url = Uri.parse('$base$path');
    final http.BaseRequest request;
    if (multipart) {
      final r = http.MultipartRequest(method, url)
        ..fields['data'] = jsonEncode(body);
      if (file != null) {
        r.files.add(
          http.MultipartFile.fromBytes(
            'lampiran',
            file.bytes,
            filename: file.name,
          ),
        );
      }
      request = r;
    } else {
      final r = http.Request(method, url);
      if (body != null) {
        r.headers['Content-Type'] = 'application/json';
        r.body = jsonEncode(body);
      }
      request = r;
    }
    request.followRedirects = false;
    request.headers['Accept'] = 'application/json, application/pdf';
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (key != null) {
      request.headers['Idempotency-Key'] = key;
    }
    try {
      final r = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
      if (r.statusCode >= 200 && r.statusCode < 300) {
        return r;
      }
      String? msg;
      try {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        if (d is Map && d['detail'] is String) {
          msg = d['detail'];
        }
      } catch (_) {}
      throw ApiError(
        msg ?? 'Server gagal memproses permintaan (${r.statusCode}).',
        r.statusCode,
        r.headers['x-auth-action'],
      );
    } on TimeoutException {
      throw const ApiError(
        'Server belum merespons. Periksa jaringan lalu coba lagi.',
      );
    } on http.ClientException {
      throw const ApiError(
        'Layanan belum dapat dihubungi. Periksa koneksi dan coba lagi.',
      );
    } on SocketException {
      throw const ApiError('Perangkat tidak dapat terhubung ke server.');
    }
  }

  static Data read(http.Response r) {
    if (r.bodyBytes.isEmpty) {
      return {};
    }
    try {
      return jsonDecode(utf8.decode(r.bodyBytes)) as Data;
    } catch (_) {
      throw const ApiError('Format respons server tidak sesuai.');
    }
  }
}
