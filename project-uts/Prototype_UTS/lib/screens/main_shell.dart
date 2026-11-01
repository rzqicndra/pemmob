import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/demo_data.dart';
import 'donor_screens.dart';
import 'request_screens.dart';

class MainShell extends StatefulWidget {
  final UserRole role;
  final DemoRepository repo;

  const MainShell({super.key, required this.role, required this.repo});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int currentIndex = 0;

  void switchTab(int index) => setState(() => currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final donor = widget.role == UserRole.pendonor;
    final labels = donor
        ? ['Beranda', 'Jadwal', 'Daftar', 'Riwayat', 'Profil']
        : ['Beranda', 'Pengajuan', 'Distribusi', 'Notifikasi', 'Profil'];
    final icons = donor
        ? [Icons.home_outlined, Icons.calendar_month_outlined, Icons.add_circle_outline,
           Icons.history, Icons.person_outline]
        : [Icons.home_outlined, Icons.description_outlined, Icons.local_shipping_outlined,
           Icons.notifications_none_outlined, Icons.person_outline];
    final activeIcons = donor
        ? [Icons.home, Icons.calendar_month, Icons.add_circle,
           Icons.history, Icons.person]
        : [Icons.home, Icons.description, Icons.local_shipping,
           Icons.notifications, Icons.person];

    final pages = donor
        ? <Widget>[
            DonorDashboard(repo: widget.repo, goToTab: switchTab),
            ScheduleList(repo: widget.repo, onRegistered: () => switchTab(3)),
            DonorSignup(repo: widget.repo, onRegistered: () => switchTab(3)),
            DonorHistory(repo: widget.repo),
            UserProfile(role: widget.role, onLogout: () => Navigator.of(context).pop()),
          ]
        : <Widget>[
            RequesterDashboard(repo: widget.repo, goToTab: switchTab),
            RequestList(repo: widget.repo),
            DistributionList(repo: widget.repo),
            NotificationList(),
            UserProfile(role: widget.role, onLogout: () => Navigator.of(context).pop()),
          ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        title: Row(children: [
          const Icon(Icons.volunteer_activism, size: 25, color: AppColors.primary),
          const SizedBox(width: 9),
          const Text('DonorDarah', style: TextStyle(color: AppColors.primary,
            fontWeight: FontWeight.w800, fontSize: 20)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () {
              if (donor) {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(
                    appBar: null,
                    body: SafeArea(child: NotificationList(showAppBar: true)),
                  ),
                ));
              } else {
                switchTab(3);
              }
            },
            icon: const Icon(Icons.notifications_none, color: AppColors.primary),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        height: 73,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.paleRed,
        selectedIndex: currentIndex,
        onDestinationSelected: switchTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: List.generate(labels.length, (i) => NavigationDestination(
          icon: Icon(icons[i], size: 22),
          selectedIcon: Icon(activeIcons[i], color: AppColors.primary, size: 22),
          label: labels[i],
        )),
      ),
    );
  }
}

class UserProfile extends StatelessWidget {
  final UserRole role;
  final VoidCallback onLogout;

  const UserProfile({super.key, required this.role, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final donor = role == UserRole.pendonor;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Profil', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 18),
      Center(child: CircleAvatar(radius: 38, backgroundColor: AppColors.paleRed,
        child: Icon(donor ? Icons.person : Icons.local_hospital, color: AppColors.primary, size: 38))),
      const SizedBox(height: 12),
      Text(donor ? 'Rizqi Ramadhan' : 'Klinik Harapan Sehat',
        textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      const SizedBox(height: 5),
      const Text('Akun demo terverifikasi', textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.success, fontSize: 12)),
      const SizedBox(height: 26),
      _profileItem(context, Icons.person_outline, 'Informasi Pribadi',
        'Identitas dan informasi akun'),
      if (donor) _profileItem(context, Icons.bloodtype_outlined, 'Data Medis & Donor',
        'Golongan darah dan riwayat donor'),
      _profileItem(context, Icons.lock_outline, 'Keamanan Akun',
        'Pengaturan password dan sesi'),
      _profileItem(context, Icons.help_outline, 'Pusat Bantuan',
        'Pertanyaan dan informasi layanan'),
      const SizedBox(height: 18),
      OutlinedButton.icon(onPressed: onLogout,
        icon: const Icon(Icons.logout), label: const Text('Keluar dari Prototype')),
      const SizedBox(height: 14),
      const Text('Versi prototype 0.1.0 • Data ilustrasi',
        textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.muted)),
    ]);
  }

  Widget _profileItem(BuildContext context, IconData icon, String title, String subtitle) {
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.cardBorder)),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$title masih berupa rancangan UI.'))),
      ),
    ));
  }
}
