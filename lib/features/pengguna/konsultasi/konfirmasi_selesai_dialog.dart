import 'package:flutter/material.dart';

import '../../../shared/widgets/pedia_confirm_dialog.dart';
import 'konsultasi_selesai_dialog.dart';

/// Menampilkan dialog konfirmasi untuk mengakhiri konsultasi dokter.
Future<void> showKonfirmasiSelesaiDialog(
  BuildContext context, {
  VoidCallback? onConfirmed,
}) async {
  final confirmed = await PediaConfirmDialog.show(
    context,
    title: 'Akhiri Konsultasi',
    message: 'Apakah Anda yakin ingin mengakhiri sesi konsultasi ini?',
    cancelText: 'Batal',
    confirmText: 'Akhiri',
  );

  if (confirmed == true) {
    if (onConfirmed != null) {
      onConfirmed();
    } else {
      if (context.mounted) {
        showKonsultasiSelesaiDialog(context);
      }
    }
  }
}

/// Widget untuk Dialog Konfirmasi Selesai Konsultasi terstandarisasi.
class KonfirmasiSelesaiDialog extends StatelessWidget {
  final VoidCallback onConfirmed;
  final VoidCallback? onCancel;

  const KonfirmasiSelesaiDialog({
    super.key,
    required this.onConfirmed,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return PediaConfirmDialog(
      title: 'Akhiri Konsultasi',
      message: 'Apakah Anda yakin ingin mengakhiri sesi konsultasi ini?',
      cancelText: 'Batal',
      confirmText: 'Akhiri',
      onConfirm: onConfirmed,
      onCancel: onCancel ?? () => Navigator.pop(context),
    );
  }
}
