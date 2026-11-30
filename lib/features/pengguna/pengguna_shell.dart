import 'package:flutter/material.dart';

import 'beranda/beranda_page.dart';
import 'konsultasi/daftar_dokter_page.dart';
import 'riwayat_konsultasi/daftar_riwayat_page.dart';
import 'profil/menu_profil_page.dart';
import '../../shared/widgets/pedia_bottom_nav_bar.dart';

/// Shell navigasi permanen untuk role Pengguna PediaGrow.
///
/// Arsitektur:
/// - Navbar dan SafeArea bawah ditangani secara terpusat oleh shell ini.
/// - Body berisi [IndexedStack] yang mempertahankan state dan posisi scroll tiap tab tanpa rebuild.
/// - Perpindahan antar menu tab (Beranda, Konsultasi, Riwayat, Profil) dilakukan secara instan (0 ms).
/// - Bebas dari kedipan (flicker), tanpa reload halaman, dan transisi sehalus aplikasi profesional.
class PenggunaShell extends StatefulWidget {
  /// Tab awal saat shell pertama kali dibuka (default 0 = Beranda).
  final int initialIndex;

  const PenggunaShell({super.key, this.initialIndex = 0});

  @override
  State<PenggunaShell> createState() => _PenggunaShellState();
}

class _PenggunaShellState extends State<PenggunaShell> {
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
      'assets/images/cek_stunting_logo.png',
      'assets/images/grafik_pertumbuhan_logo.png',
      'assets/images/resep_mpasi_logo.png',
      'assets/images/artikel_kesehatan_logo.png',
      'assets/images/lokasi_fasyankes_logo.png',
      'assets/images/permainan_logo.png',
      'assets/images/baby_cloud_illustration.png',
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
          // Beralih ke Beranda (tab 0) seketika dalam 1 frame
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
            _buildLazyTab(0, const BerandaPage(inShell: true)),
            _buildLazyTab(1, const DaftarDokterPage(inShell: true)),
            _buildLazyTab(2, const DaftarRiwayatPage(inShell: true)),
            _buildLazyTab(3, const MenuProfilPage(inShell: true)),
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
