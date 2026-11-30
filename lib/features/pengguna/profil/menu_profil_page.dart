import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/storage_service.dart';

import '../../../core/services/local_push_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/user_service.dart';
import '../../../models/user_model.dart';
import '../../../shared/widgets/illustration_forest_footer.dart';
import '../../../shared/widgets/pedia_bottom_nav_bar.dart';
import '../../auth/terms_page.dart';
import '../beranda/notifikasi_page.dart';
import 'keluar_logout_dialog.dart';
import 'profil_ibu_page.dart';
import 'tentang_aplikasi_page.dart';
import 'tampilan_page.dart';
import 'ubah_password_page.dart';
import '../../../shared/widgets/pedia_banner.dart';

/// Halaman Menu Profil Ibu PediaGrow.
///
/// Halaman utama tab navigasi bawah (bottom tab ke-4):
/// 1. Header Tetap (56dp) di bawah SafeArea:
///    - Judul "Profil Ibu" (Lato Bold 20, #000000), 16dp dari pinggir kiri layar.
///    - Tanpa tombol back (karena merupakan halaman utama tab navigasi).
///    - Ikon notifikasi lonceng di kanan atas (onTap -> NotifikasiPage) sama dengan beranda_page.dart (31x31).
/// 2. Konten Scrollable:
///    - Padding horizontal 16dp konsisten.
///    - Kartu Profil Ibu: avatar bulat (placeholder abu-abu terang / foto lokal kamera/galeri)
///      + nama user dinamis dari [UserService] (Lato Bold 18 #000000 sejajar tengah).
///    - Divider tipis abu-abu di bawah kartu profil.
///    - 5 Daftar Menu vertikal:
///      1. Profil (person outline) -> profil_ibu_page.dart
///      2. Ubah Kata Sandi (key outline) -> ubah_password_page.dart
///      3. Tentang Aplikasi (info outline) -> tentang_aplikasi_page.dart
///      4. Keluar (logout outline) -> Alert dialog konfirmasi keluar
///      5. Syarat dan Ketentuan (document outline) -> terms_page.dart
///    - Tipografi: Lato Reguler 18 #000000, icon hitam 22-24dp, chevron right (>), dan animasi onTap.
///    - Ilustrasi penutup footer pemandangan hutan/rumput/tenda reusable menempel di bawah konten sebelum navbar.
/// 3. Navigation Bar Tetap (68dp, #F2EDED) di posisi Scaffold:
///    - Menu Profil Ibu terpilih dengan bulatan putih dan ikon biru (#72A9F4).
class MenuProfilPage extends StatefulWidget {
  final bool showSuccessBanner;
  final String? successMessage;
  final bool inShell;

  const MenuProfilPage({
    super.key,
    this.showSuccessBanner = false,
    this.successMessage,
    this.inShell = false,
  });

  @override
  State<MenuProfilPage> createState() => _MenuProfilPageState();
}

