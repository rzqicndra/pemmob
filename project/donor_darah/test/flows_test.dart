import 'package:donor_darah/data/api.dart';
import 'package:donor_darah/data/repository.dart';
import 'package:donor_darah/ui/auth.dart';
import 'package:donor_darah/ui/design.dart';
import 'package:donor_darah/ui/portal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class AccountFixture extends PortalRepository {
  String? provider;
  String step = 'complete_profile';
  final calls = <String>[];
  Data? last;
  @override
  Future<String?> googleClientId() async => provider;
  @override
  Future<Data> auth(String name, Data payload) async {
    calls.add(name);
    last = payload;
    return {'message': 'Periksa email.'};
  }

  @override
  Future<void> login(String email, String pwd) async => throw const ApiError(
    'Verifikasi email terlebih dahulu.',
    403,
    'verify_email',
  );
  @override
  Future<Data> google(
    String token, {
    Data? registration,
    String? password,
  }) async {
    calls.add('google');
    return {'step': step, 'email': 'uji@gmail.com'};
  }

  @override
  Future<Data> page(String path, {int? next}) async {
    calls.add(path);
    return {
      'items': <Data>[
        if (!path.contains('tersedia'))
          {
            'id': 1,
            'judul': 'Donor di Aula',
            'lokasi': 'Aula Utama',
            'mulai_pada': '2026-11-27T08:00:00+07:00',
            'sisa': 2,
            'bisa_daftar': true,
          },
      ],
    };
  }
}

