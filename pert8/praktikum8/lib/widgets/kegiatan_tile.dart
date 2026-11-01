import 'package:flutter/material.dart';

import '../models/kegiatan.dart';
import '../utils/format.dart';

class KegiatanTile extends StatelessWidget {
  const KegiatanTile({
    super.key,
    required this.kegiatan,
    required this.onCentang,
    required this.onUbah,
    required this.onHapus,
  });

  final Kegiatan kegiatan;
  final ValueChanged<bool> onCentang;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final nilai = switch (kegiatan.tipe) {
      Tipe.pemasukan => '+${formatRupiah(kegiatan.nominal)}',
      Tipe.pengeluaran => '-${formatRupiah(kegiatan.nominal)}',
      Tipe.tanpa => 'Tanpa uang',
    };
    final warna = switch (kegiatan.tipe) {
      Tipe.pemasukan => Colors.green.shade700,
      Tipe.pengeluaran => Colors.red.shade700,
      Tipe.tanpa => Theme.of(context).colorScheme.onSurfaceVariant,
    };

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 6, right: 8),
          leading: Checkbox(
            value: kegiatan.selesai,
            onChanged: (nilai) => onCentang(nilai ?? false),
            semanticLabel: 'Tandai selesai ${kegiatan.judul}',
          ),
          title: Text(
            kegiatan.judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              decoration: kegiatan.selesai ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              kegiatan.tipe == Tipe.pengeluaran
                  ? 'Pengeluaran • ${kegiatan.kategori}'
                  : kegiatan.tipe == Tipe.pemasukan
                      ? 'Pemasukan'
                      : 'Tidak melibatkan uang',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 90,
                child: Text(
                  nilai,
                  maxLines: 2,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: warna,
                    fontSize: 12,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi kegiatan',
                onSelected: (aksi) {
                  if (aksi == 'ubah') onUbah();
                  if (aksi == 'hapus') onHapus();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                  PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
