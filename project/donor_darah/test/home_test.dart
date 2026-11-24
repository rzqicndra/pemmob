import 'package:donor_darah/data/api.dart';
import 'package:donor_darah/ui/auth.dart';
import 'package:donor_darah/ui/design.dart';
import 'package:donor_darah/ui/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'portal_test.dart' show FakePortal;

class SchedulePortal extends FakePortal {
  SchedulePortal() : super('donor');
  @override
  Future<Data> page(String path, {int? next}) async => {
    'items': path.startsWith('/jadwal')
        ? [
            {
              'judul': 'Donor di Aula Kecamatan',
              'lokasi': 'Aula Utama',
              'sisa': 4,
              'mulai_pada': '2026-11-25T08:30:00+07:00',
            },
          ]
        : [
            {
              'judul': 'Donor keliling',
              'nomor_pendaftaran': 'REG-UJI-01',
              'status': 'approved',
            },
          ],
  };
}

void main() {
  setUpAll(dates);
  testWidgets('Beranda sempit menampilkan jadwal, kuota dan persetujuan', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 680);
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    });
    var opened = false;
    await t.pumpWidget(
      MaterialApp(
        theme: theme(),
        home: Scaffold(
          body: Builder(
            builder: (c) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: TextScaler.linear(1.65)),
              child: HomePage(
                SchedulePortal(),
                primary: () => opened = true,
                history: () {},
                stock: () {},
                places: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Donor di Aula Kecamatan'), findsOneWidget);
    expect(find.textContaining('4 tempat tersisa'), findsOneWidget);
    final action = find.text('Lihat jadwal').hitTestable();
    await t.dragUntilVisible(
      action,
      find.byType(ListView),
      const Offset(0, -120),
    );
    await t.pumpAndSettle();
    await t.tap(action);
    expect(opened, isTrue);
    await t.dragUntilVisible(
      find.text('Disetujui').hitTestable(),
      find.byType(ListView),
      const Offset(0, -120),
    );
    await t.pumpAndSettle();
    expect(find.text('REG-UJI-01'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Pilihan USB dan emulator menunjuk API website', (t) async {
    await t.pumpWidget(MaterialApp(home: ServerPage(SchedulePortal())));
    await t.pumpAndSettle();
    expect(find.text('http://127.0.0.1:18080'), findsOneWidget);
    await t.tap(find.text('Emulator'));
    await t.pump();
    expect(find.text('http://10.0.2.2:18080'), findsOneWidget);
    await t.tap(find.text('Demo terpisah'));
    await t.pump();
    expect(find.text('http://10.0.2.2:8000'), findsOneWidget);
  });
}
