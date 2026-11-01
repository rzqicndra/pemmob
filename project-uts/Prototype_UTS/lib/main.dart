import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'data/demo_data.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DonorDarahApp());
}

class DonorDarahApp extends StatefulWidget {
  const DonorDarahApp({super.key});

  @override
  State<DonorDarahApp> createState() => _DonorDarahAppState();
}

class _DonorDarahAppState extends State<DonorDarahApp> {
  final repo = DemoRepository();

  @override
  void dispose() {
    repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'DonorDarah Mobile',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: LoginScreen(repo: repo),
  );
}
