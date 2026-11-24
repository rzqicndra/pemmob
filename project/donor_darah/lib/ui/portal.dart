import 'package:flutter/material.dart';
import '../data/api.dart';
import '../data/repository.dart';
import 'auth.dart';
import 'design.dart';
import 'forms.dart';
import 'home.dart';

const titles = {
  '/jadwal': 'Jadwal donor',
  '/pendaftaran': 'Riwayat donor',
  '/lokasi': 'Lokasi donor',
  '/stok': 'Stok darah',
  '/pengajuan': 'Pengajuan darah',
  '/distribusi': 'Distribusi darah',
};

class Portal extends StatefulWidget {
  const Portal(this.r, {super.key});
  final PortalRepository r;
  @override
  State<Portal> createState() => _Portal();
}

class _Portal extends State<Portal> {
  int tab = 0;
  @override
  Widget build(BuildContext c) {
    final r = widget.r, donor = r.donor, p = r.profile!;
    final second = donor ? '/jadwal' : '/pengajuan',
        third = donor ? '/pendaftaran' : '/distribusi',
        path = tab == 1 ? second : third;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.bloodtype_outlined, color: wine),
            SizedBox(width: 8),
            Text('Donor Darah', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: SafeArea(
        child: switch (tab) {
          0 => HomePage(
            r,
            primary: () => setState(() => tab = 1),
            history: () => setState(() => tab = 2),
            stock: () => open(c, RecordPage(r, '/stok')),
            places: () => open(c, RecordPage(r, '/lokasi')),
          ),
          3 => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Heading('Profil saya'),
              CardBox(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['name'],
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    line('Email', p['email']),
                    line('Telepon', p['nomor_telepon']),
                    line(
                      donor ? 'Kode pendonor' : 'Kode institusi',
                      p[donor ? 'kode_pendonor' : 'kode_rumah_sakit'],
                    ),
                    if (donor)
                      line('Golongan darah', group(p))
                    else ...[
                      line('Institusi', p['nama_rumah_sakit']),
                      line('Nomor izin', p['nomor_izin']),
                      line('Verifikasi', label(p['status_verifikasi'])),
                      line('Catatan petugas', p['alasan_penolakan']),
                    ],
                    line(
                      'Alamat',
                      [
                        p['alamat'],
                        p['kota'],
                        p['provinsi'],
                      ].whereType<String>().join(', '),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => open(c, ProfileForm(r)),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah profil'),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await r.loadProfile();
                    if (c.mounted) {
                      notice(c, 'Profil sudah diperbarui.');
                    }
                  } catch (e) {
                    if (c.mounted) {
                      notice(c, clean(e));
                    }
                  }
                },
                child: const Text('Muat ulang profil'),
              ),
              TextButton.icon(
                onPressed: () async {
                  try {
                    await r.logout();
                  } catch (e) {
                    if (c.mounted) {
                      notice(c, clean(e));
                    }
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Keluar dari akun'),
              ),
              const OrganizationLink('Kebijakan privasi', privacyUrl),
              const OrganizationLink('Ajukan penghapusan akun', deletionUrl),
            ],
          ),
          _ => Records(r, path, key: ValueKey(path)),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(
              donor
                  ? Icons.calendar_month_outlined
                  : Icons.description_outlined,
            ),
            label: donor ? 'Jadwal' : 'Pengajuan',
          ),
          NavigationDestination(
            icon: Icon(donor ? Icons.history : Icons.local_shipping_outlined),
            label: donor ? 'Riwayat' : 'Distribusi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class RecordPage extends StatelessWidget {
  const RecordPage(this.r, this.path, {super.key});
  final PortalRepository r;
  final String path;
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(child: Records(r, path)),
  );
}

class Records extends StatefulWidget {
  const Records(this.r, this.path, {super.key});
  final PortalRepository r;
  final String path;
  @override
  State<Records> createState() => _Records();
}

class _Records extends State<Records> {
  List<Data> items = [];
  int? next;
  String? error, updated;
  bool loading = true, loadingMore = false;
  int generation = 0;
  String query = '';
  bool available = false;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    fetch();
  }

