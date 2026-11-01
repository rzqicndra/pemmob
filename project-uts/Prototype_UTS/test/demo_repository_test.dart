import 'package:flutter_test/flutter_test.dart';
import 'package:donordarah_mobile_ui/data/demo_data.dart';

void main() {
  group('DemoRepository', () {
    test('menambahkan pendaftaran donor simulasi', () {
      final repo = DemoRepository();
      final initialCount = repo.registrations.length;
      repo.addRegistration(DemoRepository.schedules.first);
      expect(repo.registrations.length, initialCount + 1);
      expect(repo.registrations.first.status, 'Menunggu');
      repo.dispose();
    });

    test('menambahkan pengajuan dengan darah dan kebutuhan sesuai input', () {
      final repo = DemoRepository();
      final initialCount = repo.requests.length;
      repo.addRequest(patient: 'Pengguna Uji', bloodType: 'O+',
        quantity: 3, urgency: 'Normal');
      expect(repo.requests.length, initialCount + 1);
      expect(repo.requests.first.bloodType, 'O+');
      expect(repo.requests.first.quantity, 3);
      repo.dispose();
    });
  });
}
