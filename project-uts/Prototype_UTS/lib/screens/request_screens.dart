import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/demo_data.dart';
import '../widgets/ui.dart';

class RequesterDashboard extends StatelessWidget {
  final DemoRepository repo;
  final ValueChanged<int> goToTab;
  const RequesterDashboard({super.key, required this.repo, required this.goToTab});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: repo,
    builder: (context, _) => PagePadding(children: [
      const DemoBanner(),
      const SizedBox(height: 20),
      const Text('Halo,', style: TextStyle(color: AppColors.muted, fontSize: 14)),
      const Text('Klinik Harapan Sehat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
      const SizedBox(height: 24),
      const SectionTitle('Pengajuan Aktif'),
      SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('ID Pengajuan', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          StatusPill(repo.requests.first.urgency),
        ]),
        const SizedBox(height: 5),
        Text('#${repo.requests.first.id}', style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _summaryBox(Icons.bloodtype_outlined,
            'Gol. Darah', repo.requests.first.bloodType)),
          const SizedBox(width: 10),
          Expanded(child: _summaryBox(Icons.inventory_2_outlined,
            'Kebutuhan', '${repo.requests.first.quantity} Kantong')),
        ]),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Pemenuhan', style: TextStyle(fontWeight: FontWeight.w600)),
          Text('${repo.requests.first.allocated}/${repo.requests.first.quantity} Kantong',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 9),
        LinearProgressIndicator(
          value: repo.requests.first.allocated / repo.requests.first.quantity,
          color: AppColors.primary, backgroundColor: AppColors.cardBorder,
          minHeight: 6, borderRadius: BorderRadius.circular(12)),
        const SizedBox(height: 15),
        Align(alignment: Alignment.centerRight,
          child: TextButton.icon(onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => RequestDetail(request: repo.requests.first))),
            label: const Text('Lihat Detail'), icon: const Icon(Icons.chevron_right))),
      ])),
      const SizedBox(height: 24),
      const SectionTitle('Ringkasan Status'),
      Row(children: [
        Expanded(child: MetricTile(icon: Icons.autorenew, label: 'Aktif',
          value: '${repo.requests.where((r) => r.status == 'Diproses').length}')),
        const SizedBox(width: 10),
        Expanded(child: MetricTile(icon: Icons.pending_actions_outlined, label: 'Pending',
          value: '${repo.requests.where((r) => r.status == 'Menunggu').length}', color: AppColors.warning)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: MetricTile(icon: Icons.local_shipping_outlined,
          label: 'Distribusi', value: '${repo.distributions.length}')),
        const SizedBox(width: 10),
        Expanded(child: MetricTile(icon: Icons.check_circle_outline, label: 'Selesai',
          value: '${repo.requests.where((r) => r.status == 'Selesai').length}', color: AppColors.success)),
      ]),
      const SizedBox(height: 24),
      SectionTitle('Notifikasi Terbaru', actionLabel: 'Lihat Semua', onAction: () => goToTab(3)),
      const SurfaceCard(child: Column(children: [
        InfoRow(icon: Icons.local_shipping_outlined,
          label: '10 menit lalu', value: 'Darah sedang dikirim ke klinik Anda.'),
        Divider(height: 26),
        InfoRow(icon: Icons.info_outline,
          label: '2 jam lalu', value: 'Ketersediaan golongan darah O+ perlu dipantau.'),
      ])),
      const SizedBox(height: 16),
      ElevatedButton.icon(onPressed: () => goToTab(1),
        icon: const Icon(Icons.add), label: const Text('Buat Pengajuan Darah')),
    ]),
  );

  Widget _summaryBox(IconData icon, String label, String value) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppColors.background,
      borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppColors.primary, size: 23),
      const SizedBox(height: 7),
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      const SizedBox(height: 3),
      Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
    ]),
  );
}

class RequestList extends StatefulWidget {
  final DemoRepository repo;
  const RequestList({super.key, required this.repo});

  @override
  State<RequestList> createState() => _RequestListState();
}

