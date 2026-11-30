import 'package:flutter/material.dart';

import '../../../../core/services/doctor_service.dart';
import '../../../../core/services/local_push_service.dart';
import '../../../../models/doctor_model.dart';
import '../../../../shared/widgets/pedia_confirm_dialog.dart';

/// Halaman / Dialog Konfirmasi Hapus Dokter untuk Superadmin PediaGrow.
///
/// Mengacu persis pada desain referensi:
/// - Judul: "Hapus Data" (Lato bold 18sp, hitam)
/// - Deskripsi: "Mohon pastikan ulang sebelum menghapus akun Dokter. Apakah anda yakin ingin menghapus?"
/// - Tombol Kiri: Outlined "Ya" (putih dengan border tipis, teks biru)
/// - Tombol Kanan: Filled "Tidak" (biru #3985E7, teks putih)
class HapusDokterAksesPage extends StatefulWidget {
  final DoctorModel doctor;
  final VoidCallback? onDeleted;

  const HapusDokterAksesPage({
    super.key,
    required this.doctor,
    this.onDeleted,
  });

  /// Helper untuk menampilkan dialog konfirmasi hapus data
  static Future<bool?> show(
    BuildContext context, {
    required DoctorModel doctor,
    VoidCallback? onDeleted,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => HapusDokterAksesPage(
        doctor: doctor,
        onDeleted: onDeleted,
      ),
    );
  }

  @override
  State<HapusDokterAksesPage> createState() => _HapusDokterAksesPageState();
}

class _HapusDokterAksesPageState extends State<HapusDokterAksesPage> {
  bool _isDeleting = false;

  Future<void> _handleDelete() async {
    setState(() => _isDeleting = true);
    try {
      await DoctorService().deleteDoctor(widget.doctor.id);

      if (!mounted) return;

      widget.onDeleted?.call();

      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        LocalPushService().show(
          title: 'Peringatan',
          body: 'Gagal menghapus dokter: $e',
          targetRole: PushRole.superadmin,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PediaConfirmDialog(
      title: 'Hapus Akun Dokter',
      message: 'Apakah Anda yakin ingin menghapus akun Dokter ini?',
      cancelText: 'Batal',
      confirmText: 'Hapus',
      isLoading: _isDeleting,
      onConfirm: _handleDelete,
      onCancel: () => Navigator.of(context).pop(false),
    );
  }
}