Widget page(Widget child) => MaterialApp(
  locale: const Locale('id'),
  supportedLocales: const [Locale('id')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: theme(),
  home: child,
);
Future<void> tap(WidgetTester t, Finder f) async {
  await t.pumpAndSettle();
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> fill(WidgetTester t, String name, String value) async {
  final f = find.byKey(ValueKey(name));
  await t.ensureVisible(f);
  await t.enterText(f, value);
}

void main() {
  setUpAll(dates);
  test(
    'Alamat uji otomatis mengikuti perangkat dan alamat rilis ditetapkan saat build',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var emulator = false;
      final methods = <String>[];
      messenger.setMockMethodCallHandler(device, (call) async {
        methods.add(call.method);
        if (call.method == 'isEmulator') {
          return emulator;
        }
        if (call.method == 'readSession') {
          return '{"origin":"https://lain.example","access_token":"old","refresh_token":"old"}';
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(device, null));
      final usb = PortalRepository();
      await usb.start();
      expect(usb.origin, 'http://127.0.0.1:18080');
      expect(usb.hasSession, isFalse);
      emulator = true;
      final emulatorRepo = PortalRepository();
      await emulatorRepo.start();
      expect(emulatorRepo.origin, 'http://10.0.2.2:18080');
      methods.clear();
      final production = PortalRepository(endpoint: 'https://portal.example');
      await production.start();
      expect(production.origin, 'https://portal.example');
      expect(methods, ['readSession']);
    },
  );
  testWidgets('Tanggal lahir yang diketik tersimpan dalam format lokal', (
    t,
  ) async {
    DateTime? chosen;
    await t.pumpWidget(
      page(Scaffold(body: BirthField(DateTime(2000), (v) => chosen = v))),
    );
    await tap(t, find.text('1 Januari 2000'));
    final loc = MaterialLocalizations.of(
      t.element(find.byType(DatePickerDialog)),
    );
    await tap(t, find.byTooltip(loc.inputDateModeButtonLabel));
    await t.enterText(
      find.byType(EditableText),
      loc.formatCompactDate(DateTime(2000, 8, 17)),
    );
    await tap(t, find.text(loc.okButtonLabel));
    expect(chosen, DateTime(2000, 8, 17));
    expect(find.text('17 Agustus 2000'), findsOneWidget);
  });

  testWidgets('Pemulihan meminta email sebelum membuka kode dan sandi', (
    t,
  ) async {
    final r = AccountFixture();
    await t.pumpWidget(page(LoginPage(r)));
    await t.pumpAndSettle();
    await tap(t, find.text('Lupa kata sandi?'));
    expect(find.byKey(const ValueKey('code')), findsNothing);
    await tap(t, find.text('Kirim kode ke email'));
    expect(r.calls, isEmpty);
    await fill(t, 'email', 'donor@example.test');
    await tap(t, find.text('Kirim kode ke email'));
    expect(r.calls, ['code/reset']);
    expect(find.textContaining('donor@example.test'), findsOneWidget);
    await fill(t, 'code', '123456');
    await fill(t, 'pwd', 'KataSandiBaru!');
    await tap(t, find.text('Simpan kata sandi'));
    expect(r.calls, ['code/reset', 'reset']);
    expect(r.last?['email'], 'donor@example.test');
    expect(find.text('Buat akun'), findsOneWidget);
  });
  testWidgets('Pendaftaran email langsung menuju OTP', (t) async {
    final r = AccountFixture();
    await t.pumpWidget(page(LoginPage(r)));
    await t.pumpAndSettle();
    await tap(t, find.text('Buat akun'));
    await tap(t, find.byKey(const ValueKey('Saya mendaftar sebagai')));
    await tap(t, find.text('Pemohon dari institusi').last);
    for (final f in {
      'name': 'Rama Contoh',
      'email': 'unit@example.test',
      'password': 'KataSandiBenar!',
      'nomor_telepon': '081234567890',
      'nama_rumah_sakit': 'Unit Contoh',
      'nomor_izin': 'IZ-01',
      'alamat': 'Jalan Contoh',
      'kota': 'Jakarta',
      'provinsi': 'Jakarta',
    }.entries) {
      await fill(t, f.key, f.value);
    }
    t.testTextInput.hide();
    await tap(t, find.text('Daftar'));
    expect(r.calls, ['register']);
    expect(r.last?['role'], 'pemohon_donor');
    expect(find.text('Periksa email Anda'), findsOneWidget);
    expect(find.textContaining('Kirim ulang dalam'), findsOneWidget);
    await fill(t, 'code', '123456');
    await tap(t, find.text('Verifikasi email'));
    expect(r.calls, ['register', 'verify']);
    expect(find.text('Buat akun'), findsOneWidget);
  });
  testWidgets('Akun tertunda melanjutkan verifikasi lewat login', (t) async {
    final r = AccountFixture();
    await t.pumpWidget(page(LoginPage(r)));
    await t.pumpAndSettle();
    await fill(t, 'email', 'uji@example.test');
    await fill(t, 'password', 'SandiContoh');
    await tap(t, find.widgetWithText(FilledButton, 'Masuk'));
    expect(find.text('Kirim ulang kode'), findsOneWidget);
    await tap(t, find.text('Kirim ulang kode'));
    expect(r.calls, ['code/verify']);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Google baru mengisi profil dan akun lama mengonfirmasi sandi', (
    t,
  ) async {
    final r = AccountFixture()..provider = 'qa.apps.googleusercontent.com';
    Future<GoogleCredential?> choose(String audience) async =>
        const GoogleCredential('test-token', 'uji@gmail.com', 'Pendonor Uji');
    await t.pumpWidget(page(Scaffold(body: GoogleEntry(r, choose: choose))));
    await t.pumpAndSettle();
    await tap(t, find.text('Masuk dengan Google'));
    expect(find.text('Lengkapi profil'), findsOneWidget);
    expect(find.byKey(const ValueKey('password')), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    r.step = 'confirm_password';
    await tap(t, find.text('Masuk dengan Google'));
    expect(find.text('Hubungkan dan masuk'), findsOneWidget);
    expect(find.byKey(const ValueKey('password')), findsOneWidget);
  });
  testWidgets(
    'Tanggal lahir membuka kalender dari nilai dan mempertahankan pilihan saat batal',
    (t) async {
      final r = AccountFixture()
        ..profile = {'role': 'donor', 'tanggal_lahir': '2000-01-01'};
      await t.pumpWidget(page(ProfileForm(r)));
      await t.pumpAndSettle();
      await tap(t, find.text('1 Januari 2000'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('1 Januari 2000'), findsOneWidget);
    },
  );
  testWidgets('Filter dapat dihapus dan tombol daftar membuka skrining', (
    t,
  ) async {
    final r = AccountFixture();
    await t.pumpWidget(page(Scaffold(body: Records(r, '/jadwal'))));
    await t.pumpAndSettle();
    await tap(t, find.text('Pendaftaran terbuka'));
    expect(r.calls.last, '/jadwal?tersedia=true');
    expect(
      find.text('Belum ada jadwal yang membuka pendaftaran.'),
      findsOneWidget,
    );
    await tap(t, find.text('Tampilkan semua jadwal'));
    expect(r.calls.last, '/jadwal');
    await tap(t, find.text('Daftar donor'));
    expect(find.text('Skrining awal'), findsOneWidget);
  });
}
