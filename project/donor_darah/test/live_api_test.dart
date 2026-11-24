import 'dart:io';
import 'package:donor_darah/data/api.dart';
import 'package:donor_darah/data/repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Jalankan dengan demo.py yang baru dimulai di komputer pengujian.
class LocalNetwork extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('DONOR_DEMO_TEST');
  test('Flutter bertransaksi dengan FastAPI demo melalui HTTP', () async {
    String? vault;
    bool saved = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(device, (call) async {
          switch (call.method) {
            case 'readSession':
              return vault;
            case 'writeSession':
              vault = call.arguments;
              return null;
            case 'clearSession':
              vault = null;
              return null;
            case 'writeHost':
              return null;
            case 'savePdf':
              final bytes = call.arguments['bytes'] as Uint8List;
              saved = String.fromCharCodes(bytes.take(5)) == '%PDF-';
              return saved;
            default:
              return null;
          }
        });
    try {
      await HttpOverrides.runWithHttpOverrides(() async {
        final r = PortalRepository();
        await r.useServer('http://127.0.0.1:8000', demo: true);
        await r.login('pendonor@example.test', 'DonorDemo2026!');
        expect(r.donor, true);
        expect(vault, isNotNull);
        final schedules = await r.page('/jadwal');
        final id = schedules['items'][0]['id'] as int;
        final key = uuid(),
            answers = {
              'sehat_hari_ini': true,
              'sedang_minum_obat': false,
              'operasi_terakhir': false,
              'cukup_tidur': true,
              'sudah_makan': true,
              'persetujuan_kebenaran_data': true,
            };
        final booking = await r.book(id, answers, key);
        expect((await r.book(id, answers, key))['id'], booking['id']);
        await r.cancel(booking['id'], 'Simulasi pembatalan');
        expect(
          (await r.page('/pendaftaran'))['items'][0]['status'],
          'cancelled',
        );
        await r.logout();
        expect(vault, isNull);
        await r.login('pemohon@example.test', 'DonorDemo2026!');
        final result = await r.need(
          {
            'referensi_pasien': 'SIM-MOBILE',
            'nama_dokter': 'Dokter Contoh',
            'golongan_darah': 'O',
            'rhesus': 'positive',
            'jumlah_kantong': 1,
            'tingkat_urgensi': 'normal',
            'dibutuhkan_pada': DateTime.now()
                .toUtc()
                .add(const Duration(days: 2))
                .toIso8601String(),
          },
          uuid(),
          null,
        );
        expect(
          await r.saveReceipt('pengajuan', result['id'], result['nomor']),
          true,
        );
        expect(saved, true);
        expect((await r.page('/distribusi'))['items'], isNotEmpty);
        await r.logout();
      }, LocalNetwork());
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(device, null);
    }
  }, skip: !enabled);
}
