import 'dart:convert';
import 'dart:io';
import 'package:donor_darah/data/api.dart';
import 'package:donor_darah/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _LocalNetwork extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('DONOR_WEBSITE_TEST');
  test(
    'Klien Flutter bertukar pendaftaran dan status dengan Filament',
    () async {
      final env = Platform.environment;
      expect(env['APP_ENV'], 'testing');
      expect(env['DB_DATABASE'], 'donor_qa_website');
      final tag = File(env['DONOR_QA_RESULT']!).readAsStringSync().trim();
      Future<Data> website(String action, [String? number]) async {
        final result = await Process.run(env['PHP_BINARY']!, [
          env['DONOR_QA_FIXTURE']!,
          action,
          tag,
          ?number,
        ]);
        expect(result.exitCode, 0, reason: result.stderr.toString());
        return jsonDecode(result.stdout.toString()) as Data;
      }

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? session;
      messenger.setMockMethodCallHandler(device, (call) async {
        if (call.method == 'writeSession') session = call.arguments as String;
        if (call.method == 'clearSession') session = null;
        if (call.method == 'readSession') return session;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(device, null));
      await HttpOverrides.runWithHttpOverrides(() async {
        final repo = PortalRepository(endpoint: 'http://127.0.0.1:18080'),
            id = (await website('jadwal_flutter'))['id'] as int;
        await repo.start();
        await repo.login('donor-$tag@example.test', env['QA_PWD']!);
        final data = await repo.page('/jadwal?q=$tag&tersedia=true');
        expect(data['items'].first['id'], id);
        final body = {
          'sehat_hari_ini': true,
          'sedang_minum_obat': false,
          'operasi_terakhir': false,
          'cukup_tidur': true,
          'sudah_makan': true,
          'persetujuan_kebenaran_data': true,
        };
        final key = uuid(), booking = await repo.book(id, body, key);
        expect((await repo.book(id, body, key))['nomor'], booking['nomor']);
        expect(
          (await website('pendaftaran', booking['nomor']))['status'],
          'approved',
        );
        final history = (await repo.page(
          '/pendaftaran?limit=1',
        ))['items'].first;
        expect(history['nomor_pendaftaran'], booking['nomor']);
        expect(history['status'], 'approved');
        await repo.logout();
        expect(session, isNull);
        await repo.login('rs-$tag@example.test', env['QA_PWD']!);
        expect(
          (await repo.page('/pengajuan?limit=1'))['items'].first['status'],
          'under_review',
        );
        await repo.logout();
      }, _LocalNetwork());
    },
    skip: !enabled,
  );
}
