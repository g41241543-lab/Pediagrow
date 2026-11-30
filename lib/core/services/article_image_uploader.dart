import 'dart:convert';
import 'dart:io';

import 'storage_service.dart';

/// Service helper untuk memproses gambar artikel agar bisa disimpan di Cloud Firestore
/// dan ditampilkan lintas perangkat (Pengguna, Dokter, PMIK, Superadmin)
/// menggunakan Base64 Data URI tanpa memerlukan Firebase Storage.
class ArticleImageUploader {
  /// Batas maksimal ukuran file mentah untuk gambar artikel (450 KB).
  /// Setelah di-encode ke Base64 (~600 KB), dokumen Firestore tetap aman
  /// di bawah batas maksimal 1 MiB per dokumen.
  static const int maxArticleImageBytes = 450 * 1024;

  /// Mengonversi [file] gambar lokal menjadi Base64 Data URI untuk disimpan
  /// pada field `imageUrl` di [ArtikelModel] / Cloud Firestore.
  static Future<String> upload(File file) async {
    if (!await file.exists()) {
      throw StateError('File gambar tidak ditemukan.');
    }

    // Gunakan StorageService terlebih dahulu jika ukuran <= 150 KB.
    final persisted = await StorageService.toPersistableString(file.path);
    if (persisted.isNotEmpty) {
      return persisted;
    }

    // Jika melebihi 150 KB namun masih dalam batas aman dokumen Firestore (<= 450 KB),
    // encode langsung agar gambar artikel dari galeri/kamera tetap tersimpan.
    final bytes = await file.readAsBytes();
    if (bytes.length > maxArticleImageBytes) {
      final sizeKb = (bytes.length / 1024).round();
      throw StateError(
        'Ukuran gambar terlalu besar ($sizeKb KB). Maksimal 450 KB agar dapat disimpan.',
      );
    }

    final lower = file.path.toLowerCase();
    String mime = 'image/jpeg';
    if (lower.endsWith('.png')) {
      mime = 'image/png';
    } else if (lower.endsWith('.webp')) {
      mime = 'image/webp';
    }
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }
}