  Future<void> fetch({bool more = false}) async {
    if (more && (next == null || loading || loadingMore)) {
      return;
    }
    final run = ++generation;
    setState(() {
      error = null;
      loading = !more;
      loadingMore = more;
    });
    try {
      if (widget.path == '/pengajuan' && !more) {
        await widget.r.loadProfile();
      }
      final path = widget.path == '/jadwal'
          ? Uri(
              path: widget.path,
              queryParameters: query.isEmpty && !available
                  ? null
                  : {
                      if (query.isNotEmpty) 'q': query,
                      if (available) 'tersedia': 'true',
                    },
            ).toString()
          : widget.path;
      final v = await widget.r.page(path, next: more ? next : null);
      if (!mounted || generation != run) {
        return;
      }
      final data = (v['items'] as List).cast<Data>();
      setState(() {
        items = more ? [...items, ...data] : [...data];
        next = v['next'];
        updated = v['diperbarui_pada'];
      });
    } catch (e) {
      if (mounted && generation == run) {
        setState(() => error = clean(e));
      }
    } finally {
      if (mounted && generation == run) {
        setState(() {
          loading = false;
          loadingMore = false;
        });
      }
    }
  }

  Future<void> send(Widget w) async {
    final number = await open<String>(context, w);
    if (mounted && number != null) {
      notice(context, 'Tersimpan dengan nomor $number.');
      await fetch();
    }
  }

