import 'package:flutter/material.dart';

import '../../../shared/widgets/pedia_confirm_dialog.dart';

/// Dialog konfirmasi modal untuk menghapus profil anak.
///
/// Menggunakan standar dialog konfirmasi resmi PediaGrow:
/// - Judul: "Hapus Profil Anak"
/// - Pesan to-the-point: "Apakah Anda yakin ingin menghapus profil anak ini?"
/// - Tombol Batal (Outlined) di kiri & Tombol Hapus (Merah #DC2626) di kanan.
class HapusAnakDialog extends StatelessWidget {
  final VoidCallback onConfirmDelete;

  const HapusAnakDialog({
    super.key,
    required this.onConfirmDelete,
  });

  /// Helper untuk menampilkan dialog konfirmasi hapus
  static Future<bool?> show(
    BuildContext context, {
    required VoidCallback onConfirmDelete,
  }) {
    return PediaConfirmDialog.show(
      context,
      title: 'Hapus Profil Anak',
      message: 'Apakah Anda yakin ingin menghapus profil anak ini?',
      cancelText: 'Batal',
      confirmText: 'Hapus',
      onConfirm: onConfirmDelete,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PediaConfirmDialog(
      title: 'Hapus Profil Anak',
      message: 'Apakah Anda yakin ingin menghapus profil anak ini?',
      cancelText: 'Batal',
      confirmText: 'Hapus',
      onConfirm: onConfirmDelete,
    );
  }
}
