import 'package:flutter/material.dart';

enum UserRole { pendonor, pemohon }

class DonorSchedule {
  final String id;
  final String title;
  final String organizer;
  final String location;
  final String city;
  final String date;
  final String time;
  final int quota;
  final int remaining;

  const DonorSchedule({
    required this.id,
    required this.title,
    required this.organizer,
    required this.location,
    required this.city,
    required this.date,
    required this.time,
    required this.quota,
    required this.remaining,
  });
}

class DonorRegistration {
  final String code;
  final String title;
  final String date;
  final String location;
  final String status;

  const DonorRegistration({
    required this.code,
    required this.title,
    required this.date,
    required this.location,
    required this.status,
  });
}

class BloodRequest {
  final String id;
  final String patient;
  final String bloodType;
  final int quantity;
  final int allocated;
  final String status;
  final String urgency;
  final String date;

  const BloodRequest({
    required this.id,
    required this.patient,
    required this.bloodType,
    required this.quantity,
    required this.allocated,
    required this.status,
    required this.urgency,
    required this.date,
  });
}

class Distribution {
  final String id;
  final String destination;
  final String bloodType;
  final int quantity;
  final String status;
  final String date;

  const Distribution({
    required this.id,
    required this.destination,
    required this.bloodType,
    required this.quantity,
    required this.status,
    required this.date,
  });
}

class DemoRepository extends ChangeNotifier {
  static final List<DonorSchedule> schedules = [
    const DonorSchedule(
      id: 'JD-001', title: 'Donor Darah Rutin', organizer: 'PMI Jakarta Pusat',
      location: 'Gedung Serbaguna PMI, Jl. Kramat Raya No.47', city: 'Jakarta Pusat',
      date: '15 November 2026', time: '08.00–13.00 WIB', quota: 100, remaining: 45,
    ),
    const DonorSchedule(
      id: 'JD-002', title: 'Mobile Unit Mall', organizer: 'PMI Jakarta Selatan',
      location: 'Pondok Indah Mall 1, Atrium Utama', city: 'Jakarta Selatan',
      date: '16 November 2026', time: '10.00–15.00 WIB', quota: 50, remaining: 12,
    ),
    const DonorSchedule(
      id: 'JD-003', title: 'Aksi Donor Bersama', organizer: 'PMI Tangerang',
      location: 'Aula Kecamatan Tangerang', city: 'Tangerang',
      date: '20 November 2026', time: '09.00–12.00 WIB', quota: 80, remaining: 24,
    ),
  ];

  final List<DonorRegistration> registrations = [
    const DonorRegistration(
      code: 'REG-2026-001', title: 'Donor Darah Rutin', date: '12 Oktober 2026',
      location: 'PMI Jakarta Pusat', status: 'Selesai',
    ),
    const DonorRegistration(
      code: 'REG-2026-002', title: 'Aksi Donor Bersama', date: '20 November 2026',
      location: 'PMI Tangerang', status: 'Menunggu',
    ),
  ];

  final List<BloodRequest> requests = [
    const BloodRequest(
      id: 'REQ-2026-001', patient: 'Budi Santoso', bloodType: 'B-',
      quantity: 4, allocated: 2, status: 'Diproses', urgency: 'Mendesak', date: '1 November 2026',
    ),
    const BloodRequest(
      id: 'REQ-2026-002', patient: 'Siti Aminah', bloodType: 'O+',
      quantity: 2, allocated: 0, status: 'Menunggu', urgency: 'Normal', date: '30 Oktober 2026',
    ),
    const BloodRequest(
      id: 'REQ-2026-003', patient: 'Agus Pratama', bloodType: 'AB+',
      quantity: 3, allocated: 3, status: 'Selesai', urgency: 'Normal', date: '25 Oktober 2026',
    ),
  ];

  final List<Distribution> distributions = [
    const Distribution(
      id: 'DIST-9921', destination: 'RS Medika Utama', bloodType: 'B-',
      quantity: 2, status: 'Dalam Perjalanan', date: '1 November 2026',
    ),
    const Distribution(
      id: 'DIST-9902', destination: 'Klinik Sehat Bersama', bloodType: 'O+',
      quantity: 2, status: 'Selesai', date: '28 Oktober 2026',
    ),
  ];

  void addRegistration(DonorSchedule schedule) {
    registrations.insert(0, DonorRegistration(
      code: 'REG-2026-${(registrations.length + 1).toString().padLeft(3, '0')}',
      title: schedule.title, date: schedule.date,
      location: schedule.organizer, status: 'Menunggu',
    ));
    notifyListeners();
  }

  void addRequest({
    required String patient,
    required String bloodType,
    required int quantity,
    required String urgency,
  }) {
    requests.insert(0, BloodRequest(
      id: 'REQ-2026-${(requests.length + 1).toString().padLeft(3, '0')}',
      patient: patient, bloodType: bloodType, quantity: quantity,
      allocated: 0, status: 'Menunggu', urgency: urgency,
      date: '1 November 2026',
    ));
    notifyListeners();
  }
}
