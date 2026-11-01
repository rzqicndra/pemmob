/// Di Android Emulator, 10.0.2.2 menuju localhost komputer.
/// Untuk HP fisik, jalankan --dart-define=API_URL=http://IP-LAPTOP:8000.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

const batasWaktu = Duration(seconds: 10);
