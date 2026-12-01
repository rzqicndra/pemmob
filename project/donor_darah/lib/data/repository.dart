import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api.dart';

class PortalRepository extends ChangeNotifier {
  PortalRepository({this.endpoint = fixedBase});
  final String endpoint;
  Api? _api;
  Data? _tokens;
  Future<void>? _refreshing;
  int _session = 0;

  void _checkSession(int expected) {
    if (expected != _session) {
      throw const ApiError(
        'Sesi telah berubah. Buka kembali halaman ini.',
        409,
      );
    }
  }

  Data? profile;
  bool ready = false;
  String? error;
  bool get donor => profile?['role'] == 'donor';
  bool get signedIn => profile != null;
  bool get hasSession => _tokens != null;
  String get origin => _api?.base ?? '';
  Future<void> start() async {
    error = null;
    try {
      final emulator =
          endpoint.isEmpty &&
          localTesting &&
          await device.invokeMethod<bool>('isEmulator') == true;
      final host = endpoint.isNotEmpty
          ? endpoint
          : (localTesting
                ? (emulator
                      ? 'http://10.0.2.2:18080'
                      : 'http://127.0.0.1:18080')
                : '');
      if (host.isEmpty) {
        throw const ApiError(
          'Layanan belum tersedia. Hubungi pengelola Donor Darah.',
        );
      }
      _api?.client.close();
      _api = Api(baseUrl(host));
      final raw = await device.invokeMethod<String>('readSession');
      if (raw != null) {
        final saved = jsonDecode(raw) as Data;
        if (saved['origin'] == origin) {
          _tokens = saved;
          await loadProfile();
        }
      }
    } catch (e) {
      if (e is ApiError && (e.status == 401 || e.status == 403)) {
        await clear();
      } else {
        error = clean(e);
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<String?> googleClientId() async =>
      Api.read(
            await _api!.send('GET', '/v1/auth/providers'),
          )['google_client_id']
          as String?;

  Future<Data> google(
    String idToken, {
    Data? registration,
    String? password,
  }) async {
    final session = ++_session;
    final result = await auth('google', {
      'id_token': idToken,
      if (registration != null) 'registration': registration,
      if (password != null) 'password': password,
    });
    if (result.containsKey('access_token')) {
      _refreshing = null;
      await _persist(result, session);
      profile = result['profile'];
      notifyListeners();
    }
    return result;
  }

  Future<void> clear() async {
    _session++;
    _refreshing = null;
    _tokens = null;
    profile = null;
    error = null;
    try {
      await device.invokeMethod<void>('clearSession');
    } finally {
      notifyListeners();
    }
  }

  Future<void> _persist(Data tokens, int session) async {
    _checkSession(session);
    final d = {
      'origin': origin,
      'access_token': tokens['access_token'],
      'refresh_token': tokens['refresh_token'],
    };
    await device.invokeMethod<void>('writeSession', jsonEncode(d));
    _checkSession(session);
    _tokens = d;
  }

  Future<Data> auth(String name, Data data) async =>
      Api.read(await _api!.send('POST', '/v1/auth/$name', body: data));
  Future<void> login(String email, String pwd) async {
    final session = ++_session;
    _refreshing = null;
    final r = await auth('login', {'email': email.trim(), 'password': pwd});
    await _persist(r, session);
    profile = r['profile'];
    notifyListeners();
  }

  Future<void> _refresh() async {
    final session = _session;
    final prev = _tokens;
    if (prev == null) {
      throw const ApiError('Silakan masuk kembali.', 401);
    }
    try {
      final r = await auth('refresh', {'refresh_token': prev['refresh_token']});
      if (identical(prev, _tokens)) {
        await _persist(r, session);
      }
    } on ApiError catch (e) {
      if (identical(prev, _tokens) && (e.status == 401 || e.status == 403)) {
        await clear();
      }
      rethrow;
    }
  }

  Future<http.Response> request(
    String m,
    String path, {
    Data? body,
    String? key,
    bool multi = false,
    Attachment? file,
  }) async {
    final session = _session;
    final initial = _tokens;
    if (initial == null) {
      throw const ApiError('Silakan masuk kembali.', 401);
    }
    Future<http.Response> go() => _api!.send(
      m,
      '/v1$path',
      token: _tokens?['access_token'],
      body: body,
      key: key,
      multipart: multi,
      file: file,
    );
    try {
      final response = await go();
      _checkSession(session);
      return response;
    } on ApiError catch (e) {
      _checkSession(session);
      if (e.status != 401) {
        rethrow;
      }
      if (identical(initial, _tokens)) {
        _refreshing ??= _refresh().whenComplete(() {
          if (_session == session) _refreshing = null;
        });
        await _refreshing;
      }
      _checkSession(session);
      if (_tokens == null) {
        throw const ApiError('Silakan masuk kembali.', 401);
      }
      final response = await go();
      _checkSession(session);
      return response;
    }
  }

  Future<void> loadProfile() async {
    profile = Api.read(await request('GET', '/me'));
    error = null;
    notifyListeners();
  }

  Future<void> contact(Data d) async {
    profile = Api.read(await request('PUT', '/me', body: d));
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (hasSession) {
        await request('POST', '/auth/logout');
      }
    } finally {
      await clear();
    }
  }

  Future<Data> page(String path, {int? next}) async {
    final uri = Uri.parse(path);
    final pageUri = next == null
        ? uri
        : uri.replace(
            queryParameters: {
              ...uri.queryParameters,
              uri.path == '/jadwal' ? 'offset' : 'before': next.toString(),
            },
          );
    return Api.read(await request('GET', pageUri.toString()));
  }

  Future<Data> book(int id, Data body, String key) async => Api.read(
    await request('POST', '/jadwal/$id/pendaftaran', body: body, key: key),
  );
  Future<void> cancel(int id, String reason) async {
    await request('POST', '/pendaftaran/$id/batal', body: {'alasan': reason});
  }

  Future<Data> need(Data d, String key, Attachment? file) async => Api.read(
    await request(
      'POST',
      '/pengajuan',
      body: d,
      key: key,
      multi: true,
      file: file,
    ),
  );
  Future<bool> saveReceipt(String type, int id, String number) async {
    final r = await request('GET', '/bukti/$type/$id');
    if (!ascii
        .decode(r.bodyBytes.take(5).toList(), allowInvalid: true)
        .startsWith('%PDF-')) {
      throw const ApiError('Bukti PDF belum tersedia.');
    }
    return await device.invokeMethod<bool>('savePdf', {
          'name': '$number.pdf',
          'bytes': r.bodyBytes,
        }) ??
        false;
  }

  Future<Attachment?> pick() async {
    final v = await device.invokeMapMethod<String, dynamic>('pickFile');
    return v == null ? null : Attachment(v['name'], v['bytes']);
  }
}
