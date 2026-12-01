part of 'auth.dart';

class GoogleCredential {
  const GoogleCredential(this.token, this.email, this.name);
  final String token, email;
  final String? name;
}

String? _initializedFor;
Future<GoogleCredential?> chooseGoogle(String audience) async {
  final sdk = GoogleSignIn.instance;
  try {
    if (_initializedFor != audience) {
      await sdk.initialize(serverClientId: audience);
      _initializedFor = audience;
    }
    final account = await sdk.authenticate();
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) {
      throw const ApiError('Sesi Google belum tersedia. Pilih akun kembali.');
    }
    return GoogleCredential(token, account.email, account.displayName);
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return null;
    }
    throw const ApiError(
      'Akun Google belum dapat digunakan. Coba lagi atau masuk dengan email.',
    );
  }
}

Future<void> googleNext(
  BuildContext c,
  PortalRepository repo,
  GoogleCredential id,
  Data result, {
  bool replace = false,
}) async {
  if (result.containsKey('access_token')) {
    return;
  }
  final email = result['email'] as String? ?? id.email;
  final page = switch (result['step']) {
    'complete_profile' => ProfileForm(
      repo,
      register: true,
      identity: GoogleCredential(id.token, email, id.name),
    ),
    'confirm_password' => _ConfirmGoogle(repo, id),
    'verify_email' => CodePage(repo, email),
    _ => throw const ApiError(
      'Langkah masuk belum dapat dilanjutkan. Coba kembali.',
    ),
  };
  if (replace) {
    await Navigator.pushReplacement(c, MaterialPageRoute(builder: (_) => page));
  } else {
    await open(c, page);
  }
}

class GoogleEntry extends StatefulWidget {
  const GoogleEntry(
    this.repo, {
    super.key,
    this.register = false,
    this.choose = chooseGoogle,
  });
  final PortalRepository repo;
  final bool register;
  final Future<GoogleCredential?> Function(String) choose;
  @override
  State<GoogleEntry> createState() => _GoogleEntry();
}

class _GoogleEntry extends State<GoogleEntry> {
  late Future<String?> provider = widget.repo.googleClientId();
  bool busy = false;
  String? error;
  Future<void> signIn(String audience) async {
    if (busy) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final id = await widget.choose(audience);
      if (id == null || !mounted) {
        return;
      }
      try {
        final result = await widget.repo.google(id.token);
        if (mounted) {
          await googleNext(context, widget.repo, id, result);
        }
      } on ApiError catch (e) {
        if (e.action != 'verify_email') {
          rethrow;
        }
        if (mounted) {
          await open(
            context,
            CodePage(widget.repo, id.email, allowResend: true),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = clean(e));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext c) => FutureBuilder<String?>(
    future: provider,
    builder: (c, snap) {
      if (snap.hasError) {
        if (snap.error is ApiError && (snap.error as ApiError).status == 404) {
          return const SizedBox.shrink();
        }
        return TextButton(
          onPressed: () =>
              setState(() => provider = widget.repo.googleClientId()),
          child: const Text('Muat ulang opsi masuk'),
        );
      }
      final audience = snap.data;
      if (audience == null || audience.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : () => signIn(audience),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xff1f1f1f),
              ),
              icon: Image.asset(
                'assets/google.png',
                width: 20,
                height: 20,
                excludeFromSemantics: true,
              ),
              label: Text(
                busy
                    ? 'Menghubungkan…'
                    : widget.register
                    ? 'Daftar dengan Google'
                    : 'Masuk dengan Google',
              ),
            ),
            if (error != null) Failure(error!),
          ],
        ),
      );
    },
  );
}

class _ConfirmGoogle extends StatefulWidget {
  const _ConfirmGoogle(this.repo, this.id);
  final PortalRepository repo;
  final GoogleCredential id;
  @override
  State<_ConfirmGoogle> createState() => _ConfirmGoogleState();
}

class _ConfirmGoogleState extends State<_ConfirmGoogle> with Fields {
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(),
    body: fields([
      Heading(
        'Hubungkan akun Google',
        text:
            'Akun Donor Darah untuk ${widget.id.email} sudah ada. Masukkan kata sandi akun tersebut.',
      ),
      field(
        'password',
        'Kata sandi akun',
        secret: true,
        autofill: const [AutofillHints.password],
      ),
      Button(
        'Hubungkan dan masuk',
        () => act(() async {
          if (!valid()) {
            return;
          }
          try {
            final result = await widget.repo.google(
              widget.id.token,
              password: ctrl('password').text,
            );
            if (c.mounted) {
              await googleNext(
                c,
                widget.repo,
                widget.id,
                result,
                replace: true,
              );
            }
          } on ApiError catch (e) {
            if (e.action != 'verify_email') {
              rethrow;
            }
            if (c.mounted) {
              await open(
                c,
                CodePage(widget.repo, widget.id.email, allowResend: true),
              );
            }
          }
        }),
        busy: busy,
      ),
      TextButton(
        onPressed: busy
            ? null
            : () =>
                  open(c, CodePage(widget.repo, widget.id.email, reset: true)),
        child: const Text('Lupa kata sandi?'),
      ),
    ]),
  );
}
