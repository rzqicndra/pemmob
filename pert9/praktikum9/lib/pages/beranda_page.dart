import 'dart:async';

import 'package:flutter/material.dart';

import '../data/db_helper.dart';
import '../models/kegiatan.dart';
import '../state/pengaturan.dart';
import '../utils/format.dart';
import '../widgets/kegiatan_tile.dart';
import '../widgets/ringkasan_card.dart';
import 'form_kegiatan_page.dart';

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.pengaturan});
  final Pengaturan pengaturan;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _DataHari {
  const _DataHari(this.kegiatan, this.ringkasan);
  final List<Kegiatan> kegiatan;
  final Ringkasan ringkasan;
}

class _BerandaPageState extends State<BerandaPage> {
  final _pencarian = TextEditingController();
  Timer? _debounce;
  Tipe? _filter;
  late Future<_DataHari> _future;
  _DataHari? _dataTerakhir;

  @override
  void initState() {
    super.initState();
    _future = _ambil();
    versiData.addListener(_muat);
  }

  Future<_DataHari> _ambil() async {
    final tanggal = formatTanggalDatabase(DateTime.now());
    final hasil = await Future.wait<Object>([
      DbHelper.cariPada(tanggal, pencarian: _pencarian.text, tipe: _filter),
      DbHelper.ringkasan(tanggal),
    ]);
    return _DataHari(hasil[0] as List<Kegiatan>, hasil[1] as Ringkasan);
  }

  void _muat() {
    if (mounted) setState(() => _future = _ambil());
  }

  void _cari(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _muat);
  }

  Future<void> _form([Kegiatan? kegiatan]) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => FormKegiatanPage(kegiatan: kegiatan)),
    );
  }

  Future<void> _hapus(Kegiatan kegiatan) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kegiatan?'),
        content: Text('"${kegiatan.judul}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju == true && kegiatan.id != null) {
      await DbHelper.hapus(kegiatan.id!);
    }
  }

  @override
  void dispose() {
    versiData.removeListener(_muat);
    _debounce?.cancel();
    _pencarian.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TabungKu — Hari Ini'),
        actions: [
          IconButton(
            onPressed: _muat,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add),
        label: const Text('Kegiatan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Text(formatTanggalPanjang(DateTime.now())),
          const SizedBox(height: 14),
          TextField(
            controller: _pencarian,
            onChanged: _cari,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: 'Cari kegiatan / kategori',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () {
                  _debounce?.cancel();
                  _pencarian.clear();
                  _muat();
                },
                icon: const Icon(Icons.close),
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Tipe?>(
            initialValue: _filter,
            decoration: const InputDecoration(
              labelText: 'Filter jenis',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem<Tipe?>(value: null, child: Text('Semua jenis')),
              DropdownMenuItem<Tipe?>(
                value: Tipe.tanpa,
                child: Text('Tanpa uang'),
              ),
              DropdownMenuItem<Tipe?>(
                value: Tipe.pemasukan,
                child: Text('Pemasukan'),
              ),
              DropdownMenuItem<Tipe?>(
                value: Tipe.pengeluaran,
                child: Text('Pengeluaran'),
              ),
            ],
            onChanged: (tipe) => setState(() {
              _filter = tipe;
              _future = _ambil();
            }),
          ),
          const SizedBox(height: 12),
          FutureBuilder<_DataHari>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasData) _dataTerakhir = snapshot.data;
              final data = snapshot.data ?? _dataTerakhir;
              if (data == null && snapshot.hasError) {
                return Center(
                  child: Text('Gagal memuat data: ${snapshot.error}'),
                );
              }
              if (data == null)
                return const Center(child: CircularProgressIndicator());
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RingkasanCard(
                    ringkasan: data.ringkasan,
                    target: widget.pengaturan.target,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Daftar Kegiatan (${data.kegiatan.length})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(),
                  if (data.kegiatan.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: Text('Belum ada kegiatan yang cocok.'),
                      ),
                    ),
                  ...data.kegiatan.map(
                    (kegiatan) => KegiatanTile(
                      key: ValueKey(kegiatan.id),
                      kegiatan: kegiatan,
                      onSelesai: (selesai) async {
                        if (kegiatan.id != null) {
                          await DbHelper.ubahSelesai(kegiatan.id!, selesai);
                        }
                      },
                      onUbah: () => _form(kegiatan),
                      onHapus: () => _hapus(kegiatan),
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
}
