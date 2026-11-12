import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/demo_data.dart';
import '../widgets/ui.dart';

class DonorDashboard extends StatelessWidget {
  final DemoRepository repo;
  final ValueChanged<int> goToTab;
  const DonorDashboard({super.key, required this.repo, required this.goToTab});

  @override
  Widget build(BuildContext context) => PagePadding(children: [
    const DemoBanner(),
    const SizedBox(height: 22),
    const Text('Selamat datang,', style: TextStyle(color: AppColors.muted, fontSize: 14)),
    const Text('Rizqi Ramadhan 👋', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
    const SizedBox(height: 18),
    Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: AppColors.primary,
        borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.favorite, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Text('Status Kelayakan Donor', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 14),
        const Text('Belum dapat donor', style: TextStyle(color: Colors.white,
          fontWeight: FontWeight.w800, fontSize: 24)),
        const SizedBox(height: 7),
        const Text('Anda dapat melakukan donor kembali dalam 18 hari.',
          style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 18),
        OutlinedButton(onPressed: () => goToTab(3),
          style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary),
          child: const Text('Lihat Riwayat Donor')),
      ]),
    ),
    const SizedBox(height: 26),
    SectionTitle('Jadwal Donor Berikutnya', actionLabel: 'Lihat Semua', onAction: () => goToTab(1)),
    SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const StatusPill('Pendaftaran dibuka'),
      const SizedBox(height: 12),
      Text(DemoRepository.schedules[0].title,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      const SizedBox(height: 8),
      InfoRow(icon: Icons.place_outlined, label: 'Lokasi',
        value: DemoRepository.schedules[0].location),
      InfoRow(icon: Icons.calendar_today_outlined, label: 'Waktu',
        value: '${DemoRepository.schedules[0].date} • ${DemoRepository.schedules[0].time}'),
      const SizedBox(height: 12),
      Row(children: [
        const Icon(Icons.groups_outlined, color: AppColors.primary, size: 18),
        const SizedBox(width: 6),
        const Text('Sisa kuota: ', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        Text('${DemoRepository.schedules[0].remaining} orang',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
      ]),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: () => goToTab(1), child: const Text('Lihat Jadwal')),
    ])),
    const SizedBox(height: 24),
    const SectionTitle('Ringkasan Dampak'),
    const Row(children: [
      Expanded(child: MetricTile(label: 'Total Donor', value: '8', icon: Icons.bloodtype_outlined)),
      SizedBox(width: 12),
      Expanded(child: MetricTile(label: 'Estimasi Penerima', value: '24', icon: Icons.people_outline)),
    ]),
    const SizedBox(height: 24),
    const SectionTitle('Status Pendaftaran Terakhir'),
    SurfaceCard(child: Column(children: [
      const InfoRow(icon: Icons.check_circle_outline, label: 'Pendaftaran dikirim', value: 'Selesai'),
      const InfoRow(icon: Icons.verified_outlined, label: 'Verifikasi petugas', value: 'Menunggu'),
      const Divider(height: 24),
      OutlinedButton(onPressed: () => goToTab(3), child: const Text('Lihat Detail Riwayat')),
    ])),
  ]);
}

class ScheduleList extends StatefulWidget {
  final DemoRepository repo;
  final VoidCallback onRegistered;
  const ScheduleList({super.key, required this.repo, required this.onRegistered});

  @override
  State<ScheduleList> createState() => _ScheduleListState();
}

class _ScheduleListState extends State<ScheduleList> {
  String query = '';
  String city = 'Semua Lokasi';

  @override
  Widget build(BuildContext context) {
    final filtered = DemoRepository.schedules.where((s) {
      final text = '${s.title} ${s.organizer} ${s.location}'.toLowerCase();
      return text.contains(query.toLowerCase()) && (city == 'Semua Lokasi' || s.city == city);
    }).toList();

    return PagePadding(children: [
      const Text('Jadwal Donor', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 25)),
      const SizedBox(height: 7),
      const Text('Cari kegiatan donor darah sesuai lokasi dan waktu Anda.',
        style: TextStyle(color: AppColors.muted, fontSize: 13)),
      const SizedBox(height: 18),
      TextField(
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari jadwal donor...'),
        onChanged: (value) => setState(() => query = value),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: city,
        items: ['Semua Lokasi', 'Jakarta Pusat', 'Jakarta Selatan', 'Tangerang']
          .map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
        onChanged: (value) => setState(() => city = value ?? 'Semua Lokasi'),
        decoration: const InputDecoration(labelText: 'Filter kota'),
      ),
      const SizedBox(height: 22),
      Text('Menampilkan ${filtered.length} jadwal tersedia',
        style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 14),
      if (filtered.isEmpty)
        const EmptyState(title: 'Jadwal tidak ditemukan', description: 'Coba ubah pencarian atau lokasi.'),
      ...filtered.map((schedule) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const StatusPill('Pendaftaran dibuka'),
          const SizedBox(height: 11),
          Text(schedule.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(schedule.organizer, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 11),
          InfoRow(icon: Icons.calendar_month_outlined, label: 'Tanggal & waktu',
            value: '${schedule.date} • ${schedule.time}'),
          InfoRow(icon: Icons.location_on_outlined, label: 'Tempat', value: schedule.location),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Kuota tersedia', style: TextStyle(fontWeight: FontWeight.w600)),
            Text('${schedule.remaining}/${schedule.quota}',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 7),
          LinearProgressIndicator(value: schedule.remaining / schedule.quota,
            color: AppColors.primary, backgroundColor: AppColors.paleRed,
            minHeight: 6, borderRadius: BorderRadius.circular(12)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Pendaftaran Donor')),
              body: DonorRegistrationForm(repo: widget.repo, initialSchedule: schedule,
                onRegistered: widget.onRegistered),
            ),
          )), child: const Text('Daftar Donor')),
        ]))),
      ),
    ]);
  }
}

