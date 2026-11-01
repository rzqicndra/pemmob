import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/demo_data.dart';
import '../widgets/ui.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  final DemoRepository repo;
  const LoginScreen({super.key, required this.repo});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  UserRole selected = UserRole.pendonor;
  final email = TextEditingController(text: 'demo@donordarah.id');
  final password = TextEditingController(text: '********');

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void enterApp() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MainShell(role: selected, repo: widget.repo),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 25),
        Center(child: Image.asset('assets/reference/logo.png', height: 78, width: 78,
          errorBuilder: (context, error, stackTrace) => const FeatureIcon(Icons.favorite, size: 78))),
        const SizedBox(height: 14),
        const Text('DonorDarah', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primary)),
        const SizedBox(height: 8),
        const Text('Satu aksi kecil, harapan besar bagi sesama.',
          textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 32),
        const Text('Selamat datang kembali', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Pilih jenis pengguna untuk melihat rancangan aplikasi.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 18),
        SegmentedButton<UserRole>(
          segments: const [
            ButtonSegment(value: UserRole.pendonor, label: Text('Pendonor'), icon: Icon(Icons.favorite_outline)),
            ButtonSegment(value: UserRole.pemohon, label: Text('Pemohon'), icon: Icon(Icons.local_hospital_outlined)),
          ],
          selected: {selected},
          onSelectionChanged: (value) => setState(() => selected = value.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 24),
        LabelField(label: 'Email', controller: email, hint: 'nama@email.com',
          keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 16),
        const Text('Kata sandi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(controller: password, obscureText: true,
          decoration: const InputDecoration(hintText: 'Masukkan kata sandi')),
        const SizedBox(height: 22),
        ElevatedButton(onPressed: enterApp, child: const Text('Masuk ke Prototype')),
        const SizedBox(height: 16),
        const DemoBanner(),
        const SizedBox(height: 12),
        const Text('Akun hanya ilustrasi. Tombol masuk tidak melakukan autentikasi.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.muted)),
      ],
    )),
  );
}