class _RequestListState extends State<RequestList> {
  String filter = 'Semua';
  String search = '';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.repo,
    builder: (context, _) {
      final data = widget.repo.requests.where((r) =>
        (filter == 'Semua' || r.status == filter) &&
        ('${r.id} ${r.patient} ${r.bloodType}'.toLowerCase().contains(search.toLowerCase()))
      ).toList();
      return Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => RequestForm(repo: widget.repo),
          )),
          backgroundColor: AppColors.primary, foregroundColor: Colors.white,
          icon: const Icon(Icons.add), label: const Text('Pengajuan Baru'),
        ),
        body: PagePadding(children: [
          const Text('Daftar Pengajuan', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          const Text('Pantau kebutuhan darah yang telah diajukan.',
            style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 16),
          TextField(onChanged: (value) => setState(() => search = value),
            decoration: const InputDecoration(hintText: 'Cari ID pengajuan atau pasien',
              prefixIcon: Icon(Icons.search))),
          const SizedBox(height: 10),
          Wrap(spacing: 7, children: ['Semua', 'Menunggu', 'Diproses', 'Selesai']
            .map((value) => ChoiceChip(label: Text(value), selected: filter == value,
              onSelected: (_) => setState(() => filter = value))).toList()),
          const SizedBox(height: 14),
          if (data.isEmpty) const EmptyState(title: 'Tidak ada pengajuan',
            description: 'Coba gunakan filter lain atau buat pengajuan baru.'),
          ...data.map((r) => Padding(padding: const EdgeInsets.only(bottom: 12),
            child: SurfaceCard(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => RequestDetail(request: r),
            )), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('#${r.id}', style: const TextStyle(color: AppColors.primary,
                  fontWeight: FontWeight.w700, fontSize: 12)),
                StatusPill(r.status),
              ]),
              const SizedBox(height: 11),
              Text(r.patient, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: InfoRow(icon: Icons.bloodtype_outlined,
                  label: 'Golongan darah', value: r.bloodType)),
                Expanded(child: InfoRow(icon: Icons.inventory_2_outlined,
                  label: 'Kebutuhan', value: '${r.quantity} kantong')),
              ]),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: r.allocated / r.quantity,
                color: AppColors.primary, backgroundColor: AppColors.cardBorder,
                minHeight: 6, borderRadius: BorderRadius.circular(8)),
              const SizedBox(height: 9),
              Align(alignment: Alignment.centerRight,
                child: Text('Terpenuhi ${r.allocated}/${r.quantity} • Detail ›',
                  style: const TextStyle(fontWeight: FontWeight.w700,
                    fontSize: 12, color: AppColors.primary))),
            ]))),
          ),
          const SizedBox(height: 72),
        ]),
      );
    },
  );
}

class RequestForm extends StatefulWidget {
  final DemoRepository repo;
  const RequestForm({super.key, required this.repo});

