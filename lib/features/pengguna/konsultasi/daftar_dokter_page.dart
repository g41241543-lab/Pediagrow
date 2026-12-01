import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/services/booking_service.dart';
import '../../../core/services/child_service.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/services/jadwal_dokter_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/user_service.dart';
import '../../../models/booking_consultation_model.dart';
import '../../../models/child_model.dart';
import '../../../models/doctor_model.dart';
import '../../../models/pending_order_model.dart';
import '../../../shared/widgets/child_live_avatar.dart';
import '../../../shared/widgets/doctor_live_avatar.dart';
import '../../../shared/widgets/illustration_forest_footer.dart';
import '../../../shared/widgets/pedia_bottom_nav_bar.dart';
import '../../../shared/widgets/pedia_interactive_hover_card.dart';
import '../beranda/beranda_page.dart';
import '../beranda/notifikasi_page.dart';
import 'chat_konsultasi_page.dart';
import 'formulir_konsultasi_page.dart';
import 'pembayaran_konsultasi_page.dart';
import 'profil_dokter_page.dart';
import 'status_booking_page.dart';

/// Halaman Konsultasi POV Pengguna di PediaGrow.
///
/// Memiliki dua tab sejajar (mirip tampilan superadmin):
/// 1. "Daftar Dokter" — daftar dokter aktif dengan filter pencarian dan tombol ke profil dokter.
/// 2. "Jadwal Konsultasi" — daftar riwayat jadwal booking yang telah dibuat bersama dokter,
///    dengan kartu yang memperjelas identitas anak (khususnya jika pengguna punya >1 anak).
class DaftarDokterPage extends StatefulWidget {
  final int initialTabIndex;
  final bool inShell;

  const DaftarDokterPage({
    super.key,
    this.initialTabIndex = 0,
    this.inShell = false,
  });

  @override
  State<DaftarDokterPage> createState() => _DaftarDokterPageState();
}

