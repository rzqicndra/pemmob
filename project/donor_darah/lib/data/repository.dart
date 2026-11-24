import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api.dart';

class PortalRepository extends ChangeNotifier {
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
  bool get configured => _api != null;
  String get origin => _api?.base ?? '';
  Future<void> start() async {
    error = null;
    try {
      final host = fixedBase.isNotEmpty
          ? fixedBase
          : (canChooseServer
                ? await device.invokeMethod<String>('readHost') ?? ''
                : '');
      if (host.isNotEmpty) {
        _api?.client.close();
        _api = Api(baseUrl(host));
        final raw = await device.invokeMethod<String>('readSession');
        if (raw != null) {
          final d = jsonDecode(raw) as Data;
          if (d['origin'] == origin) {
            _tokens = d;
            await loadProfile();
          }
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

  Future<void> useServer(String text, {bool demo = false}) async {
    if (!canChooseServer || fixedBase.isNotEmpty) {
      throw const ApiError('Alamat API ditetapkan saat build rilis.');
    }
    final next = Api(baseUrl(text));
    try {
      final h = Api.read(await next.send('GET', '/health'));
      if (h['service'] != 'donor-darah-mobile' || h['api'] != 1) {
        throw const ApiError('Alamat ini bukan API Donor Darah.');
      }
      if (h['mode'] != (demo ? 'demo' : 'website')) {
        throw ApiError(
          demo
              ? 'Alamat ini bukan server simulasi.'
              : 'Server belum terhubung dalam mode website. Periksa Hubungkan-Website.sh di WSL.',
        );
      }
      if (Api.read(await next.send('GET', '/ready'))['ready'] != true) {
        throw const ApiError('Database server belum siap.');
      }
      await device.invokeMethod<void>('writeHost', next.base);
    } catch (_) {
      next.client.close();
      rethrow;
    }
    await clear();
    _api?.client.close();
    _api = next;
    notifyListeners();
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
