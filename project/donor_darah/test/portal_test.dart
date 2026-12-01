import 'package:donor_darah/data/api.dart';
import 'package:donor_darah/data/repository.dart';
import 'package:donor_darah/main.dart';
import 'package:donor_darah/ui/design.dart';
import 'package:donor_darah/ui/forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class FakePortal extends PortalRepository {
  FakePortal(String role, {String status = 'approved'}) {
    ready = true;
    profile = {
      'role': role,
      'name': 'Pendonor Uji',
      'nama_rumah_sakit': 'Institusi Uji',
      'status_verifikasi': status,
    };
  }
  @override
  Future<String?> googleClientId() async => null;
  int submitted = 0;
  @override
  Future<void> loadProfile() async {}
  @override
  Future<Data> page(String p, {int? next}) async => {
    'items': <Data>[],
    'next': null,
  };
  @override
  Future<Data> book(int id, Data body, String key) async {
    submitted++;
    return {'id': 1, 'nomor': 'REG-UJI'};
  }
}

Future<void> launch(WidgetTester t, FakePortal r) async {
  await t.pumpWidget(
    ChangeNotifierProvider<PortalRepository>.value(
      value: r,
      child: const DonorApp(),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(dates);
  test('HTTPS wajib pada rilis', () {
    expect(baseUrl('https://api.example.test/'), 'https://api.example.test');
    expect(
      () => baseUrl('http://127.0.0.1:8000', development: false),
      throwsA(isA<ApiError>()),
    );
    expect(
      baseUrl('http://10.0.2.2:8000', development: true),
      'http://10.0.2.2:8000',
    );
    expect(
      () => baseUrl('https://user:pwd@api.example.test'),
      throwsA(isA<ApiError>()),
    );
  });
  testWidgets('pendonor dapat membuka jadwal', (t) async {
    await launch(t, FakePortal('donor'));
    expect(find.text('Halo, Pendonor'), findsOneWidget);
    await t.tap(find.text('Lihat jadwal'));
    await t.pumpAndSettle();
    expect(
      find.text('Belum ada jadwal donor yang dipublikasikan.'),
      findsOneWidget,
    );
  });
  testWidgets('institusi menunggu verifikasi', (t) async {
    await launch(t, FakePortal('pemohon_donor', status: 'pending'));
    await t.tap(find.text('Buka pengajuan'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Pengajuan dibuka setelah disetujui petugas'),
      findsOneWidget,
    );
    expect(find.text('Ajukan kebutuhan'), findsNothing);
  });
  testWidgets('institusi terverifikasi dapat mengisi permintaan', (t) async {
    await launch(t, FakePortal('pemohon_donor'));
    await t.tap(find.text('Buka pengajuan'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ajukan kebutuhan'));
    await t.pumpAndSettle();
    expect(find.text('Referensi pasien'), findsOneWidget);
  });
  testWidgets('skrining belum lengkap tidak dikirim', (t) async {
    final r = FakePortal('donor');
    await t.pumpWidget(
      MaterialApp(
        home: Screening(r, {
          'id': 1,
          'judul': 'Jadwal Uji',
          'lokasi': 'Unit Uji',
          'mulai_pada': '2026-02-02T10:00:00Z',
        }),
      ),
    );
    final scroll = find.byType(Scrollable).first;
    await t.scrollUntilVisible(
      find.text('Kirim pendaftaran'),
      450,
      scrollable: scroll,
    );
    await t.tap(find.text('Kirim pendaftaran'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.textContaining('Jawab kelima'),
      180,
      scrollable: scroll,
    );
    expect(r.submitted, 0);
    expect(find.textContaining('Jawab kelima'), findsOneWidget);
  });
}
