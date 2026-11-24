import 'package:flutter/material.dart';
import '../data/api.dart';
import '../data/repository.dart';
import 'design.dart';

class ServerPage extends StatefulWidget {
  const ServerPage(this.r, {super.key});
  final PortalRepository r;
  @override
  State<ServerPage> createState() => _Server();
}

class _Server extends State<ServerPage> with Fields {
  String channel = 'usb';
  void select(String value) {
    final address = switch (value) {
      'usb' => 'http://127.0.0.1:18080',
      'emulator' => 'http://10.0.2.2:18080',
      _ => 'http://10.0.2.2:8000',
    };
    setState(() {
      channel = value;
      ctrl('host').text = address;
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Koneksi perangkat uji')),
    body: fields([
      const Heading(
        'Hubungkan ke website',
        text: 'Pilih perangkat untuk mengakses API dari laptop.',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final item in const {
            'usb': 'HP lewat USB',
            'emulator': 'Emulator',
            'demo': 'Demo terpisah',
          }.entries)
            ChoiceChip(
              label: Text(item.value),
              selected: channel == item.key,
              onSelected: busy ? null : (_) => select(item.key),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Text(switch (channel) {
        'usb' =>
          'Jalankan Coba-HP-Windows.cmd setelah API website aktif di WSL.',
        'emulator' =>
          'Emulator Android Studio mengakses API website melalui laptop.',
        _ => 'Mode ini memakai data simulasi dari Mulai-Demo-Windows.cmd.',
      }),
      const SizedBox(height: 18),
      field(
        'host',
        'Alamat FastAPI',
        type: TextInputType.url,
        initial: widget.r.origin.isEmpty
            ? 'http://127.0.0.1:18080'
            : widget.r.origin,
      ),
      Button(
        'Uji dan hubungkan',
        () => act(() async {
          await widget.r.useServer(val('host'), demo: channel == 'demo');
          if (c.mounted && Navigator.canPop(c)) {
            Navigator.pop(c);
          }
        }),
        busy: busy,
      ),
    ]),
  );
}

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
      title: const Text('Donor Darah'),
      actions: [
        if (canChooseServer && fixedBase.isEmpty)
          IconButton(
            tooltip: 'Server pengujian',
            onPressed: () => open(c, ServerPage(widget.r)),
            icon: const Icon(Icons.dns_outlined),
          ),
      ],
    ),
    body: SafeArea(
      child: fields([
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: wine,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.bloodtype_outlined,
              color: Colors.white,
              size: 37,
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Heading(
          'Masuk ke akun Anda',
          text:
              'Gunakan akun pendonor atau pemohon yang terdaftar di Donor Darah.',
        ),
        field('email', 'Email', type: TextInputType.emailAddress),
        field('password', 'Kata sandi', secret: true),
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
            if (form.currentState!.validate()) {
              await widget.r.login(val('email'), ctrl('password').text);
            }
          }),
          busy: busy,
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => open(c, ProfileForm(widget.r, register: true)),
          child: const Text('Buat akun'),
        ),
        TextButton(
          onPressed: () => open(c, CodePage(widget.r, val('email'))),
          child: const Text('Verifikasi email saya'),
        ),
        const OrganizationLink('Kebijakan privasi', privacyUrl),
      ]),
    ),
  );
}

class ProfileForm extends StatefulWidget {
  const ProfileForm(this.r, {super.key, this.register = false});
  final PortalRepository r;
  final bool register;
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
          initial: p[key]?.toString() ?? '',
          type: type,
          max: max,
        );
    return Scaffold(
      appBar: AppBar(title: Text(reg ? 'Buat akun' : 'Ubah profil')),
      body: fields([
        if (reg)
          choice('Saya mendaftar sebagai', role, {
            'donor': 'Pendonor',
            'pemohon_donor': 'Pemohon dari institusi',
          }, (v) => setState(() => role = v)),
        f('name', donor ? 'Nama lengkap' : 'Nama penanggung jawab'),
        if (reg) ...[
          field('email', 'Email', type: TextInputType.emailAddress),
          field('password', 'Kata sandi (minimal 10 karakter)', secret: true),
        ],
        f('nomor_telepon', 'Nomor telepon', type: TextInputType.phone),
        if (donor) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tanggal lahir'),
            subtitle: Text(
              birth == null
                  ? 'Pilih tanggal'
                  : fmt(birth!.toIso8601String(), time: false),
            ),
            trailing: const Icon(Icons.event_outlined),
            onTap: busy
                ? null
                : () async {
                    final n = DateTime.now(),
                        last = DateTime(n.year - 17, n.month, n.day),
                        first = DateTime(1900);
                    final initial =
                        birth == null ||
                            birth!.isAfter(last) ||
                            birth!.isBefore(first)
                        ? last
                        : birth!;
                    final v = await showDatePicker(
                      context: c,
                      initialDate: initial,
                      firstDate: first,
                      lastDate: last,
                      initialDatePickerMode: DatePickerMode.year,
                    );
                    if (mounted && v != null) {
                      setState(() => birth = v);
                    }
                  },
          ),
          choice('Jenis kelamin', gender, {
            'male': 'Laki-laki',
            'female': 'Perempuan',
          }, (v) => setState(() => gender = v)),
          Row(
            children: [
              Expanded(
                child: choice(
                  'Golongan darah',
                  g,
                  groups,
                  (v) => setState(() => g = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: choice(
                  'Rhesus',
                  rh,
                  rhValues,
                  (v) => setState(() => rh = v),
                ),
              ),
            ],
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
          reg ? 'Daftar dan verifikasi email' : 'Simpan profil',
          () => act(() async {
            if (!form.currentState!.validate()) {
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
            if (reg) {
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

class CodePage extends StatefulWidget {
  const CodePage(this.r, this.email, {super.key, this.reset = false});
  final PortalRepository r;
  final String email;
  final bool reset;
  @override
  State<CodePage> createState() => _Code();
}

class _Code extends State<CodePage> with Fields {
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(),
    body: fields([
      Heading(
        widget.reset ? 'Pulihkan akun' : 'Verifikasi email',
        text: 'Kode enam digit berlaku selama 10 menit.',
      ),
      field(
        'email',
        'Email akun',
        initial: widget.email,
        type: TextInputType.emailAddress,
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: busy
              ? null
              : () => act(() async {
                  final v = await widget.r.auth(
                    'code/${widget.reset ? "reset" : "verify"}',
                    {'email': val('email')},
                  );
                  if (c.mounted) {
                    notice(c, v['message']);
                  }
                }),
          child: const Text('Kirim kode ke email'),
        ),
      ),
      field('code', 'Kode enam digit', max: 6, type: TextInputType.number),
      if (widget.reset) field('pwd', 'Kata sandi baru', secret: true),
      Button(
        widget.reset ? 'Simpan kata sandi' : 'Verifikasi',
        () => act(() async {
          if (!form.currentState!.validate()) {
            return;
          }
          await widget.r.auth(widget.reset ? 'reset' : 'verify', {
            'email': val('email'),
            'code': val('code'),
            if (widget.reset) 'password': ctrl('pwd').text,
          });
          if (c.mounted) {
            notice(c, 'Berhasil. Silakan masuk.');
            Navigator.pop(c);
          }
        }),
        busy: busy,
      ),
    ]),
  );
}
