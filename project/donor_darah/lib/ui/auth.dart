import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../data/api.dart';
import '../data/repository.dart';
import 'design.dart';
part 'google_flow.dart';

class LoginPage extends StatefulWidget {
  const LoginPage(this.r, {super.key});
  final PortalRepository r;
  @override
  State<LoginPage> createState() => _Login();
}

class _Login extends State<LoginPage> with Fields {
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bloodtype_outlined, color: wine),
          SizedBox(width: 8),
          Text('Donor Darah'),
        ],
      ),
    ),
    body: SafeArea(
      child: fields([
        const SizedBox(height: 16),
        const Heading(
          'Masuk',
          text: 'Masuk untuk mendaftar donor atau memantau pengajuan darah.',
        ),
        field(
          'email',
          'Email',
          type: TextInputType.emailAddress,
          autofill: const [AutofillHints.username],
        ),
        field(
          'password',
          'Kata sandi',
          secret: true,
          autofill: const [AutofillHints.password],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () =>
                open(c, CodePage(widget.r, val('email'), reset: true)),
            child: const Text('Lupa kata sandi?'),
          ),
        ),
        Button(
          'Masuk',
          () => act(() async {
            if (valid()) {
              try {
                await widget.r.login(val('email'), ctrl('password').text);
              } on ApiError catch (e) {
                if (e.action != 'verify_email') {
                  rethrow;
                }
                if (c.mounted) {
                  await open(
                    c,
                    CodePage(widget.r, val('email'), allowResend: true),
                  );
                }
              }
            }
          }),
          busy: busy,
        ),
        GoogleEntry(widget.r),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Belum punya akun?'),
            TextButton(
              onPressed: busy
                  ? null
                  : () => open(c, ProfileForm(widget.r, register: true)),
              child: const Text('Buat akun'),
            ),
          ],
        ),
        const OrganizationLink('Kebijakan privasi', privacyUrl),
      ]),
    ),
  );
}

class ProfileForm extends StatefulWidget {
  const ProfileForm(this.r, {super.key, this.register = false, this.identity});
  final PortalRepository r;
  final bool register;
  final GoogleCredential? identity;
  @override
  State<ProfileForm> createState() => _ProfileForm();
}

class _ProfileForm extends State<ProfileForm> with Fields {
  late String role;
  String? g, rh, gender;
  DateTime? birth;
  bool consent = false;
  @override
  void initState() {
    super.initState();
    final p = widget.r.profile ?? {};
    role = p['role'] ?? 'donor';
    g = p['golongan_darah'];
    rh = p['rhesus'];
    gender = p['jenis_kelamin'];
    birth = DateTime.tryParse(p['tanggal_lahir'] ?? '');
    consent = p['bersedia_dihubungi'] == true;
  }

  @override
  Widget build(BuildContext c) {
    final p = widget.r.profile ?? {},
        reg = widget.register,
        donor = role == 'donor';
    Widget f(String key, String title, {TextInputType? type, int? max}) =>
        field(
          key,
          title,
          initial:
              p[key]?.toString() ??
              (key == 'name' ? widget.identity?.name : null) ??
              '',
          type: type,
          max: max,
        );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          reg
              ? (widget.identity != null ? 'Lengkapi profil' : 'Buat akun')
              : 'Ubah profil',
        ),
      ),
      body: fields([
        if (reg && widget.identity == null)
          GoogleEntry(widget.r, register: true),
        if (widget.identity != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(widget.identity!.email),
          ),
        if (reg)
          choice('Saya mendaftar sebagai', role, {
            'donor': 'Pendonor',
            'pemohon_donor': 'Pemohon dari institusi',
          }, (v) => setState(() => role = v)),
        f('name', donor ? 'Nama lengkap' : 'Nama penanggung jawab'),
        if (reg && widget.identity == null) ...[
          field('email', 'Email', type: TextInputType.emailAddress),
          field(
            'password',
            'Kata sandi',
            secret: true,
            autofill: const [AutofillHints.newPassword],
            check: passwordCheck,
          ),
        ],
        f('nomor_telepon', 'Nomor telepon', type: TextInputType.phone),
        if (donor) ...[
          BirthField(birth, busy ? null : (v) => setState(() => birth = v)),
          choice('Jenis kelamin', gender, {
            'male': 'Laki-laki',
            'female': 'Perempuan',
          }, (v) => setState(() => gender = v)),
          FormPair(
            choice('Golongan darah', g, groups, (v) => setState(() => g = v)),
            choice('Rhesus', rh, rhValues, (v) => setState(() => rh = v)),
          ),
        ] else ...[
          f('nama_rumah_sakit', 'Nama institusi'),
          f('nomor_izin', 'Nomor izin institusi', max: 100),
        ],
        f('alamat', 'Alamat'),
        f('kota', 'Kota / kabupaten'),
        f('provinsi', 'Provinsi'),
        if (donor)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: consent,
            onChanged: busy
                ? null
                : (v) => setState(() => consent = v ?? false),
            title: const Text('Saya bersedia dihubungi terkait donor darah.'),
          )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text(
              'Petugas meninjau identitas dan alamat institusi sebelum pengajuan dapat dikirim.',
            ),
          ),
        Button(
          reg
              ? (widget.identity == null ? 'Daftar' : 'Selesaikan pendaftaran')
              : 'Simpan profil',
          () => act(() async {
            if (!valid()) {
              return;
            }
            if (donor && birth == null) {
              throw const ApiError('Pilih tanggal lahir.');
            }
            final data = <String, dynamic>{
              for (final k in [
                'name',
                'nomor_telepon',
                'alamat',
                'kota',
                'provinsi',
              ])
                k: val(k),
              if (donor) ...{
                'tanggal_lahir': birth!.toIso8601String().split('T').first,
                'jenis_kelamin': gender,
                'golongan_darah': g,
                'rhesus': rh,
                'bersedia_dihubungi': consent,
              } else ...{
                'nama_rumah_sakit': val('nama_rumah_sakit'),
                'nomor_izin': val('nomor_izin'),
              },
            };
            if (reg && widget.identity != null) {
              final id = widget.identity!;
              final result = await widget.r.google(
                id.token,
                registration: {...data, 'role': role},
              );
              if (c.mounted) {
                await googleNext(c, widget.r, id, result, replace: true);
              }
            } else if (reg) {
              if (ctrl('password').text.length < 10) {
                throw const ApiError(
                  'Gunakan minimal 10 karakter untuk kata sandi.',
                );
              }
              final email = val('email');
              final result = await widget.r.auth('register', {
                ...data,
                'email': email,
                'role': role,
                'password': ctrl('password').text,
              });
              if (!c.mounted) {
                return;
              }
              notice(c, result['message']);
              Navigator.pushReplacement(
                c,
                MaterialPageRoute(builder: (_) => CodePage(widget.r, email)),
              );
            } else {
              await widget.r.contact(data);
              if (c.mounted) {
                Navigator.pop(c, true);
              }
            }
          }),
          busy: busy,
        ),
      ]),
    );
  }
}

