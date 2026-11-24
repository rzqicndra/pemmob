import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'data/repository.dart';
import 'ui/design.dart';
import 'ui/auth.dart';
import 'ui/portal.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dates();
  runApp(
    ChangeNotifierProvider(
      create: (_) => PortalRepository()..start(),
      child: const DonorApp(),
    ),
  );
}

class DonorApp extends StatelessWidget {
  const DonorApp({super.key});
  @override
  Widget build(BuildContext c) {
    final r = c.watch<PortalRepository>();
    final screen = !r.ready
        ? 'loading'
        : r.signedIn
        ? 'member'
        : r.error != null
        ? 'error'
        : r.configured
        ? 'login'
        : 'server';
    return MaterialApp(
      key: ValueKey(screen),
      title: 'Donor Darah',
      debugShowCheckedModeBanner: false,
      theme: theme(),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: switch (screen) {
        'loading' => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        'login' => LoginPage(r),
        'server' => ServerPage(r),
        'member' => Portal(r),
        _ => Scaffold(
          appBar: AppBar(title: const Text('Donor Darah')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Heading('Sesi belum dapat dibuka'),
              Failure(r.error!, retry: r.start),
              if (r.hasSession)
                TextButton(
                  onPressed: r.clear,
                  child: const Text('Kembali ke halaman masuk'),
                ),
            ],
          ),
        ),
      },
    );
  }
}