class _DaftarDokterPageState extends State<DaftarDokterPage>
    with SingleTickerProviderStateMixin {
  // Palet Warna Resmi PediaGrow
  static const Color _colorPrimaryBlue = Color(0xFF3985E7);
  static const Color _colorTextBlack = Color(0xFF1A2228);
  static const Color _colorLabelGrey = Color(0xFF667781);
  static const Color _colorCardBg = Color(0xFFFFFFFF);
  static const Color _colorBorder = Color(0xFFE9EDEF);

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = '';
  // Flag untuk membedakan "belum ada data" vs "sedang loading" di DoctorService
  bool _isDoctorInitialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    // Tandai initialized setelah frame pertama agar skeleton tampil dulu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DoctorService().doctorsNotifier.addListener(_onDoctorsLoaded);
      // Jika sudah ada data saat halaman dibuka (dari cache)
      if (DoctorService().currentDoctors.isNotEmpty) {
        if (mounted) setState(() => _isDoctorInitialized = true);
      }
    });
  }

  void _onDoctorsLoaded() {
    if (!mounted) return;
    if (DoctorService().currentDoctors.isNotEmpty && !_isDoctorInitialized) {
      setState(() => _isDoctorInitialized = true);
    }
  }

  @override
  void didUpdateWidget(covariant DaftarDokterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      _tabController.animateTo(widget.initialTabIndex.clamp(0, 1));
    }
  }

  @override
  void dispose() {
    DoctorService().doctorsNotifier.removeListener(_onDoctorsLoaded);
    _tabController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  /// Navigasi ke detail dokter (ProfilDokterPage)
  void _navigateToDetail(DoctorModel doctor) {
    _searchFocusNode.unfocus();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            ProfilDokterPage(doctor: doctor, child: ChildService().activeChild),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 220),
      ),
    );
  }

  void _navigateToNotification() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const NotifikasiPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return child;
        },
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B1014) : Colors.white,
      resizeToAvoidBottomInset: false,
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.of(context).pushAndRemoveUntil(
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    const BerandaPage(),
                transitionsBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ) => child,
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
              (route) => false,
            );
          }
        },
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. Header (56dp)
              _buildHeader(context),

              // 2. Tab Bar (Daftar Dokter | Jadwal Konsultasi)
              _buildTabBar(),

              // 3. Tab Bar View
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDaftarDokterTab(),
                    _buildJadwalKonsultasiTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.inShell ? null : const PediaBottomNavBar(selectedIndex: 1),
    );
  }

  // ─── HEADER ───────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? const Color(0xFF0B1014) : Colors.white,
      height: 56,
      child: Padding(
        padding: const EdgeInsets.only(left: 16.0, right: 14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Konsultasi Dokter',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lato(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Notifikasi Button
            ValueListenableBuilder<int>(
              valueListenable: NotificationService().unreadCountNotifier,
              builder: (context, unreadCount, _) {
                return GestureDetector(
                  onTap: _navigateToNotification,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1A2228)
                              : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF2C363D)
                                : _colorBorder,
                            width: 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x10000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.notifications_none_rounded,
                          color: isDark
                              ? const Color(0xFFD1D7DB)
                              : _colorTextBlack,
                          size: 22,
                        ),
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE53E3E),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              unreadCount > 9 ? '9+' : '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── TAB BAR ──────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? const Color(0xFF0B1014) : Colors.white,
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: _colorPrimaryBlue, width: 3),
        ),
        dividerColor: const Color(0xFFE9EDEF),
        dividerHeight: 1,
        labelPadding: EdgeInsets.zero,
        labelStyle: GoogleFonts.lato(fontSize: 14, fontWeight: FontWeight.bold),
        unselectedLabelStyle: GoogleFonts.lato(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        labelColor: isDark ? const Color(0xFF3985E7) : _colorPrimaryBlue,
        unselectedLabelColor: isDark
            ? const Color(0xFF8696A0)
            : _colorLabelGrey,
        tabs: [
          Tab(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Daftar Dokter'),
                    const SizedBox(width: 6),
                    ValueListenableBuilder<List<DoctorModel>>(
                      valueListenable: DoctorService().doctorsNotifier,
                      builder: (context, doctors, _) {
                        final count = DoctorService().currentDoctors.length;
                        return _buildTabBadge(count, isFirstTab: true);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          Tab(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Jadwal Konsultasi'),
                    const SizedBox(width: 6),
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        ChildService().childrenNotifier,
                        BookingService().bookingsNotifier,
                        BookingService().pendingOrdersNotifier,
                      ]),
                      builder: (context, _) {
                        final filtered = _filterUserSchedules(
                          userChildren: ChildService().childrenNotifier.value,
                          allBookings: BookingService().bookingsNotifier.value,
                          allPendingOrders:
                              BookingService().pendingOrdersNotifier.value,
                        );
                        return _buildTabBadge(
                          filtered.bookings.length + filtered.pendingOrders.length,
                          isFirstTab: false,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBadge(int count, {required bool isFirstTab}) {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (context, child) {
        final isThisTabActive =
            (isFirstTab && _tabController.index == 0) ||
            (!isFirstTab && _tabController.index == 1);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: isThisTabActive
                ? _colorPrimaryBlue
                : const Color(0xFFE9EDEF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.lato(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isThisTabActive ? Colors.white : _colorLabelGrey,
            ),
          ),
        );
      },
    );
  }

  // ─── TAB 1: DAFTAR DOKTER ──────────────────────────────────────────────────
  Widget _buildDaftarDokterTab() {
    return GestureDetector(
      onTap: () => _searchFocusNode.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    // Search Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: _buildSearchBar(),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Builder(
                        builder: (context) {
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          return Text(
                            'Dokter Tersedia',
                            style: GoogleFonts.lato(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? const Color(0xFFE9EDEF)
                                  : _colorTextBlack,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Doctor List
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        DoctorService().doctorsNotifier,
                        JadwalDokterService().jadwalListNotifier,
                        JadwalDokterService().cutiListNotifier,
                        BookingService().bookingsNotifier,
                      ]),
                      builder: (context, _) {
                        final allDoctors = DoctorService().currentDoctors;
                        final filteredDoctors = _searchQuery.isEmpty
                            ? allDoctors
                            : DoctorService().filterDoctors(_searchQuery);

                        // Tampilkan skeleton saat listener baru dipasang dan belum ada data
                        if (!_isDoctorInitialized && filteredDoctors.isEmpty) {
                          return _buildDoctorSkeleton();
                        }

                        if (filteredDoctors.isEmpty) {
                          return _buildEmptyState();
                        }

                        return Column(
                          children: [
                            for (
                              int i = 0;
                              i < filteredDoctors.length;
                              i++
                            ) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                ),
                                child: _buildDoctorCard(filteredDoctors[i]),
                              ),
                              if (i != filteredDoctors.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                        );
                      },
                    ),
                    const Spacer(),
                    const SizedBox(height: 24),
                    const IllustrationForestFooter(fit: BoxFit.fitWidth),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Skeleton loading: beberapa kartu dokter abu-abu placeholder
  Widget _buildDoctorSkeleton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF1A2228) : const Color(0xFFF5F7FA);
    final shimmerColor = isDark ? const Color(0xFF2C363D) : const Color(0xFFE2E8F0);
    return Column(
      children: List.generate(4, (_) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A2228) : _colorCardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF2C363D) : _colorBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: shimmerColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 15,
                      width: 160,
                      decoration: BoxDecoration(
                        color: shimmerColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 110,
                      decoration: BoxDecoration(
                        color: baseColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 12,
                      width: 80,
                      decoration: BoxDecoration(
                        color: baseColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 72,
                height: 32,
                decoration: BoxDecoration(
                  color: shimmerColor,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }

  Widget _buildSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2228) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF2C363D) : _colorBorder,
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.0),
            child: Icon(
              Icons.search_rounded,
              color: Color(0xFF8696A0),
              size: 20,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
              },
              style: GoogleFonts.lato(
                fontSize: 14,
                color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Cari nama dokter...',
                hintStyle: GoogleFonts.lato(
                  fontSize: 14,
                  color: const Color(0xFF8696A0),
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12.0),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.0),
                child: Icon(
                  Icons.close_rounded,
                  color: Color(0xFF8696A0),
                  size: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDoctorCard(DoctorModel doctor) {
    final badge = JadwalDokterService().getDoctorBadge(doctor.id);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PediaInteractiveHoverCard(
      onTap: () => _navigateToDetail(doctor),
      padding: const EdgeInsets.all(14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar Dokter
              DoctorLiveAvatar(
                doctorId: doctor.id,
                doctorName: doctor.name,
                fallbackPhoto: doctor.avatarUrl ?? doctor.assetImagePath,
                size: 58,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF3985E7).withValues(alpha: 0.4)
                      : _colorPrimaryBlue.withValues(alpha: 0.15),
                  width: 1.5,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge Jadwal Dinamis
                    _buildAvailabilityBadge(badge),
                    const SizedBox(height: 3),
                    Text(
                      doctor.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lato(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? const Color(0xFFE9EDEF)
                            : _colorTextBlack,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFFBFDBFE),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        doctor.specialization,
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          color: _colorPrimaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.business_center_outlined,
                          size: 13,
                          color: _colorLabelGrey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${doctor.experienceYears} tahun pengalaman',
                            style: GoogleFonts.lato(
                              fontSize: 11.5,
                              color: _colorLabelGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Divider(
              height: 1,
              thickness: 1,
              color: isDark
                  ? const Color(0xFF2C363D)
                  : const Color(0xFFE9EDEF),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Nominal Biaya Konsultasi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Biaya Konsultasi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lato(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF8696A0)
                            : _colorLabelGrey,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      doctor.consultationFeeFormatted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : _colorPrimaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Tombol Detail Dokter
              GestureDetector(
                onTap: () => _navigateToDetail(doctor),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 7.0,
                  ),
                  decoration: BoxDecoration(
                    color: _colorPrimaryBlue,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: _colorPrimaryBlue.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    'Detail Dokter',
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildAvailabilityBadge(DoctorBadgeInfo badge) {
    Color dotColor;
    Color textColor;
    String label = badge.label;

    switch (badge.type) {
      case DoctorBadgeType.tersediaHariIni:
        dotColor = const Color(0xFF10B981); // hijau
        textColor = const Color(0xFF059669);
        break;
      case DoctorBadgeType.tersediaBesok:
        dotColor = const Color(0xFF3985E7); // biru primer
        textColor = const Color(0xFF3985E7);
        break;
      case DoctorBadgeType.jadwalTerdekat:
        dotColor = const Color(0xFFF59E0B); // kuning/amber
        textColor = const Color(0xFFD97706);
        break;
      case DoctorBadgeType.belumAdaJadwal:
        dotColor = const Color(0xFF8696A0); // abu-abu
        textColor = const Color(0xFF667781);
        break;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.lato(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }

  // ─── TAB 2: JADWAL KONSULTASI (POV PENGGUNA) ──────────────────────────────
  Widget _buildJadwalKonsultasiTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  const SizedBox(height: 14),
                  // Banner Info Jadwal
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildUserScheduleBanner(),
                  ),
                  const SizedBox(height: 12),
                  // List Kartu Booking & Pembayaran Pending Pengguna
                  AnimatedBuilder(
                    animation: Listenable.merge([
                      ChildService().childrenNotifier,
                      BookingService().bookingsNotifier,
                      BookingService().pendingOrdersNotifier,
                    ]),
                    builder: (context, _) {
                      final userChildren = ChildService().childrenNotifier.value;
                      final filtered = _filterUserSchedules(
                        userChildren: userChildren,
                        allBookings: BookingService().bookingsNotifier.value,
                        allPendingOrders:
                            BookingService().pendingOrdersNotifier.value,
                      );

                      if (filtered.bookings.isEmpty &&
                          filtered.pendingOrders.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: _buildEmptyBookingsState(
                            hasNoChildren: userChildren.isEmpty,
                          ),
                        );
                      }

                      return Column(
                        children: [
                          ...filtered.pendingOrders.map((order) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: _buildPendingOrderCard(order),
                            );
                          }),
                          ...filtered.bookings.map((booking) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: _buildUserBookingCard(booking),
                            );
                          }),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Spacer(),
                  const IllustrationForestFooter(fit: BoxFit.fitWidth),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  ({
    List<BookingConsultationModel> bookings,
    List<PendingOrderModel> pendingOrders,
  }) _filterUserSchedules({
    required List<ChildModel> userChildren,
    required List<BookingConsultationModel> allBookings,
    required List<PendingOrderModel> allPendingOrders,
  }) {
    final userChildIds = userChildren.map((c) => c.id).toSet();
    final userChildNames = userChildren
        .map((c) => c.name.toLowerCase().trim())
        .toSet();
    final currentUid = UserService().currentUser.id;

    final myBookings = allBookings.where((booking) {
      final isChildMatch =
          userChildIds.contains(booking.child.id) ||
          userChildNames.contains(booking.child.name.toLowerCase().trim());
      return isChildMatch &&
          !booking.isExpired &&
          !booking.isSelesai &&
          !booking.isDibatalkan;
    }).toList();

    final seen = <String>{};
    final uniqueBookings = <BookingConsultationModel>[];
    for (final b in myBookings) {
      final slotKey =
          '${b.child.name.toLowerCase().trim()}|${b.doctor.name.toLowerCase().trim()}|${b.scheduledDate.year}-${b.scheduledDate.month}-${b.scheduledDate.day}|${b.scheduledTimeSlot.trim()}';
      if (seen.add(b.id) && seen.add(slotKey)) {
        uniqueBookings.add(b);
      }
    }

    uniqueBookings.sort((a, b) {
      final aActive =
          (a.isInTimeWindow || a.status == 'Sedang Berlangsung') && !a.isExpired;
      final bActive =
          (b.isInTimeWindow || b.status == 'Sedang Berlangsung') && !b.isExpired;
      if (aActive && !bActive) return -1;
      if (!aActive && bActive) return 1;
      return a.scheduledStartDateTime.compareTo(b.scheduledStartDateTime);
    });

    final myPendingOrders = allPendingOrders.where((order) {
      if (!order.isPending) return false;
      final isUserMatch =
          (currentUid.isNotEmpty && order.userId == currentUid) ||
          userChildIds.contains(order.child.id) ||
          userChildNames.contains(order.child.name.toLowerCase().trim());
      if (!isUserMatch) return false;
      // Jangan tampilkan lagi jika sudah berhasil menjadi booking resmi
      if (seen.contains('booking-${order.orderId}')) return false;
      return true;
    }).toList();

    myPendingOrders.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));

    return (bookings: uniqueBookings, pendingOrders: myPendingOrders);
  }

  void _openPendingPaymentPage(PendingOrderModel order) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PembayaranKonsultasiPage(
          doctor: order.doctor,
          child: order.child,
          selectedDate: order.scheduledDate,
          selectedTimeSlot: order.scheduledTimeSlot,
          startDateTime: order.scheduledStartDateTime,
          endDateTime: order.scheduledEndDateTime,
          existingPendingOrder: order,
        ),
      ),
    );
  }

  /// Kartu Jadwal Konsultasi yang masih menunggu pembayaran Midtrans (Pending)
  Widget _buildPendingOrderCard(PendingOrderModel order) {
    final isFemale = order.child.gender.toLowerCase() == 'perempuan';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PediaInteractiveHoverCard(
      onTap: () => _openPendingPaymentPage(order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris Atas: Identitas Anak & Badge Pending ──────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                _buildChildAvatar(
                  child: order.child,
                  photoUrl: order.child.photoUrl,
                  isFemale: isFemale,
                  size: 42,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              order.child.name,
                              style: GoogleFonts.lato(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? const Color(0xFFE9EDEF)
                                    : _colorTextBlack,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF451A03)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'Pending',
                              style: GoogleFonts.lato(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? const Color(0xFFFCD34D)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isFemale
                                  ? const Color(0xFFFDF2F8)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isFemale
                                    ? const Color(0xFFFBCFE8)
                                    : const Color(0xFFBFDBFE),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              isFemale
                                  ? 'Anak Perempuan'
                                  : 'Anak Laki-laki',
                              style: GoogleFonts.lato(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: isFemale
                                    ? const Color(0xFFDB2777)
                                    : const Color(0xFF3985E7),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (order.child.ageDescription.isNotEmpty)
                            Text(
                              order.child.ageDescription,
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: _colorLabelGrey,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Kotak Jadwal Tanggal & Jam ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF0F7FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : _colorPrimaryBlue.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 13,
                    color: _colorPrimaryBlue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.formattedDate,
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : _colorPrimaryBlue,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: _colorPrimaryBlue,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    order.scheduledTimeSlot,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? const Color(0xFF93C5FD)
                          : _colorPrimaryBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Info Batas Waktu Pembayaran ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: _PendingCountdownLabel(
              expiresAt: order.expiresAt,
              isDark: isDark,
            ),
          ),

          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 1,
            color: isDark
                ? const Color(0xFF2C363D)
                : const Color(0xFFE9EDEF),
          ),

          // ── Baris Bawah: Dokter & Tombol Lanjutkan Bayar ──────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.medical_services_rounded,
                  size: 14,
                  color: _colorLabelGrey,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.doctor.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lato(
                      fontSize: 12.5,
                      color: _colorLabelGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _openPendingPaymentPage(order),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6.5,
                    ),
                    decoration: BoxDecoration(
                      color: _colorPrimaryBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.payment_rounded,
                          size: 13.5,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Lanjutkan Bayar',
                          style: GoogleFonts.lato(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserScheduleBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _colorPrimaryBlue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _colorPrimaryBlue.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _colorPrimaryBlue.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              size: 18,
              color: _colorPrimaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Booking Saya',
                  style: GoogleFonts.lato(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _colorPrimaryBlue,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Daftar jadwal konsultasi yang telah Anda pesan bersama dokter anak.',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    color: _colorPrimaryBlue.withValues(alpha: 0.85),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu Booking Pengguna dengan identitas anak yang jelas
  /// (sangat penting jika orang tua memiliki lebih dari 1 anak).
  Widget _buildUserBookingCard(BookingConsultationModel booking) {
    final isFemale = booking.child.gender.toLowerCase() == 'perempuan';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PediaInteractiveHoverCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => StatusBookingPage(booking: booking),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris Atas: Identitas Anak (Pasien) & Badge Status ──────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                _buildChildAvatar(
                  child: booking.child,
                  photoUrl: booking.child.photoUrl,
                  isFemale: isFemale,
                  size: 42,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              booking.child.name,
                              style: GoogleFonts.lato(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? const Color(0xFFE9EDEF)
                                    : _colorTextBlack,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBF5FF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              booking.status,
                              style: GoogleFonts.lato(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: _colorPrimaryBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isFemale
                                  ? const Color(0xFFFDF2F8)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isFemale
                                    ? const Color(0xFFFBCFE8)
                                    : const Color(0xFFBFDBFE),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              isFemale
                                  ? 'Anak Perempuan'
                                  : 'Anak Laki-laki',
                              style: GoogleFonts.lato(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: isFemale
                                    ? const Color(0xFFDB2777)
                                    : const Color(0xFF3985E7),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            booking.child.ageDescription,
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              color: _colorLabelGrey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Kotak Jadwal Tanggal & Jam ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF0F7FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : _colorPrimaryBlue.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 13,
                    color: _colorPrimaryBlue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      booking.formattedDate,
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF93C5FD) : _colorPrimaryBlue,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: _colorPrimaryBlue,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    booking.scheduledTimeSlot,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isDark ? const Color(0xFF93C5FD) : _colorPrimaryBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 1,
            color: isDark
                ? const Color(0xFF2C363D)
                : const Color(0xFFE9EDEF),
          ),

          // ── Baris Bawah: Dokter & Tombol Detail ────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.medical_services_rounded,
                  size: 14,
                  color: _colorLabelGrey,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    booking.doctor.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lato(
                      fontSize: 12.5,
                      color: _colorLabelGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildBookingActionButton(booking),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildBookingActionButton(BookingConsultationModel booking) {
    final bool isReady =
        booking.isInTimeWindow || booking.status == 'Sedang Berlangsung';
    final bool isExpired = booking.isExpired;

    String text;
    IconData icon;
    Color bgColor;

    if (isReady) {
      // Jika sudah jadwalnya, ganti tombol menjadi masuk ke ruang obrolan
      text = booking.hasFilledForm ? 'Masuk ke Ruang Obrolan' : 'Mulai Obrolan';
      icon = booking.hasFilledForm
          ? Icons.chat_bubble_outline_rounded
          : Icons.edit_note_rounded;
      bgColor = const Color(0xFF16A34A); // Hijau aktif
    } else if (isExpired) {
      text = 'Selesai';
      icon = Icons.timer_off_outlined;
      bgColor = const Color(0xFF667781);
    } else {
      // Belum jadwalnya
      text = 'Lihat Status';
      icon = Icons.info_outline_rounded;
      bgColor = _colorPrimaryBlue;
    }

    return GestureDetector(
      onTap: () => _onAksiBookingPressed(booking),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isReady
              ? [
                  BoxShadow(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              text,
              style: GoogleFonts.lato(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onAksiBookingPressed(BookingConsultationModel booking) {
    if (booking.isExpired) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => StatusBookingPage(booking: booking)),
      );
      return;
    }

    // Jika sudah masuk waktu jadwal konsultasi (atau status sedang berlangsung)
    if (booking.isInTimeWindow || booking.status == 'Sedang Berlangsung') {
      // Untuk pertama kalinya memulai obrolan: diarahkan ke formulir konsultasi dahulu
      if (!booking.hasFilledForm) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FormulirKonsultasiPage(
              doctor: booking.doctor,
              child: booking.child,
              booking: booking,
            ),
          ),
        );
      } else {
        // Jika sudah pernah mengisi formulir konsultasi, langsung masuk ke ruang obrolan dokter
        final effectiveSessionId = booking.sessionId ?? 'session_${booking.id}';
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatKonsultasiPage(
              doctor: booking.doctor,
              child: booking.child,
              weightKg: booking.weightKg,
              heightCm: booking.heightCm,
              complaint: booking.complaint,
              sessionId: effectiveSessionId,
              booking: booking,
            ),
          ),
        );
      }
    } else {
      // Belum waktu jadwalnya: buka halaman detail & status booking
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => StatusBookingPage(booking: booking)),
      );
    }
  }

  Widget _buildEmptyBookingsState({bool hasNoChildren = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0B1014) : const Color(0xFFEFF6FF),
            shape: BoxShape.circle,
          ),
          child: Icon(
            hasNoChildren ? Icons.child_care_rounded : Icons.event_note_rounded,
            size: 32,
            color: _colorPrimaryBlue,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          hasNoChildren ? 'Belum Ada Profil Anak' : 'Belum Ada Jadwal Booking',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            hasNoChildren
                ? 'Tambahkan data anak Anda terlebih dahulu melalui Beranda untuk mulai menjadwalkan konsultasi dengan dokter anak.'
                : 'Silakan pilih dokter di tab "Daftar Dokter" dan jadwalkan konsultasi untuk anak Anda.',
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(
              fontSize: 12.5,
              color: isDark ? const Color(0xFF8696A0) : _colorLabelGrey,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildChildAvatar({
    ChildModel? child,
    required String? photoUrl,
    required bool isFemale,
    required double size,
  }) {
    return ChildLiveAvatar(
      child: child,
      childId: child?.id,
      childName: child?.name,
      photoUrl: photoUrl ?? child?.photoUrl,
      gender: child?.gender,
      isGirl: isFemale,
      size: size,
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSearching = _searchQuery.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 36.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2228) : const Color(0xFFE9EDEF),
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark
                    ? const Color(0xFF2C363D)
                    : const Color(0xFFE9EDEF),
                width: 1,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              isSearching
                  ? Icons.search_off_rounded
                  : Icons.medical_services_outlined,
              size: 32,
              color: const Color(0xFF8696A0),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isSearching
                ? 'Dokter Tidak Ditemukan'
                : 'Belum Ada Dokter Tersedia',
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isSearching
                ? 'Tidak ada dokter dengan kata kunci "$_searchQuery". Silakan coba kata kunci lain.'
                : 'Daftar dokter belum ditambahkan oleh administrator PMIK. Silakan periksa kembali nanti.',
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(
              fontSize: 13,
              color: isDark ? const Color(0xFF8696A0) : _colorLabelGrey,
              height: 1.4,
            ),
          ),
          if (isSearching) ...[
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(
                'Reset Pencarian',
                style: GoogleFonts.lato(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _colorPrimaryBlue,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Widget hitung mundur batas waktu pembayaran pada kartu jadwal berstatus Pending.
class _PendingCountdownLabel extends StatefulWidget {
  final DateTime expiresAt;
  final bool isDark;

  const _PendingCountdownLabel({
    required this.expiresAt,
    required this.isDark,
  });

  @override
  State<_PendingCountdownLabel> createState() => _PendingCountdownLabelState();
}

class _PendingCountdownLabelState extends State<_PendingCountdownLabel> {
  Timer? _timer;
  late int _remainingSeconds;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _computeRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final secs = _computeRemaining();
      if (mounted) {
        setState(() {
          _remainingSeconds = secs;
        });
      }
      if (secs <= 0) {
        _timer?.cancel();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _PendingCountdownLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiresAt != widget.expiresAt) {
      _remainingSeconds = _computeRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _computeRemaining() {
    final diff = widget.expiresAt.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  String _format(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: widget.isDark
            ? const Color(0xFF451A03).withValues(alpha: 0.45)
            : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: widget.isDark
              ? const Color(0xFF92400E)
              : const Color(0xFFFDE68A),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.timer_outlined,
            size: 13.5,
            color: widget.isDark
                ? const Color(0xFFFCD34D)
                : const Color(0xFFD97706),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Menunggu pembayaran',
              style: GoogleFonts.lato(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: widget.isDark
                    ? const Color(0xFFFDE68A)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
          Text(
            _format(_remainingSeconds),
            style: GoogleFonts.lato(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: widget.isDark
                  ? const Color(0xFFFCD34D)
                  : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }
}

