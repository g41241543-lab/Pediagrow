import 'package:flutter/material.dart';

import 'beranda/beranda_pmik_page.dart';
import 'konsultasi/konsultasi_pmik_admin_page.dart';
import 'profil_pmik_page.dart';
import '../pmik_superadmin/riwayat_konsultasi/daftar_riwayat_konsultasi_admin_page.dart';
import '../../shared/widgets/pedia_bottom_nav_bar.dart';

/// Shell permanen untuk role PMIK Admin PediaGrow.
///
/// Arsitektur:
/// - Navbar dan SafeArea bawah ditangani oleh shell ini secara terpusat (SATU tempat).
/// - Body berisi [IndexedStack] yang mempertahankan state tiap tab tanpa rebuild.
/// - Tidak ada transisi cross-fade / pushReplacement antar tab — pergantian dilakukan secara instan (0 ms).
/// - Mencegah bug kelap-kelip / kedipan kartu dan teks hilang-timbul saat berpindah menu.
///
/// Setiap halaman tab dikirimkan parameter [inShell: true] agar tidak merender
/// bottomNavigationBar sendiri — sehingga tidak ada navbar ganda atau navbar reload.
class PmikAdminShell extends StatefulWidget {
  /// Tab awal saat shell pertama kali dibuka (default 0 = Beranda).
  final int initialIndex;

  const PmikAdminShell({super.key, this.initialIndex = 0});

  @override
  State<PmikAdminShell> createState() => _PmikAdminShellState();
}

class _PmikAdminShellState extends State<PmikAdminShell> {
  late int _currentIndex;
  late final Set<int> _visitedTabs;
  bool _assetsPrecached = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _visitedTabs = {_currentIndex};
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_assetsPrecached) {
      _assetsPrecached = true;
      _precacheBerandaAssets();
    }
  }

  void _precacheBerandaAssets() {
    const assets = [
      'assets/images/data_anak_logo.png',
      'assets/images/resep_mpasi_logo.png',
      'assets/images/artikel_kesehatan_logo.png',
      'assets/images/permainan_logo.png',
      'assets/images/rekapitulasi_logo.png',
      'assets/images/pmik_admin_card.png',
    ];
    for (final asset in assets) {
      precacheImage(AssetImage(asset), context);
    }
  }

  void _onNavTap(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _visitedTabs.add(index);
    });
  }

  Widget _buildLazyTab(int index, Widget page) {
    return TickerMode(
      enabled: _currentIndex == index,
      child: _visitedTabs.contains(index) ? page : const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex != 0) {
          // Beralih ke Beranda (tab 0) seketika dalam 1 frame tanpa route baru
          setState(() {
            _currentIndex = 0;
            _visitedTabs.add(0);
          });
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0B1014) : Colors.white,
        // IndexedStack mempertahankan state tiap tab yang sudah dibuka — TickerMode menjeda animasi tab tidak aktif
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildLazyTab(0, const BerandaPmikPage(inShell: true)),
            _buildLazyTab(1, const KonsultasiPmikAdminPage(inShell: true)),
            _buildLazyTab(
              2,
              const DaftarRiwayatKonsultasiAdminPage(inShell: true),
            ),
            _buildLazyTab(3, const ProfilPmikPage(inShell: true)),
          ],
        ),
        bottomNavigationBar: PediaBottomNavBar(
          selectedIndex: _currentIndex,
          onNavTap: _onNavTap,
        ),
      ),
    );
  }
}