class DonorSignup extends StatelessWidget {
  final DemoRepository repo;
  final VoidCallback onRegistered;
  const DonorSignup({super.key, required this.repo, required this.onRegistered});

  @override
  Widget build(BuildContext context) => DonorRegistrationForm(
    repo: repo, onRegistered: onRegistered,
  );
}

class DonorRegistrationForm extends StatefulWidget {
  final DemoRepository repo;
  final DonorSchedule? initialSchedule;
  final VoidCallback onRegistered;

  const DonorRegistrationForm({super.key, required this.repo, this.initialSchedule,
    required this.onRegistered});

  @override
  State<DonorRegistrationForm> createState() => _DonorRegistrationFormState();
}

class _DonorRegistrationFormState extends State<DonorRegistrationForm> {
  int step = 0;
  late DonorSchedule chosen;
  final answers = <bool?>[null, null, null, null];
  final questions = const [
    'Apakah Anda merasa sehat pada hari ini?',
    'Apakah Anda sedang mengonsumsi antibiotik dalam 1 minggu terakhir?',
    'Dalam 6 bulan terakhir, apakah Anda pernah melakukan perawatan gigi, tato, atau tindik?',
    'Apakah Anda tidur minimal 5 jam tadi malam?',
  ];

  @override
  void initState() {
    super.initState();
    chosen = widget.initialSchedule ?? DemoRepository.schedules.first;
  }

  void next() {
    if (step == 1 && answers.contains(null)) {
      showDemoMessage(context, 'Jawab semua pertanyaan skrining terlebih dahulu.');
      return;
    }
    if (step < 2) {
      setState(() => step++);
      return;
    }
    widget.repo.addRegistration(chosen);
    showDemoMessage(context, 'Pendaftaran tersimpan sebagai data simulasi.');
    widget.onRegistered();
    if (widget.initialSchedule != null) Navigator.of(context).pop();
    setState(() => step = 0);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      color: Colors.white,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Langkah ${step + 1} dari 3',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          Text(['Pilih Jadwal', 'Kuesioner Kesehatan', 'Konfirmasi'][step],
            style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 11),
        LinearProgressIndicator(value: (step + 1) / 3, minHeight: 6,
          color: AppColors.primary, backgroundColor: AppColors.paleRed,
          borderRadius: BorderRadius.circular(12)),
      ]),
    ),
    Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
      if (step == 0) ...[
        const Text('Pendaftaran Donor', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('Pilih jadwal donor yang ingin Anda ikuti.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: chosen.id,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Jadwal donor'),
          items: DemoRepository.schedules.map((s) => DropdownMenuItem(
            value: s.id, child: Text('${s.title} • ${s.city}', overflow: TextOverflow.ellipsis),
          )).toList(),
          onChanged: (id) => setState(() => chosen = DemoRepository.schedules.firstWhere((s) => s.id == id)),
        ),
        const SizedBox(height: 14),
        SurfaceCard(child: Column(children: [
          InfoRow(icon: Icons.calendar_month, label: 'Tanggal', value: chosen.date),
          InfoRow(icon: Icons.access_time, label: 'Waktu', value: chosen.time),
          InfoRow(icon: Icons.place, label: 'Lokasi', value: chosen.location),
        ])),
        const SizedBox(height: 12),
        const DemoBanner(),
      ] else if (step == 1) ...[
        const Text('Kondisi Saat Ini', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('Jawablah pertanyaan berikut dengan jujur untuk memastikan keamanan Anda dan penerima donor.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 19),
        ...List.generate(questions.length, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 13),
          child: SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(questions[i], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 17),
            Row(children: [
              Expanded(child: _answerButton(i, true)),
              const SizedBox(width: 9),
              Expanded(child: _answerButton(i, false)),
            ]),
          ])),
        )),
      ] else ...[
        const Text('Konfirmasi Pendaftaran', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text('Periksa kembali data sebelum mengirim.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 18),
        SurfaceCard(child: Column(children: [
          InfoRow(icon: Icons.person_outline, label: 'Nama pendonor', value: 'Rizqi Ramadhan (Data demo)'),
          InfoRow(icon: Icons.calendar_month, label: 'Kegiatan', value: chosen.title),
          InfoRow(icon: Icons.place, label: 'Lokasi', value: chosen.location),
          InfoRow(icon: Icons.check_circle_outline, label: 'Skrining',
            value: '${answers.where((a) => a != null).length} jawaban terisi'),
        ])),
        const SizedBox(height: 12),
        const DemoBanner(),
      ],
    ])),
    SafeArea(top: false, child: Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: Colors.white,
      child: Row(children: [
        if (step > 0) ...[
          Expanded(child: OutlinedButton(onPressed: () => setState(() => step--), child: const Text('Kembali'))),
          const SizedBox(width: 10),
        ],
        Expanded(child: ElevatedButton(onPressed: next,
          child: Text(step == 2 ? 'Kirim Pendaftaran' : 'Selanjutnya'))),
      ]),
    )),
  ]);

  Widget _answerButton(int index, bool value) {
    final selected = answers[index] == value;
    return OutlinedButton(
      onPressed: () => setState(() => answers[index] = value),
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? const Color(0xFFFFDADA) : Colors.white,
        foregroundColor: selected ? AppColors.primary : AppColors.text,
        side: BorderSide(color: selected ? AppColors.primary : AppColors.cardBorder),
      ),
      child: Text(value ? 'Ya' : 'Tidak'),
    );
  }
}

