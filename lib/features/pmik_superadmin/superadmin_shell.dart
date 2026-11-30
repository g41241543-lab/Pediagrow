import 'package:flutter/material.dart';

import '../../core/services/local_push_service.dart';
import '../../core/services/staff_auth_service.dart';
import 'beranda/beranda_superadmin_page.dart';
import 'konsultasi/konsultasi_superadmin_page.dart';
import 'riwayat_konsultasi/daftar_riwayat_konsultasi_admin_page.dart';
import 'profil/profil_superadmin_page.dart';
import '../../shared/widgets/pedia_bottom_nav_bar.dart';

/// Shell permanen untuk role Superadmin PediaGrow.
///
/// Arsitektur:
/// - Navbar dan SafeArea bawah ditangani oleh shell ini (SATU tempat).
/// - Body berisi [IndexedStack] yang mempertahankan state tiap tab tanpa rebuild.
/// - Tidak ada transisi cross-fade antar tab — pergantian dilakukan secara instan.
/// - Ilustrasi/background tiap halaman tetap statis (tidak ikut transisi).
///
/// Setiap halaman tab dikirimkan parameter [inShell: true] agar tidak merender
/// bottomNavigationBar sendiri — sehingga tidak ada navbar ganda.
class SuperadminShell extends StatefulWidget {
  /// Tab awal saat shell pertama kali dibuka (default 0 = Beranda).
  final int initialIndex;

  const SuperadminShell({super.key, this.initialIndex = 0});

  @override
  State<SuperadminShell> createState() => _SuperadminShellState();
}

class _SuperadminShellState extends State<SuperadminShell> {
  late int _currentIndex;
  bool _assetsPrecached = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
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



  // ── Permission check ────────────────────────────────────────────────────────

  bool _canAccess(String permissionKey) {
    final staff = StaffAuthService().currentStaff;
    if (staff == null) return true;
    return staff.hasPermission(permissionKey);
  }

  void _onNavTap(int index) {
    if (index == _currentIndex) return;

    // Permission guard: Konsultasi & Profil
    if (index == 1 && !_canAccess('konsultasi')) {
      LocalPushService().show(
        title: 'Akses Terbatas',
        body: 'Akses fitur "Konsultasi" dinonaktifkan oleh Superadmin.',
        targetRole: PushRole.superadmin,
      );
      return;
    }
    if (index == 3 && !_canAccess('profil')) {
      LocalPushService().show(
        title: 'Akses Terbatas',
        body: 'Akses fitur "Profil" dinonaktifkan oleh Superadmin.',
        targetRole: PushRole.superadmin,
      );
      return;
    }

    setState(() => _currentIndex = index);
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        // IndexedStack mempertahankan state tiap tab — TickerMode menjeda animasi tab tidak aktif
        body: IndexedStack(
          index: _currentIndex,
          children: [
            TickerMode(
              enabled: _currentIndex == 0,
              child: const BerandaSuperadminPage(inShell: true),
            ),
            TickerMode(
              enabled: _currentIndex == 1,
              child: const KonsultasiSuperadminPage(inShell: true),
            ),
            TickerMode(
              enabled: _currentIndex == 2,
              child: const DaftarRiwayatKonsultasiAdminPage(inShell: true),
            ),
            TickerMode(
              enabled: _currentIndex == 3,
              child: const ProfilSuperadminPage(inShell: true),
            ),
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