  @override
  State<RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<RequestForm> {
  final formKey = GlobalKey<FormState>();
  final patient = TextEditingController();
  final diagnosis = TextEditingController();
  final quantity = TextEditingController(text: '2');
  final note = TextEditingController();
  String blood = 'B-';
  String urgency = 'Normal';
  int step = 0;

  @override
  void dispose() {
    patient.dispose(); diagnosis.dispose(); quantity.dispose(); note.dispose();
    super.dispose();
  }

  void next() {
    if (step == 0 && (patient.text.trim().isEmpty || diagnosis.text.trim().isEmpty)) {
      showDemoMessage(context, 'Isi nama pasien dan ruang atau kamar.');
      return;
    }
    if (step == 1) {
      final value = int.tryParse(quantity.text);
      if (value == null || value <= 0 || value > 100) {
        showDemoMessage(context, 'Jumlah kantong harus antara 1–100.');
        return;
      }
    }
    if (step < 2) { setState(() => step++); return; }
    widget.repo.addRequest(patient: patient.text.trim(), bloodType: blood,
      quantity: int.parse(quantity.text), urgency: urgency);
    showDemoMessage(context, 'Pengajuan tersimpan sebagai data simulasi.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Permintaan Darah')),
    body: Column(children: [
      Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Langkah ${step+1} dari 3', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(['Data Pasien', 'Kebutuhan', 'Konfirmasi'][step],
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 9),
          LinearProgressIndicator(value: (step+1)/3, minHeight: 6,
            backgroundColor: AppColors.paleRed, color: AppColors.primary),
        ]),
      ),
      Expanded(child: Form(key: formKey, child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (step == 0) ...[
            const Text('Data Pasien', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
            const SizedBox(height: 8),
            const Text('Lengkapi identitas pasien dan ruang perawatan.',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
            const SizedBox(height: 20),
            LabelField(label: 'Nama lengkap pasien', controller: patient,
              hint: 'Masukkan nama sesuai KTP'),
            const SizedBox(height: 15),
            LabelField(label: 'Rumah sakit / Ruangan', controller: diagnosis,
              hint: 'Contoh: Melati 3, Bed 2'),
          ] else if (step == 1) ...[
            const Text('Kebutuhan Darah', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
            const SizedBox(height: 20),
            const Text('Golongan darah', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(initialValue: blood,
              decoration: const InputDecoration(),
              items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                .map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (value) => setState(() => blood = value ?? blood)),
            const SizedBox(height: 16),
            LabelField(label: 'Jumlah kantong darah', controller: quantity,
              hint: 'Contoh: 2', keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            const Text('Prioritas kebutuhan', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SegmentedButton<String>(segments: const [
              ButtonSegment(value: 'Normal', label: Text('Normal')),
              ButtonSegment(value: 'Mendesak', label: Text('Mendesak')),
            ], selected: {urgency}, showSelectedIcon: false,
              onSelectionChanged: (selection) => setState(() => urgency = selection.first)),
            const SizedBox(height: 16),
            LabelField(label: 'Catatan tambahan (opsional)', controller: note,
              hint: 'Informasi tambahan', maxLines: 3),
          ] else ...[
            const Text('Konfirmasi Pengajuan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
            const SizedBox(height: 18),
            SurfaceCard(child: Column(children: [
              InfoRow(icon: Icons.person_outline, label: 'Pasien', value: patient.text),
              InfoRow(icon: Icons.local_hospital_outlined, label: 'Ruang', value: diagnosis.text),
              InfoRow(icon: Icons.bloodtype_outlined, label: 'Golongan darah', value: blood),
              InfoRow(icon: Icons.inventory_2_outlined, label: 'Jumlah', value: '${quantity.text} kantong'),
              InfoRow(icon: Icons.flag_outlined, label: 'Prioritas', value: urgency),
            ])),
            const SizedBox(height: 14),
            const DemoBanner(),
            const SizedBox(height: 8),
            const Text('Pengajuan ini tidak diteruskan ke fasilitas kesehatan atau server.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ],
      ))),
      SafeArea(top: false, child: Container(color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(children: [
          if (step > 0) ...[
            Expanded(child: OutlinedButton(onPressed: () => setState(() => step--),
              child: const Text('Kembali'))),
            const SizedBox(width: 10),
          ],
          Expanded(child: ElevatedButton(onPressed: next,
            child: Text(step == 2 ? 'Kirim Simulasi' : 'Selanjutnya'))),
        ]),
      )),
    ]),
  );
}

class RequestDetail extends StatelessWidget {
  final BloodRequest request;
  const RequestDetail({super.key, required this.request});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Pengajuan')),
    body: PagePadding(children: [
      const DemoBanner(),
      const SizedBox(height: 15),
      SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('#${request.id}', style: const TextStyle(fontWeight: FontWeight.w800)),
          StatusPill(request.status),
        ]),
        const SizedBox(height: 9),
        StatusPill(request.urgency),
        const Divider(height: 28),
        InfoRow(icon: Icons.person_outline, label: 'Nama pasien', value: request.patient),
        InfoRow(icon: Icons.calendar_today_outlined, label: 'Tanggal pengajuan', value: request.date),
        InfoRow(icon: Icons.bloodtype_outlined, label: 'Golongan darah', value: request.bloodType),
        InfoRow(icon: Icons.inventory_2_outlined, label: 'Kebutuhan darah', value: '${request.quantity} kantong'),
      ])),
      const SizedBox(height: 20),
      const SectionTitle('Status Pemenuhan'),
      SurfaceCard(child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Kantong dialokasikan'),
          Text('${request.allocated}/${request.quantity}',
            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        ]),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: request.allocated / request.quantity,
          minHeight: 8, backgroundColor: AppColors.cardBorder, color: AppColors.primary),
        const SizedBox(height: 15),
        const InfoRow(icon: Icons.verified_outlined, label: 'Verifikasi',
          value: 'Tindak lanjut melalui Petugas Filament V3'),
      ])),
      const SizedBox(height: 18),
      OutlinedButton.icon(onPressed: () => showDemoMessage(context,
        'Unduhan PDF memerlukan API Laravel dan otorisasi dokumen.'),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Bukti Pengajuan PDF (API)')),
    ]),
  );
}