  Future<void> cancel(Data row) async {
    String reason = '';
    final result = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => AlertDialog(
          title: const Text('Batalkan pendaftaran?'),
          content: TextField(
            autofocus: true,
            maxLength: 1000,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Alasan pembatalan'),
            onChanged: (s) => refresh(() => reason = s.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: reason.length < 3
                  ? null
                  : () => Navigator.pop(c, reason),
              child: const Text('Batalkan pendaftaran'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    try {
      await widget.r.cancel(row['id'], result);
      if (mounted) {
        await fetch();
      }
    } catch (e) {
      if (mounted) {
        notice(context, clean(e));
      }
    }
  }

  Future<void> save(Data row) async {
    final delivery = widget.path == '/distribusi';
    try {
      final ok = await widget.r.saveReceipt(
        delivery ? 'distribusi' : 'pengajuan',
        row['id'],
        row[delivery ? 'nomor_distribusi' : 'nomor_permintaan'],
      );
      if (mounted && ok) {
        notice(context, 'Bukti PDF tersimpan.');
      }
    } catch (e) {
      if (mounted) {
        notice(context, clean(e));
      }
    }
  }

  Widget card(Data x) {
    final path = widget.path, status = x['status'];
    String title;
    final rows = <Widget>[];
    switch (path) {
      case '/jadwal':
        title = x['judul'];
        rows.addAll([
          line('Lokasi', x['lokasi']),
          line('Alamat', x['alamat']),
          line('Mulai', fmt(x['mulai_pada'])),
          line('Kuota tersisa', '${x["sisa"]} dari ${x["kuota"]}'),
          line('Pendaftaran ditutup', fmt(x['pendaftaran_ditutup_pada'])),
          line('Keterangan', x['deskripsi']),
          if (x['bisa_daftar'] == true)
            TextButton(
              onPressed: () => send(Screening(widget.r, x)),
              child: const Text('Daftar donor'),
            )
          else
            line(
              'Pendaftaran',
              x['pernah_daftar'] == true
                  ? 'Sudah pernah terdaftar'
                  : x['sisa'] == 0
                  ? 'Kuota penuh'
                  : 'Di luar masa pendaftaran',
            ),
        ]);
        break;
      case '/pendaftaran':
        title = x['judul'];
        rows.addAll([
          line('Nomor', x['nomor_pendaftaran']),
          line('Jadwal', fmt(x['mulai_pada'])),
          line('Lokasi', x['lokasi']),
          if (['pending', 'approved'].contains(status))
            TextButton(
              onPressed: () => cancel(x),
              child: const Text('Batalkan pendaftaran'),
            ),
        ]);
        break;
      case '/lokasi':
        title = x['nama'];
        rows.addAll([
          line(
            'Alamat',
            [
              x['alamat'],
              x['kota'],
              x['provinsi'],
            ].whereType<String>().join(', '),
          ),
          TextButton.icon(
            onPressed: () async {
              final q = x['latitude'] != null && x['longitude'] != null
                  ? '${x["latitude"]},${x["longitude"]}'
                  : '${x["nama"]}, ${x["alamat"]}, ${x["kota"]}';
              try {
                await device.invokeMethod<void>('maps', q);
              } catch (_) {
                if (mounted) {
                  notice(context, 'Aplikasi peta belum tersedia.');
                }
              }
            },
            icon: const Icon(Icons.map_outlined),
            label: const Text('Buka peta'),
          ),
        ]);
        break;
      case '/pengajuan':
        title = x['nomor_permintaan'];
        rows.addAll([
          line('Kebutuhan', '${group(x)} · ${x["jumlah_kantong"]} kantong'),
          line('Referensi pasien', x['referensi_pasien']),
          line('Dokter', x['nama_dokter']),
          line('Urgensi', label(x['tingkat_urgensi'])),
          line('Dibutuhkan', fmt(x['dibutuhkan_pada'])),
          line('Catatan', x['catatan']),
        ]);
        break;
      default:
        title = x['nomor_distribusi'];
        rows.addAll([
          line('Pengajuan', x['nomor_permintaan']),
          if (x['dijadwalkan_pada'] != null)
            line('Jadwal', fmt(x['dijadwalkan_pada'])),
          if (x['diserahkan_pada'] != null)
            line('Diserahkan', fmt(x['diserahkan_pada'])),
          line('Penerima', x['nama_penerima']),
        ]);
    }
    if (path == '/pengajuan' || path == '/distribusi') {
      rows.add(
        TextButton.icon(
          onPressed: () => save(x),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Simpan bukti PDF'),
        ),
      );
    }
    return CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          if (status != null)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Pill(status),
            ),
          ...rows,
          line('Alasan penolakan', x['alasan_penolakan']),
          line('Alasan pembatalan', x['alasan_pembatalan']),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final path = widget.path;
    return RefreshIndicator(
      onRefresh: fetch,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Heading(
            titles[path]!,
            text: path == '/stok'
                ? 'Kantong yang tersedia, lolos pemeriksaan mutu, dan belum kedaluwarsa.'
                : null,
          ),
          if (path == '/jadwal') ...[
            TextField(
              controller: search,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Cari jadwal, lokasi, atau kota',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: 'Cari jadwal',
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    query = search.text.trim();
                    fetch();
                  },
                ),
              ),
              onSubmitted: (value) {
                query = value.trim();
                fetch();
              },
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Bisa didaftari'),
                selected: available,
                onSelected: (value) {
                  available = value;
                  query = search.text.trim();
                  fetch();
                },
              ),
            ),
          ],
          if (path == '/pengajuan') ...[
            if (widget.r.profile?['status_verifikasi'] == 'approved')
              Button('Ajukan kebutuhan', () => send(NeedForm(widget.r)))
            else
              CardBox(
                Text(
                  'Status institusi: ${label(widget.r.profile?["status_verifikasi"])}. Pengajuan dibuka setelah disetujui petugas.',
                ),
              ),
            const SizedBox(height: 10),
          ],
          if (error != null) Failure(error!, retry: fetch),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (items.isEmpty && error == null)
            CardBox(
              Text(switch (path) {
                '/jadwal' =>
                  query.isNotEmpty || available
                      ? 'Tidak ada jadwal yang sesuai pencarian.'
                      : 'Belum ada jadwal donor yang dipublikasikan.',
                '/pendaftaran' => 'Anda belum pernah mendaftar donor.',
                '/pengajuan' => 'Belum ada pengajuan dari institusi ini.',
                '/distribusi' => 'Belum ada distribusi untuk institusi ini.',
                _ => 'Belum ada data.',
              }),
            ),
          if (!loading && path == '/stok') ...[
            if (updated != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('Diperbarui ${fmt(updated)}'),
              ),
            if (items.isNotEmpty) StockTable(items),
          ] else if (!loading)
            for (final v in items) card(v),
          if (!loading && next != null)
            OutlinedButton(
              onPressed: loadingMore ? null : () => fetch(more: true),
              child: Text(loadingMore ? 'Memuat…' : 'Muat lebih banyak'),
            ),
        ],
      ),
    );
  }
}
