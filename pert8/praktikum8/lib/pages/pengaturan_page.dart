import 'package:flutter/material.dart';

import '../state/pengaturan.dart';
import '../utils/format.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key, required this.pengaturan});

  final Pengaturan pengaturan;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pengaturan,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Pengaturan')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Preferensi Aplikasi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      title: const Text('Mode Gelap'),
                      value: pengaturan.modeGelap,
                      onChanged: pengaturan.aturModeGelap,
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: Pengaturan.pilihanWarna.map((warna) {
                          return ChoiceChip(
                            label: Text(warna),
                            selected: pengaturan.warna == warna,
                            onSelected: (dipilih) {
                              if (dipilih) pengaturan.aturWarna(warna);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Target Menabung',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Card(
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Text(formatRupiah(pengaturan.target)),
                    Slider(
                      min: 5000,
                      max: 100000,
                      divisions: 19,
                      value: pengaturan.target.clamp(5000, 100000).toDouble(),
                      label: formatRupiah(pengaturan.target),
                      onChanged: (nilai) =>
                          pengaturan.aturTarget(nilai.round()),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Koneksi Cloud',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Status Server'),
                  subtitle: const Text('Periksa koneksi FastAPI'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, '/status'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