class DistributionList extends StatelessWidget {
  final DemoRepository repo;
  const DistributionList({super.key, required this.repo});

  @override
  Widget build(BuildContext context) => PagePadding(children: [
    const Text('Riwayat Distribusi', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const Text('Lihat perkembangan penyerahan kebutuhan darah.',
      style: TextStyle(fontSize: 13, color: AppColors.muted)),
    const SizedBox(height: 20),
    ...repo.distributions.map((d) => Padding(padding: const EdgeInsets.only(bottom: 12),
      child: SurfaceCard(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => DistributionDetail(distribution: d),
      )), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(d.id, style: const TextStyle(color: AppColors.primary,
            fontWeight: FontWeight.w800, fontSize: 12)),
          StatusPill(d.status),
        ]),
        const SizedBox(height: 10),
        Text(d.destination, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        const SizedBox(height: 6),
        InfoRow(icon: Icons.bloodtype_outlined, label: 'Darah',
          value: '${d.bloodType} • ${d.quantity} kantong'),
        InfoRow(icon: Icons.calendar_month_outlined, label: 'Tanggal', value: d.date),
        const Align(alignment: Alignment.centerRight, child: Text('Lihat Detail ›',
          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))),
      ])),
    )),
  ]);
}

class DistributionDetail extends StatelessWidget {
  final Distribution distribution;
  const DistributionDetail({super.key, required this.distribution});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Distribusi')),
    body: PagePadding(children: [
      const DemoBanner(),
      const SizedBox(height: 14),
      SurfaceCard(child: Column(children: [
        const FeatureIcon(Icons.local_shipping_outlined, size: 62),
        const SizedBox(height: 12),
        Text(distribution.status, style: const TextStyle(fontSize: 21,
          fontWeight: FontWeight.w800, color: AppColors.primary)),
        const SizedBox(height: 7),
        Text('Distribusi ${distribution.id}',
          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const Divider(height: 28),
        InfoRow(icon: Icons.local_hospital, label: 'Tujuan', value: distribution.destination),
        InfoRow(icon: Icons.calendar_month, label: 'Tanggal', value: distribution.date),
        InfoRow(icon: Icons.bloodtype, label: 'Golongan darah', value: distribution.bloodType),
        InfoRow(icon: Icons.inventory_2, label: 'Jumlah', value: '${distribution.quantity} kantong'),
      ])),
      const SizedBox(height: 18),
      const SectionTitle('Proses Distribusi'),
      const SurfaceCard(child: Column(children: [
        InfoRow(icon: Icons.check_circle, label: 'Persiapan', value: 'Kantong disiapkan petugas'),
        InfoRow(icon: Icons.local_shipping, label: 'Pengiriman', value: 'Status demonstrasi'),
        InfoRow(icon: Icons.circle_outlined, label: 'Serah terima', value: 'Menunggu konfirmasi'),
      ])),
      const SizedBox(height: 18),
      ElevatedButton.icon(onPressed: () => showDemoMessage(context,
        'Bukti surat jalan PDF memerlukan integrasi endpoint backend.'),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Surat Jalan PDF (API)')),
    ]),
  );
}

class NotificationList extends StatelessWidget {
  final bool showAppBar;
  const NotificationList({super.key, this.showAppBar = false});

  @override
  Widget build(BuildContext context) => PagePadding(children: [
    if (showAppBar)
      IconButton(onPressed: () => Navigator.of(context).pop(),
        alignment: Alignment.centerLeft, icon: const Icon(Icons.arrow_back)),
    const Text('Notifikasi', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
    const SizedBox(height: 16),
    const SurfaceCard(child: Column(children: [
      InfoRow(icon: Icons.check_circle_outline, label: '10 menit lalu',
        value: 'Pengajuan darah sudah diperiksa oleh petugas.'),
      Divider(height: 28),
      InfoRow(icon: Icons.local_shipping_outlined, label: '35 menit lalu',
        value: 'Sebagian kantong darah sudah dialokasikan untuk pengajuan.'),
      Divider(height: 28),
      InfoRow(icon: Icons.inventory_2_outlined, label: '2 jam lalu',
        value: 'Ringkasan stok darah telah diperbarui.'),
    ])),
    const SizedBox(height: 16),
    const DemoBanner(),
  ]);
}
