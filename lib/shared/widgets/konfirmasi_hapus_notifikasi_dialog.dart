import 'package:flutter/material.dart';

import 'pedia_confirm_dialog.dart';

/// Modal dialog konfirmasi untuk menghapus notifikasi (satuan maupun keseluruhan).
///
/// Menggunakan standar dialog konfirmasi resmi PediaGrow:
/// - Judul tebal di tengah, pesan ringkas to-the-point
/// - Tombol Batal (Outlined) di kiri, Hapus (Merah #DC2626) di kanan
class KonfirmasiHapusNotifikasiDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmText;
  final VoidCallback onConfirm;

  const KonfirmasiHapusNotifikasiDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmText,
    required this.onConfirm,
  });

  /// Helper untuk konfirmasi hapus 1 notifikasi
  static Future<bool?> showSingle(
    BuildContext context, {
    required VoidCallback onConfirm,
  }) {
    return PediaConfirmDialog.show(
      context,
      title: 'Hapus Notifikasi',
      message: 'Apakah Anda yakin ingin menghapus notifikasi ini?',
      cancelText: 'Batal',
      confirmText: 'Hapus',
      onConfirm: onConfirm,
    );
  }

  /// Helper untuk konfirmasi hapus seluruh notifikasi
  static Future<bool?> showAll(
    BuildContext context, {
    required VoidCallback onConfirm,
  }) {
    return PediaConfirmDialog.show(
      context,
      title: 'Hapus Semua Notifikasi',
      message: 'Apakah Anda yakin ingin menghapus seluruh notifikasi?',
      cancelText: 'Batal',
      confirmText: 'Hapus Semua',
      onConfirm: onConfirm,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PediaConfirmDialog(
      title: title,
      message: message,
      cancelText: 'Batal',
      confirmText: confirmText,
      onConfirm: onConfirm,
      onCancel: () => Navigator.of(context).pop(false),
    );
  }
}
