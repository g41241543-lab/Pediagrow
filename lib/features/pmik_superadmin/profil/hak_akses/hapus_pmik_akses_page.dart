import 'package:flutter/material.dart';

import '../../../../core/services/local_push_service.dart';
import '../../../../core/services/staff_auth_service.dart';
import '../../../../core/services/superadmin_notification_service.dart';
import '../../../../models/staff_account_model.dart';
import '../../../../shared/widgets/pedia_confirm_dialog.dart';

/// Halaman / Dialog Konfirmasi Hapus PMIK untuk Superadmin PediaGrow.
///
/// Mengacu persis pada desain referensi:
/// - Judul: "Hapus Data" (Lato bold 18sp, hitam)
/// - Deskripsi: "Mohon pastikan ulang sebelum menghapus akun PMIK. Apakah anda yakin ingin menghapus?"
/// - Tombol Kiri: Outlined "Ya" (border tipis, teks biru/abu)
/// - Tombol Kanan: Filled "Tidak" (biru #3985E7, teks putih)
class HapusPmikAksesPage extends StatefulWidget {
  final StaffAccount pmik;
  final VoidCallback? onDeleted;

  const HapusPmikAksesPage({
    super.key,
    required this.pmik,
    this.onDeleted,
  });

  /// Helper untuk menampilkan dialog konfirmasi hapus data PMIK
  static Future<bool?> show(
    BuildContext context, {
    required StaffAccount pmik,
    VoidCallback? onDeleted,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => HapusPmikAksesPage(
        pmik: pmik,
        onDeleted: onDeleted,
      ),
    );
  }

  @override
  State<HapusPmikAksesPage> createState() => _HapusPmikAksesPageState();
}

class _HapusPmikAksesPageState extends State<HapusPmikAksesPage> {
  bool _isDeleting = false;

  Future<void> _handleDelete() async {
    setState(() => _isDeleting = true);
    try {
      await StaffAuthService().deleteStaffAccount(widget.pmik.id);

      if (!mounted) return;

      await SuperadminNotificationService().notifyPmikHapus(widget.pmik.name);

      widget.onDeleted?.call();

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        LocalPushService().show(
          title: 'Peringatan',
          body: 'Gagal menghapus PMIK: $e',
          targetRole: PushRole.superadmin,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PediaConfirmDialog(
      title: 'Hapus Akun PMIK',
      message: 'Apakah Anda yakin ingin menghapus akun PMIK ini?',
      cancelText: 'Batal',
      confirmText: 'Hapus',
      isLoading: _isDeleting,
      onConfirm: _handleDelete,
      onCancel: () => Navigator.of(context).pop(false),
    );
  }
}
