import 'package:flutter/material.dart';
import '../models/laporan_harian.dart';
import '../services/laporan_api.dart';
import '../utils/format.dart';

class LaporanServerPage extends StatefulWidget {
  const LaporanServerPage({super.key});
  @override
  State<LaporanServerPage> createState() => _LaporanServerPageState();
}

class _LaporanServerPageState extends State<LaporanServerPage> {
  final _api = LaporanApi();
  DateTime _mulai = DateTime(2026, 10, 6);
  DateTime _sampai = DateTime(2026, 10, 6);
  bool _rentang = false;
  late Future<List<LaporanHarian>> _data;

  Future<List<LaporanHarian>> _ambil() async {
    final mulai = formatTanggalDatabase(_mulai);
    if (_rentang) {
      return _api.rentang(mulai, formatTanggalDatabase(_sampai));
    }
    return [await _api.harian(mulai)];
  }

  @override
  void initState() {
    super.initState();
    _data = _ambil();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _pilih(bool akhir) async {
    final nilai = await showDatePicker(
      context: context,
      initialDate: akhir ? _sampai : _mulai,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (nilai == null || !mounted) {
      return;
    }
    setState(() {
      if (akhir) {
        _sampai = nilai;
      } else {
        _mulai = nilai;
      }
      _data = _ambil();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Laporan Server'),
      actions: [
        IconButton(
          onPressed: () => setState(() => _data = _ambil()),
          icon: const Icon(Icons.refresh),
          tooltip: 'Muat ulang',
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Sumber: API FastAPI / MySQL (terpisah dari SQLite lokal).'),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Harian')),
            ButtonSegment(value: true, label: Text('Rentang')),
          ],
          selected: {_rentang},
          onSelectionChanged: (v) => setState(() {
            _rentang = v.single;
            _data = _ambil();
          }),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => _pilih(false),
          child: Text('Mulai: ${formatTanggalDatabase(_mulai)}'),
        ),
        if (_rentang)
          OutlinedButton(
            onPressed: () => _pilih(true),
            child: Text('Sampai: ${formatTanggalDatabase(_sampai)}'),
          ),
        const SizedBox(height: 12),
        FutureBuilder<List<LaporanHarian>>(
          future: _data,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Text('Gagal memuat: ${snap.error}');
            }
            return Column(
              children: [
                for (final hari in snap.data!)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hari.tanggal,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Kegiatan selesai ${hari.ringkasan.selesai}/${hari.ringkasan.jumlahKegiatan}',
                          ),
                          Text(
                            'Pemasukan: ${formatRupiah(hari.ringkasan.pemasukan)}',
                          ),
                          Text(
                            'Pengeluaran: ${formatRupiah(hari.ringkasan.pengeluaran)}',
                          ),
                          Text(
                            'Tabungan: ${formatRupiah(hari.ringkasan.tabungan)}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          for (final k in hari.perKategori)
                            Text('${k.kategori}: ${formatRupiah(k.total)}'),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