String? passwordCheck(String s) =>
    s.length < 10 ? 'Gunakan minimal 10 karakter.' : null;

class CodePage extends StatefulWidget {
  const CodePage(
    this.r,
    this.email, {
    super.key,
    this.reset = false,
    this.allowResend = false,
  });
  final PortalRepository r;
  final String email;
  final bool reset, allowResend;
  @override
  State<CodePage> createState() => _Code();
}

class _Code extends State<CodePage> with Fields {
  late bool sent;
  late String address;
  int seconds = 0;
  Timer? timer;
  String get purpose => widget.reset ? 'reset' : 'verify';
  @override
  void initState() {
    super.initState();
    address = widget.email;
    sent = !widget.reset;
    if (sent && !widget.allowResend) {
      cooldown();
    }
  }

  void cooldown() {
    timer?.cancel();
    seconds = 30;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => seconds--);
      if (seconds <= 0) {
        t.cancel();
      }
    });
  }

  Future<void> send() async {
    final target = sent ? address : val('email');
    if (!sent && !valid()) {
      return;
    }
    await widget.r.auth('code/$purpose', {'email': target});
    if (!mounted) {
      return;
    }
    setState(() {
      address = target;
      sent = true;
      cooldown();
    });
    if (widget.reset) {
      notice(context, 'Jika email terdaftar, kode akan dikirim.');
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(),
    body: fields([
      Heading(
        sent
            ? (widget.reset ? 'Atur ulang kata sandi' : 'Periksa email Anda')
            : 'Pulihkan akun',
        text: sent
            ? 'Masukkan kode enam digit untuk $address. Kode berlaku 10 menit.'
            : 'Masukkan email akun untuk menerima kode pemulihan.',
      ),
      if (!sent) ...[
        field(
          'email',
          'Email akun',
          initial: address,
          type: TextInputType.emailAddress,
          autofill: const [AutofillHints.email],
        ),
        Button('Kirim kode ke email', () => act(send), busy: busy),
      ] else ...[
        field(
          'code',
          'Kode enam digit',
          type: TextInputType.number,
          max: 6,
          digits: true,
          autofill: const [AutofillHints.oneTimeCode],
          check: (v) => v.length == 6 ? null : 'Masukkan enam digit.',
        ),
        if (widget.reset)
          field(
            'pwd',
            'Kata sandi baru',
            secret: true,
            check: passwordCheck,
            autofill: const [AutofillHints.newPassword],
          ),
        Button(
          widget.reset ? 'Simpan kata sandi' : 'Verifikasi email',
          () => act(() async {
            if (!valid()) {
              return;
            }
            await widget.r.auth(purpose, {
              'email': address,
              'code': val('code'),
              if (widget.reset) 'password': ctrl('pwd').text,
            });
            if (c.mounted) {
              notice(
                c,
                widget.reset
                    ? 'Kata sandi tersimpan. Silakan masuk.'
                    : 'Email terverifikasi. Silakan masuk.',
              );
              Navigator.of(c).popUntil((route) => route.isFirst);
            }
          }),
          busy: busy,
        ),
        TextButton(
          onPressed: busy || seconds > 0 ? null : () => act(send),
          child: Text(
            seconds > 0
                ? 'Kirim ulang dalam $seconds detik'
                : 'Kirim ulang kode',
          ),
        ),
        if (widget.reset)
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    sent = false;
                    error = null;
                    ctrl('code').clear();
                    ctrl('pwd').clear();
                    timer?.cancel();
                  }),
            child: const Text('Ubah alamat email'),
          ),
      ],
    ]),
  );
}