class _MenuProfilPageState extends State<MenuProfilPage> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploadingAvatar = false;

  /// Snapshot lokal data user — diperbarui via listener manual.
  /// Menggunakan state lokal (bukan ValueListenableBuilder) agar bisa
  /// dibekukan saat proses logout berlangsung.
  late UserModel _currentUser;

  /// Guard: saat true, _onUserUpdated tidak akan memperbarui _currentUser.
  /// Ini mencegah header Profil berubah ke "Tamu" selama transisi logout.
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _currentUser = UserService().currentUser;
    UserService().currentUserNotifier.addListener(_onUserUpdated);
    if (widget.showSuccessBanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerSuccessBanner(
          message: widget.successMessage ?? 'Berhasil Memperbarui Profil',
        );
      });
    }
  }

  @override
  void dispose() {
    UserService().currentUserNotifier.removeListener(_onUserUpdated);
    super.dispose();
  }

  /// Listener manual — diblokir saat _isLoggingOut = true agar tidak
  /// memicu setState dengan data "Tamu" saat transisi logout berjalan.
  void _onUserUpdated() {
    if (!mounted || _isLoggingOut) return;
    setState(() {
      _currentUser = UserService().currentUser;
    });
  }

  void _triggerSuccessBanner({String message = 'Berhasil Memperbarui Profil'}) {
    LocalPushService().show(
      title: 'PediaGrow',
      body: message,
      targetRole: PushRole.pengguna,
    );
  }

  void _navigateTo(Widget page) async {
    final result = await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => page));
    if (mounted && !_isLoggingOut) {
      setState(() {
        _currentUser = UserService().currentUser;
      });
    }
    if (result != null && mounted) {
      if (result is String && result.isNotEmpty) {
        _triggerSuccessBanner(message: result);
      } else if (result == true) {
        _triggerSuccessBanner(message: 'Berhasil Memperbarui Profil');
      }
    }
  }

  /// Menampilkan opsi pemilihan sumber gambar (Kamera atau Galeri)
  void _showImagePickerOptions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1A2228) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2C363D) : const Color(0xFFD1D7DB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ubah Foto Profil',
                  style: GoogleFonts.lato(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFECF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: Color(0xFF3985E7),
                      size: 24,
                    ),
                  ),
                  title: Text(
                    'Ambil Foto dari Kamera',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000),
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
                Divider(
                  height: 1,
                  color: isDark ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF),
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFECF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: Color(0xFF3985E7),
                      size: 24,
                    ),
                  ),
                  title: Text(
                    'Pilih Foto dari Galeri',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000),
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: StorageService.avatarMaxDimension,
        maxHeight: StorageService.avatarMaxDimension,
        imageQuality: StorageService.pickerImageQuality,
      );

      if (pickedFile != null) {
        if (mounted) setState(() => _isUploadingAvatar = true);
        try {
          await UserService().updateAvatar(pickedFile.path);
          if (mounted) {
            _triggerSuccessBanner(message: 'Berhasil Memperbarui Foto Profil.');
          }
        } finally {
          if (mounted) setState(() => _isUploadingAvatar = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        PediaBanner.showError(
          context,
          message: 'Gagal memilih gambar: $e',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B1014) : Colors.white;
    final dividerColor = isDark ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              children: [
                // ---------------------------------------------------------------
                // 1. HEADER TETAP DI POSISI ATAS (56dp)
                // ---------------------------------------------------------------
                _buildFixedHeader(),

                // ---------------------------------------------------------------
                // 2. KONTEN SCROLLABLE (KARTU PROFIL + DAFTAR MENU + ILUSTRASI)
                // ---------------------------------------------------------------
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 12),

                                // Kartu Profil Ibu (Avatar Bulat + Nama Lengkap Dinamis)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: _buildProfileCard(),
                                ),

                                const SizedBox(height: 16),

                                // Garis pembatas tipis di bawah kartu profil
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: dividerColor,
                                ),

                                const SizedBox(height: 8),

                                // Daftar 5 Menu Vertikal
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: _buildMenuList(),
                                ),

                                // Spacer fleksibel agar ilustrasi menempel di bagian bawah
                                const Spacer(),

                                // Ilustrasi Pemandangan Hutan/Rumput/Tenda Reusable
                                const IllustrationForestFooter(
                                  fit: BoxFit.fitWidth,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            // ---------------------------------------------------------------
            // 3. SUCCESS NOTIFICATION BANNER (MELAYANG DI ATAS KONTEN)
            // ---------------------------------------------------------------
            _buildSuccessBanner(),
          ],
        ),
      ),
      // Navigation Bar tetap di posisi Scaffold
      bottomNavigationBar: widget.inShell ? null : _buildFixedNavBar(),
    );
  }

  // -------------------------------------------------------------------------
  // SUCCESS BANNER (NOTIFIKASI BERHASIL MEMPERBARUI PROFIL)
  // -------------------------------------------------------------------------
  Widget _buildSuccessBanner() {
    return const SizedBox.shrink();
  }

  // -------------------------------------------------------------------------
  // 1. HEADER TETAP DI ATAS (56dp)
  // -------------------------------------------------------------------------
  Widget _buildFixedHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerTextColor = isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000);
    final notifCircleBg = isDark ? const Color(0xFF1A2228) : Colors.white;
    final notifIconColor = isDark ? const Color(0xFFE9EDEF) : const Color(0xFF1A2228);

    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.only(left: 16.0, right: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Nama Halaman: Profil Ibu (Lato Bold 20, dinamis terhadap dark mode)
            Text(
              'Profil Ibu',
              style: GoogleFonts.lato(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: headerTextColor,
              ),
            ),
            const Spacer(),

            // Lingkaran Notifikasi (31×31, #FFFFFF/Surface, 12dp dari kanan) + badge angka
            ValueListenableBuilder<int>(
              valueListenable: NotificationService().unreadCountNotifier,
              builder: (context, unreadCount, _) {
                return GestureDetector(
                  onTap: () => _navigateTo(const NotifikasiPage()),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: notifCircleBg,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1F000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.notifications_none_rounded,
                          color: notifIconColor,
                          size: 22,
                        ),
                      ),
                      // Badge angka notifikasi belum dibaca
                      if (unreadCount > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE53E3E),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: Colors.white, width: 1),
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

  // -------------------------------------------------------------------------
  // 2. KARTU PROFIL USER (Avatar bulat + Nama dinamis sejajar tengah)
  // -------------------------------------------------------------------------
  Widget _buildProfileCard() {
    // Gunakan _currentUser (state lokal) bukan ValueListenableBuilder.
    // Dengan cara ini tampilan profil bisa "dibekukan" saat _isLoggingOut = true.
    final user = _currentUser;
    final hasPhoto = user.avatarPath != null && user.avatarPath!.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Avatar bulat (placeholder icon user / foto URL/lokal)
        GestureDetector(
          onTap: _isUploadingAvatar ? null : _showImagePickerOptions,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFE9EDEF),
                ),
                clipBehavior: Clip.antiAlias,
                child: _isUploadingAvatar
                    ? const Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Color(0xFF3985E7),
                          ),
                        ),
                      )
                    : hasPhoto
                        ? StorageService.buildImageWidget(
                            user.avatarPath,
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                            placeholder: const Icon(
                              Icons.person,
                              size: 40,
                              color: Color(0xFF667781),
                            ),
                            errorWidget: const Icon(
                              Icons.person,
                              size: 40,
                              color: Color(0xFF667781),
                            ),
                          )
                        : const Icon(
                            Icons.person,
                            size: 40,
                            color: Color(0xFF667781),
                          ),
              ),

              // Badge kecil kamera di pojok kanan bawah avatar
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3985E7),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),

        // Nama Lengkap User (Dinamis, teks bold sejajar tengah)
        Expanded(
          child: InkWell(
            onTap: () => _navigateTo(const ProfilIbuPage()),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    user.name.isNotEmpty
                        ? user.name
                        : 'Susanti Saputri Dewi',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lato(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFFE9EDEF)
                          : const Color(0xFF000000),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // 3. DAFTAR MENU (6 Item Vertikal)
  // -------------------------------------------------------------------------
  Widget _buildMenuList() {
    return Column(
      children: [
        // 1. Profil (person outline -> profil_ibu_page.dart)
        _buildMenuItem(
          icon: Icons.person_outline_rounded,
          title: 'Profil',
          onTap: () => _navigateTo(const ProfilIbuPage()),
        ),

        // 2. Ubah Kata Sandi (key outline -> ubah_password_page.dart)
        _buildMenuItem(
          icon: Icons.vpn_key_outlined,
          title: 'Ubah Kata Sandi',
          onTap: () => _navigateTo(const UbahPasswordPage()),
        ),

        // 3. Tampilan (palette outline -> tampilan_page.dart)
        _buildMenuItem(
          icon: Icons.palette_outlined,
          title: 'Tampilan',
          onTap: () => _navigateTo(const TampilanPage()),
        ),

        // 4. Tentang Aplikasi (info outline -> tentang_aplikasi_page.dart)
        _buildMenuItem(
          icon: Icons.info_outline_rounded,
          title: 'Tentang Aplikasi',
          onTap: () => _navigateTo(const TentangAplikasiPage()),
        ),

        // 5. Syarat dan Ketentuan (document outline -> terms_page.dart)
        _buildMenuItem(
          icon: Icons.description_outlined,
          title: 'Syarat dan Ketentuan',
          onTap: () => _navigateTo(const TermsPage()),
        ),

        // 6. Keluar (logout outline -> konfirmasi dialog) — merah, paling bawah
        _buildMenuItem(
          icon: Icons.logout_rounded,
          title: 'Keluar',
          isRed: true,
          showDivider: false,
          onTap: () {
            // Set guard SEBELUM membuka dialog agar _onUserUpdated tidak
            // memicu rebuild saat sesi dihapus di belakang layar.
            _isLoggingOut = true;
            showKeluarLogoutDialog(context).then((_) {
              // Jika dialog ditutup tanpa logout (tap di luar atau Batal),
              // reset guard supaya profil kembali reaktif.
              if (mounted && UserService().isLoggedIn) {
                _isLoggingOut = false;
              }
            });
          },
        ),
      ],
    );
  }

  /// Helper untuk membangun satu baris item menu
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool showDivider = true,
    bool isRed = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final itemTextColor = isRed
        ? const Color(0xFFE53935)
        : (isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000));
    final itemDividerColor = isDark ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF);

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            splashColor: const Color(0x1A72A9F4),
            highlightColor: const Color(0x0D72A9F4),
            child: SizedBox(
              height: 54,
              child: Row(
                children: [
                  // Icon Outline sebelah kiri
                  Icon(icon, size: 22, color: itemTextColor),
                  const SizedBox(width: 14),

                  // Label Teks Nama Menu
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.lato(
                        fontSize: 18,
                        fontWeight: FontWeight.normal,
                        color: itemTextColor,
                      ),
                    ),
                  ),

                  // Ikon Selanjutnya (>) sebelah kanan
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: itemTextColor,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, thickness: 1, color: itemDividerColor),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // 4. NAVIGATION BAR TETAP (68dp, #F2EDED)
  // Warna #F2EDED, tinggi 68dp (range 65-70dp)
  // State aktif (Profil Ibu): icon dengan background lingkaran putih, warna icon biru #72A9F4
  // State tidak aktif: icon & label abu-abu #9E9E9E
  // -------------------------------------------------------------------------
  Widget _buildFixedNavBar() {
    return const PediaBottomNavBar(selectedIndex: 3);
  }
}

