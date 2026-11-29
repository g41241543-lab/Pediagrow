import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/staff_auth_service.dart';
import '../../features/auth/auth_choice_page.dart';

/// Menampilkan pop up dialog konfirmasi keluar/logout untuk role staf
/// (PMIK Admin, PMIK Superadmin, dan Dokter), selaras dengan dialog Pengguna.
Future<bool?> showStaffLogoutDialog(
  BuildContext context, {
  required String roleLabel,
  VoidCallback? onBeforeLogout,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StaffLogoutDialog(
      roleLabel: roleLabel,
      onBeforeLogout: onBeforeLogout,
    ),
  );
}

/// Tombol keluar akun yang bersih dan serasi dengan desain PediaGrow
/// untuk halaman profil PMIK Admin, Superadmin, dan Dokter.
class StaffLogoutButton extends StatelessWidget {
  final VoidCallback onTap;
  final String label;

  const StaffLogoutButton({
    super.key,
    required this.onTap,
    this.label = 'Keluar dari Akun',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? const Color(0xFFDC2626).withValues(alpha: 0.14)
        : const Color(0xFFFEF2F2);
    final borderColor = isDark
        ? const Color(0xFFEF4444).withValues(alpha: 0.35)
        : const Color(0xFFFECACA);
    final fgColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    return SizedBox(
      height: 50.0,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(Icons.logout_rounded, size: 20, color: fgColor),
        label: Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: fgColor,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          side: BorderSide(color: borderColor, width: 1.2),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
    );
  }
}

/// Dialog konfirmasi keluar akun (logout) staf PediaGrow yang disamakan
/// dengan desain ringkas dialog keluar pada role Pengguna.
class StaffLogoutDialog extends StatefulWidget {
  final String roleLabel;
  final VoidCallback? onBeforeLogout;

  const StaffLogoutDialog({
    super.key,
    required this.roleLabel,
    this.onBeforeLogout,
  });

  @override
  State<StaffLogoutDialog> createState() => _StaffLogoutDialogState();
}

class _StaffLogoutDialogState extends State<StaffLogoutDialog> {
  /// Guard: mencegah tap ganda dan memastikan logout hanya diproses sekali.
  bool _isLoggingOut = false;

  void _handleConfirmLogout(BuildContext dialogContext) {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    widget.onBeforeLogout?.call();

    final navigator = Navigator.of(dialogContext);
    navigator.pop(true);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthChoicePage()),
      (route) => false,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      StaffAuthService().logout();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: isDark ? const Color(0xFF1A2228) : Colors.white,
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),

            // Judul Dialog
            Text(
              'Keluar dari Akun',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF000000),
              ),
            ),
            const SizedBox(height: 8),

            // Pertanyaan / Pesan Konfirmasi
            Text(
              'Apakah Anda yakin ingin keluar dari akun ${widget.roleLabel} Anda?',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 14,
                color: isDark
                    ? const Color(0xFF8696A0)
                    : const Color(0xFF667781),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

            // Baris Tombol Aksi: Batal & Keluar
            Row(
              children: [
                // Tombol Batal
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: _isLoggingOut
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF2C363D)
                              : const Color(0xFFD1D7DB),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        'Batal',
                        style: GoogleFonts.lato(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF8696A0)
                              : const Color(0xFF2C363D),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Tombol Keluar (Aksi Konfirmasi)
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _isLoggingOut
                          ? null
                          : () => _handleConfirmLogout(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        disabledBackgroundColor:
                            const Color(0xFFDC2626).withValues(alpha: 0.6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        'Keluar',
                        style: GoogleFonts.lato(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
