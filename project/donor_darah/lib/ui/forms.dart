import 'package:flutter/material.dart';
import '../data/api.dart';
import '../data/repository.dart';
import 'design.dart';

class Screening extends StatefulWidget {
  const Screening(this.r, this.event, {super.key});
  final PortalRepository r;
  final Data event;
  @override
  State<Screening> createState() => _Screening();
}

class _Screening extends State<Screening> with Fields {
  final answers = <String, bool>{};
  bool agreed = false;
  String key = uuid(), previous = '';
  static const questions = {
    'sehat_hari_ini': 'Apakah Anda merasa sehat hari ini?',
    'sedang_minum_obat': 'Apakah Anda sedang mengonsumsi obat tertentu?',
    'operasi_terakhir': 'Apakah Anda baru menjalani operasi?',
    'cukup_tidur': 'Apakah Anda sudah tidur dengan cukup?',
    'sudah_makan': 'Apakah Anda sudah makan sebelum donor?',
  };
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Pendaftaran donor')),
    body: fields([
      Heading(
        widget.event['judul'],
        text: '${widget.event["lokasi"]} · ${fmt(widget.event["mulai_pada"])}',
      ),
      const Text(
        'Skrining awal',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Text(
          'Isi sesuai kondisi Anda. Petugas akan memeriksa jawaban dan menentukan kelayakan donor.',
        ),
      ),
      for (final q in questions.entries)
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(q.value),
              Wrap(
                spacing: 12,
                children: [
                  for (final b in [true, false])
                    ChoiceChip(
                      label: Text(b ? 'Ya' : 'Tidak'),
                      selected: answers[q.key] == b,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => answers[q.key] = b),
                    ),
                ],
              ),
            ],
          ),
        ),
      field(
        'catatan',
        'Catatan (opsional)',
        required: false,
        max: 2000,
        lines: 2,
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: agreed,
        onChanged: busy ? null : (v) => setState(() => agreed = v ?? false),
        title: const Text('Saya menyatakan bahwa jawaban di atas benar.'),
      ),
      Button(
        'Kirim pendaftaran',
        () => act(() async {
          if (answers.length != 5 || !agreed) {
            throw const ApiError(
              'Jawab kelima pertanyaan dan centang pernyataan kebenaran data.',
            );
          }
          final body = {
            ...answers,
            'persetujuan_kebenaran_data': true,
            'catatan': val('catatan'),
          };
          if (previous != body.toString()) {
            previous = body.toString();
            key = uuid();
          }
          final v = await widget.r.book(widget.event['id'], body, key);
          if (c.mounted) {
            Navigator.pop(c, v['nomor']);
          }
        }),
        busy: busy,
      ),
    ]),
  );
}

class NeedForm extends StatefulWidget {
  const NeedForm(this.r, {super.key});
  final PortalRepository r;
  @override
  State<NeedForm> createState() => _Need();
}

class _Need extends State<NeedForm> with Fields {
  String? g, rh;
  String urgency = 'normal', key = uuid(), previous = '';
  DateTime? when;
  Attachment? file;
  int revision = 0;
  Future<void> chooseDate() async {
    final n = DateTime.now(),
        first = DateUtils.dateOnly(n),
        initial = when == null || when!.isBefore(first) ? first : when!;
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(n.year + 3),
    );
    if (!mounted || day == null) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(when ?? n),
    );
    if (mounted && time != null) {
      setState(
        () => when = DateTime(
          day.year,
          day.month,
          day.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Ajukan kebutuhan')),
    body: fields([
      Heading('Kebutuhan darah', text: widget.r.profile?['nama_rumah_sakit']),
      field('pasien', 'Referensi pasien', max: 150),
      field('dokter', 'Nama dokter', max: 255),
      FormPair(
        choice('Golongan darah', g, groups, (v) => setState(() => g = v)),
        choice('Rhesus', rh, rhValues, (v) => setState(() => rh = v)),
      ),
      field('jumlah', 'Jumlah kantong (1–100)', type: TextInputType.number),
      choice('Tingkat urgensi', urgency, {
        'normal': 'Normal',
        'urgent': 'Mendesak',
        'emergency': 'Darurat',
      }, (v) => setState(() => urgency = v)),
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: busy ? null : chooseDate,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Dibutuhkan pada',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              suffixIcon: Icon(Icons.schedule),
            ),
            child: Text(
              when == null
                  ? 'Pilih tanggal dan jam'
                  : fmt(when!.toIso8601String()),
            ),
          ),
        ),
      ),
      field(
        'catatan',
        'Catatan (opsional)',
        required: false,
        lines: 2,
        max: 5000,
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.attach_file),
        title: Text(file?.name ?? 'Tambah lampiran'),
        subtitle: const Text('Opsional · PDF, JPG, atau PNG hingga 4 MB'),
        onTap: busy
            ? null
            : () => act(() async {
                final v = await widget.r.pick();
                if (mounted && v != null) {
                  setState(() {
                    file = v;
                    revision++;
                  });
                }
              }),
        trailing: file == null
            ? null
            : IconButton(
                tooltip: 'Hapus lampiran',
                onPressed: busy
                    ? null
                    : () => setState(() {
                        file = null;
                        revision++;
                      }),
                icon: const Icon(Icons.close),
              ),
      ),
      Button(
        'Kirim pengajuan',
        () => act(() async {
          if (!form.currentState!.validate()) {
            return;
          }
          final n = int.tryParse(val('jumlah'));
          if (n == null || n < 1 || n > 100) {
            throw const ApiError('Isi jumlah antara 1 dan 100 kantong.');
          }
          if (when == null || !when!.isAfter(DateTime.now())) {
            throw const ApiError('Pilih waktu kebutuhan yang akan datang.');
          }
          final body = {
            'referensi_pasien': val('pasien'),
            'nama_dokter': val('dokter'),
            'golongan_darah': g,
            'rhesus': rh,
            'jumlah_kantong': n,
            'tingkat_urgensi': urgency,
            'dibutuhkan_pada': when!.toUtc().toIso8601String(),
            'catatan': val('catatan'),
          };
          if (previous != '$body:$revision') {
            previous = '$body:$revision';
            key = uuid();
          }
          final v = await widget.r.need(body, key, file);
          if (c.mounted) {
            Navigator.pop(c, v['nomor']);
          }
        }),
        busy: busy,
      ),
    ]),
  );
}
