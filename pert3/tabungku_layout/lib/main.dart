import 'package:flutter/material.dart';

void main() {
  runApp(const TabungKuApp());
}

// Palet warna utama agar seluruh bagian halaman terlihat konsisten.
class AppColors {
  static const Color primary = Color(0xFF2457D6);
  static const Color background = Color(0xFFF5F7FB);
  static const Color darkText = Color(0xFF17233B);
  static const Color mutedText = Color(0xFF718096);
  static const Color income = Color(0xFF15803D);
  static const Color expense = Color(0xFFDC6B31);
  static const Color lightBlue = Color(0xFFEAF0FF);
  static const Color lightGreen = Color(0xFFE7F6EC);
  static const Color lightOrange = Color(0xFFFFF1E7);
}

class TabungKuApp extends StatelessWidget {
  const TabungKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TabungKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.darkText,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: AppColors.darkText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      home: const RingkasanTabunganPage(),
    );
  }
}

class RingkasanTabunganPage extends StatelessWidget {
  const RingkasanTabunganPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar menampilkan judul halaman sesuai instruksi tugas.
      appBar: AppBar(
        title: const Text('Ringkasan Tabungan'),
      ),
      body: SafeArea(
        // Scroll mencegah overflow vertikal pada layar ponsel pendek.
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Center(
            // Lebar konten dibatasi agar tetap nyaman dibaca di tablet.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tabungan saya',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkText,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Pantau saldo dan aktivitas tabunganmu di sini.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.mutedText,
                    ),
                  ),
                  SizedBox(height: 24),

                  // Kartu utama: nama tabungan, saldo, target, dan progres.
                  _SavingsCard(),
                  SizedBox(height: 28),

                  // Baris kategori: Menabung, Tarik, dan Riwayat.
                  _SectionTitle(title: 'Aksi cepat'),
                  SizedBox(height: 12),
                  _QuickActionCard(),
                  SizedBox(height: 28),

                  // Daftar tiga transaksi contoh dengan tanggal dan nominal.
                  _SectionTitle(title: 'Transaksi terakhir'),
                  SizedBox(height: 12),
                  _TransactionCard(),
                  SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SavingsCard extends StatelessWidget {
  const _SavingsCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primary,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        // Column mengurutkan informasi saldo dan target secara vertikal.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TABUNGAN UTAMA',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Dana Liburan',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.savings_outlined,
                  size: 32,
                  color: Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Text(
              'Saldo saat ini',
              style: TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 5),
            const Text(
              'Rp 7.250.000',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 25),
            // Expanded memberi ruang fleksibel untuk teks target pada ponsel.
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Target Rp 10.000.000',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  '72,5%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Bar progres 72,5% dibuat dari Container, Row, dan Expanded.
            Container(
              height: 9,
              decoration: BoxDecoration(
                color: const Color(0x55FFFFFF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 725,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const Expanded(flex: 275, child: SizedBox()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.darkText,
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 18),
        // Tiga Expanded membagi lebar Row secara merata.
        child: Row(
          children: [
            Expanded(
              child: _ActionItem(
                label: 'Menabung',
                icon: Icons.add_circle_outline_rounded,
                iconColor: AppColors.primary,
                backgroundColor: AppColors.lightBlue,
              ),
            ),
            Expanded(
              child: _ActionItem(
                label: 'Tarik',
                icon: Icons.account_balance_wallet_outlined,
                iconColor: AppColors.expense,
                backgroundColor: AppColors.lightOrange,
              ),
            ),
            Expanded(
              child: _ActionItem(
                label: 'Riwayat',
                icon: Icons.history_rounded,
                iconColor: AppColors.income,
                backgroundColor: AppColors.lightGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Container menjadi latar ikon kategori.
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 25, color: iconColor),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.darkText,
          ),
        ),
      ],
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        // Column menampilkan tiga transaksi statis secara berurutan.
        child: Column(
          children: [
            _TransactionItem(
              title: 'Setoran rutin',
              date: '10 Nov 2026',
              amount: '+Rp 500.000',
              isIncome: true,
            ),
            Divider(height: 28),
            _TransactionItem(
              title: 'Tarik tabungan',
              date: '6 Nov 2026',
              amount: '-Rp 150.000',
              isIncome: false,
            ),
            Divider(height: 28),
            _TransactionItem(
              title: 'Bonus tabungan',
              date: '1 Nov 2026',
              amount: '+Rp 250.000',
              isIncome: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionItem extends StatelessWidget {
  const _TransactionItem({
    required this.title,
    required this.date,
    required this.amount,
    required this.isIncome,
  });

  final String title;
  final String date;
  final String amount;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    final Color transactionColor =
        isIncome ? AppColors.income : AppColors.expense;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Ikon membedakan transaksi masuk dan keluar.
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isIncome ? AppColors.lightGreen : AppColors.lightOrange,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            color: transactionColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        // Expanded mencegah judul transaksi mendesak nominal.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkText,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: transactionColor,
          ),
        ),
      ],
    );
  }
}
