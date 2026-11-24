import 'package:flutter/material.dart';
import '../data/api.dart';
import '../data/repository.dart';
import 'design.dart';

class HomePage extends StatefulWidget {
  const HomePage(
    this.repo, {
    required this.primary,
    required this.history,
    required this.stock,
    required this.places,
    super.key,
  });
  final PortalRepository repo;
  final VoidCallback primary, history, stock, places;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Data?>> summary = load();
  Future<List<Data?>> load() {
    final repo = widget.repo;
    final paths = repo.donor
        ? ['/jadwal?tersedia=true&limit=1', '/pendaftaran?limit=1']
        : ['/pengajuan?limit=1', '/distribusi?limit=1'];
    return Future.wait(
      paths.map((path) async {
        final page = await repo.page(path);
        return (page['items'] as List).cast<Data>().firstOrNull;
      }),
    );
  }

  Future<void> refresh() async {
    final pending = load();
    setState(() => summary = pending);
    try {
      await Future.wait([pending, widget.repo.loadProfile()]);
    } catch (e) {
      if (mounted) notice(context, clean(e));
    }
  }

  @override
  Widget build(BuildContext c) {
    final p = widget.repo.profile!, donor = widget.repo.donor;
    final name = (p['name'] as String? ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          Text(
            donor ? 'Ruang pendonor' : 'Ruang institusi',
            style: const TextStyle(color: wine, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Heading(
            donor
                ? (name.isEmpty ? 'Beranda pendonor' : 'Halo, $name')
                : p['nama_rumah_sakit'] ?? 'Beranda institusi',
          ),
          if (!donor)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Verifikasi institusi'),
                  Pill(p['status_verifikasi']),
                ],
              ),
            ),
          FutureBuilder<List<Data?>>(
            future: summary,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: LinearProgressIndicator(
                    semanticsLabel: 'Memuat ringkasan',
                  ),
                );
              }
              if (snapshot.hasError) {
                return Failure(clean(snapshot.error!), retry: refresh);
              }
              final first = snapshot.data![0], last = snapshot.data![1];
              final title = first?[donor ? 'judul' : 'nomor_permintaan'];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: wine,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Icon(
                              donor
                                  ? Icons.event_available_outlined
                                  : Icons.assignment_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                            Text(
                              donor
                                  ? 'Jadwal terbuka terdekat'
                                  : 'Pengajuan terakhir',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          title ??
                              (donor
                                  ? 'Belum ada jadwal terbuka'
                                  : 'Belum ada pengajuan'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          first == null
                              ? (donor
                                    ? 'Periksa jadwal untuk melihat agenda yang sudah diumumkan.'
                                    : 'Kebutuhan darah yang diajukan akan muncul di sini.')
                              : (donor
                                    ? '${fmt(first["mulai_pada"])}\n${first["lokasi"]} · ${first["sisa"]} tempat tersisa'
                                    : '${group(first)} · ${first["jumlah_kantong"]} kantong · ${label(first["status"])}'),
                          style: const TextStyle(
                            color: Colors.white,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: widget.primary,
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: wine,
                          ),
                          label: Text(
                            donor ? 'Lihat jadwal' : 'Buka pengajuan',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    donor ? 'Pendaftaran terakhir' : 'Distribusi terakhir',
                    style: Theme.of(c).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  CardBox(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (last == null)
                          Text(
                            donor
                                ? 'Anda belum memiliki pendaftaran.'
                                : 'Belum ada distribusi untuk institusi ini.',
                          )
                        else ...[
                          Text(
                            donor ? last['judul'] : last['nomor_distribusi'],
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            donor
                                ? last['nomor_pendaftaran']
                                : last['nomor_permintaan'],
                          ),
                          const SizedBox(height: 8),
                          Pill(last['status']),
                          TextButton(
                            onPressed: widget.history,
                            child: Text(
                              donor ? 'Lihat riwayat' : 'Lihat distribusi',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          Text(
            'Layanan',
            style: Theme.of(
              c,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          CardBox(
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.water_drop_outlined, color: wine),
                  title: const Text('Stok darah'),
                  subtitle: const Text('Ketersediaan per golongan dan rhesus'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.stock,
                ),
                if (donor) ...[
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.place_outlined, color: wine),
                    title: const Text('Lokasi donor'),
                    subtitle: const Text('Alamat dan petunjuk arah'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: widget.places,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StockTable extends StatelessWidget {
  const StockTable(this.items, {super.key});
  final List<Data> items;
  @override
  Widget build(BuildContext c) {
    final values = {
      for (final row in items)
        '${row["golongan_darah"]}/${row["rhesus"]}': row['jumlah'],
    };
    Widget cell(String text, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500),
      ),
    );
    return CardBox(
      Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: const TableBorder(horizontalInside: BorderSide(color: border)),
        children: [
          TableRow(
            children: [
              'Golongan',
              'Rh positif',
              'Rh negatif',
            ].map((t) => cell(t, bold: true)).toList(),
          ),
          for (final group in ['A', 'B', 'AB', 'O'])
            TableRow(
              children: [
                cell(group, bold: true),
                for (final rh in ['positive', 'negative'])
                  Semantics(
                    label:
                        '$group, ${rh == "positive" ? "rhesus positif" : "rhesus negatif"}',
                    child: cell('${values["$group/$rh"] ?? "—"}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