class DonorHistory extends StatefulWidget {
  final DemoRepository repo;
  const DonorHistory({super.key, required this.repo});

  @override
  State<DonorHistory> createState() => _DonorHistoryState();
}

class _DonorHistoryState extends State<DonorHistory> {
  String filter = 'Semua';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.repo,
    builder: (context, _) {
      final list = widget.repo.registrations.where((r) => filter == 'Semua' || r.status == filter).toList();
      return PagePadding(children: [
        const Text('Riwayat Donor', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 25)),
        const SizedBox(height: 6),
        const Text('Pantau semua pendaftaran donor Anda.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 18),
        Wrap(spacing: 8, children: ['Semua', 'Selesai', 'Menunggu']
          .map((value) => ChoiceChip(label: Text(value), selected: filter == value,
            onSelected: (_) => setState(() => filter = value))).toList()),
        const SizedBox(height: 14),
        if (list.isEmpty) const EmptyState(title: 'Belum ada riwayat',
          description: 'Pendaftaran Anda akan terlihat di sini.'),
        ...list.map((r) => Padding(padding: const EdgeInsets.only(bottom: 12),
          child: SurfaceCard(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => DonorRegistrationDetail(registration: r),
          )), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(r.code, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              StatusPill(r.status),
            ]),
            const SizedBox(height: 13),
            Text(r.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            InfoRow(icon: Icons.calendar_today_outlined, label: 'Tanggal', value: r.date),
            InfoRow(icon: Icons.place_outlined, label: 'Lokasi', value: r.location),
            const Align(alignment: Alignment.centerRight,
              child: Text('Lihat Detail  ›', style: TextStyle(color: AppColors.primary,
                fontWeight: FontWeight.w700))),
          ])),
        )),
      ]);
    },
  );
}

class DonorRegistrationDetail extends StatelessWidget {
  final DonorRegistration registration;
  const DonorRegistrationDetail({super.key, required this.registration});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Pendaftaran')),
    body: PagePadding(children: [
      const DemoBanner(),
      const SizedBox(height: 15),
      SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Pendaftaran Donor', style: TextStyle(fontWeight: FontWeight.w800)),
          StatusPill(registration.status),
        ]),
        const SizedBox(height: 10),
        Text(registration.code, style: const TextStyle(color: AppColors.muted)),
        const Divider(height: 26),
        InfoRow(icon: Icons.bloodtype_outlined, label: 'Acara', value: registration.title),
        InfoRow(icon: Icons.calendar_today, label: 'Tanggal', value: registration.date),
        InfoRow(icon: Icons.place, label: 'Lokasi', value: registration.location),
      ])),
      const SizedBox(height: 18),
      const SectionTitle('Status Pendaftaran'),
      SurfaceCard(child: Column(children: [
        const InfoRow(icon: Icons.check_circle_outline,
          label: 'Pendaftaran diterima sistem', value: 'Tercatat dalam simulasi'),
        InfoRow(icon: Icons.pending_outlined,
          label: 'Verifikasi petugas', value: registration.status),
      ])),
      const SizedBox(height: 14),
      OutlinedButton(onPressed: () => showDemoMessage(context,
        'Bukti pendaftaran memerlukan endpoint PDF dari backend Laravel.'),
        child: const Text('Bukti Pendaftaran (Integrasi API)')),
    ]),
  );
}
