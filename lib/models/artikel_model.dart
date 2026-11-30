import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representasi data Artikel Kesehatan pada aplikasi PediaGrow.
///
/// Model ini dirancang fleksibel untuk:
/// - Pengambilan data dari database lokal (SQLite) maupun remote REST API / PMIK backend.
/// - Manajemen konten oleh role PMIK (Admin & Superadmin).
/// - Penampilan data dinamis pada halaman daftar dan halaman detail artikel pengguna.
class ArtikelModel {
  final String? id; // ID dokumen Firestore
  final String judul;
  final String kategori; // Default: 'Artikel'
  final List<String> subKategori; // contoh: ['Apa itu Stunting?'] atau ['Stunting', 'Wasting']
  final String tanggal; // Format tampilan: '26 Agustus 2026'
  final String? assetImagePath; // Path aset lokal
  final String? imageUrl; // URL remote jika diupload oleh PMIK
  final String penulis; // Profil PMIK/Admin, contoh: 'Pego'
  final String? deskripsi;
  final String? pengertian;
  final String isiLengkap; // Teks lengkap atau konten dinamis tambahan
  final DateTime? createdAt;

  const ArtikelModel({
    this.id,
    required this.judul,
    this.kategori = 'Artikel',
    this.subKategori = const [],
    required this.tanggal,
    this.assetImagePath,
    this.imageUrl,
    this.penulis = 'Pego',
    this.deskripsi,
    this.pengertian,
    this.isiLengkap = '',
    this.createdAt,
  });

  /// Alias kompatibilitas untuk judul
  String get title => judul;

  /// Alias kompatibilitas untuk kategori
  String get category => kategori;

  /// Mengembalikan gambar yang akan ditampilkan.
  /// Memprioritaskan imageUrl (Firebase/remote) agar gambar yang diupload
  /// PMIK/Superadmin selalu tampil. Fallback ke assetImagePath jika tidak ada.
  String? get displayImage =>
      (imageUrl != null && imageUrl!.isNotEmpty)
          ? imageUrl
          : ((assetImagePath != null && assetImagePath!.isNotEmpty) ? assetImagePath : null);

  /// Apakah gambar merupakan aset lokal (asset bawaan aplikasi)
  bool get isAssetImage =>
      displayImage != null &&
      displayImage!.startsWith('assets/');

  /// Apakah gambar berupa file lokal dari image_picker
  bool get isLocalFile =>
      displayImage != null &&
      (displayImage!.startsWith('/') || displayImage!.startsWith('file://'));

  /// Konversi dari Map SQLite / Database lokal
  factory ArtikelModel.fromMap(Map<String, dynamic> map) {
    List<String> parseSubKategori(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.map((e) => e.toString()).toList();
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString()).toList();
          }
        } catch (_) {
          return raw.split(',').map((e) => e.trim()).toList();
        }
      }
      return [];
    }

    final image = (map['image_url'] ?? map['gambar_url'] ?? map['asset_image_path']) as String?;
    final dateStr = (map['tanggal'] ?? map['dibuat_pada'])?.toString() ?? '';
    final summary = (map['deskripsi'] ?? map['ringkasan'] ?? map['pengertian']) as String?;
    final fullContent = (map['isi_lengkap'] ?? map['isi'] ?? summary) as String? ?? '';

    return ArtikelModel(
      id: map['id']?.toString(),
      judul: (map['judul'] as String?) ?? '',
      kategori: (map['kategori'] as String?) ?? 'Artikel',
      subKategori: parseSubKategori(map['sub_kategori']),
      tanggal: dateStr,
      assetImagePath: map['asset_image_path'] as String?,
      imageUrl: image,
      penulis: (map['penulis'] as String?) ?? 'Pego',
      deskripsi: summary,
      pengertian: (map['pengertian'] as String?) ?? summary,
      isiLengkap: fullContent,
    );
  }


  /// Konversi ke Map SQLite
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'judul': judul,
      'kategori': kategori,
      'sub_kategori': jsonEncode(subKategori),
      'tanggal': tanggal,
      'asset_image_path': assetImagePath,
      'image_url': imageUrl,
      'penulis': penulis,
      'deskripsi': deskripsi,
      'pengertian': pengertian,
      'isi_lengkap': isiLengkap,
    };
  }

  /// Konversi dari JSON (REST API / Firebase)
  factory ArtikelModel.fromJson(Map<String, dynamic> json) =>
      ArtikelModel.fromMap(json);

  /// Konversi ke JSON
  Map<String, dynamic> toJson() => toMap();

  /// Factory dari dokumen Firestore (collection `artikel_kesehatan`).
  factory ArtikelModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};

    // String kosong dianggap null.
    String? text(dynamic v) {
      final s = v?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final sub = d['subKategori'];
    final ringkasan = text(d['deskripsi']);

    return ArtikelModel(
      id: doc.id,
      judul: (d['judul'] as String?) ?? '',
      kategori: text(d['kategori']) ?? 'Artikel',
      subKategori: sub is List
          ? sub.map((e) => e.toString()).toList()
          : <String>[],
      tanggal: (d['tanggal'] as String?) ?? '',
      assetImagePath: text(d['assetImagePath'] ?? d['asset_image_path']),
      imageUrl: text(d['imageUrl'] ?? d['image_url'] ?? d['gambar_url']),
      penulis: text(d['penulis']) ?? 'Pego',
      deskripsi: ringkasan,
      pengertian: text(d['pengertian']) ?? ringkasan,
      isiLengkap: (d['isiLengkap'] as String?) ?? ringkasan ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Map untuk disimpan ke Firestore. `createdAt` dan `updatedAt` ditambahkan
  /// oleh [ArtikelService].
  Map<String, dynamic> toFirestore() {
    return {
      'judul': judul,
      'kategori': kategori,
      'subKategori': subKategori,
      'tanggal': tanggal,
      'assetImagePath': assetImagePath,
      'imageUrl': imageUrl,
      'penulis': penulis,
      'deskripsi': deskripsi,
      'pengertian': pengertian,
      'isiLengkap': isiLengkap,
    };
  }

  ArtikelModel copyWith({
    String? id,
    String? judul,
    String? kategori,
    List<String>? subKategori,
    String? tanggal,
    String? assetImagePath,
    String? imageUrl,
    String? penulis,
    String? deskripsi,
    String? pengertian,
    String? isiLengkap,
    DateTime? createdAt,
  }) {
    return ArtikelModel(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      kategori: kategori ?? this.kategori,
      subKategori: subKategori ?? this.subKategori,
      tanggal: tanggal ?? this.tanggal,
      assetImagePath: assetImagePath ?? this.assetImagePath,
      imageUrl: imageUrl ?? this.imageUrl,
      penulis: penulis ?? this.penulis,
      deskripsi: deskripsi ?? this.deskripsi,
      pengertian: pengertian ?? this.pengertian,
      isiLengkap: isiLengkap ?? this.isiLengkap,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Data awal/seed default sesuai acuan desain referensi PediaGrow
  static const List<ArtikelModel> seedArticles = [
    ArtikelModel(
      id: 'artikel_1',
      judul: 'Stunting',
      kategori: 'Artikel',
      subKategori: ['Apa itu Stunting?'],
      tanggal: '26 Agustus 2026',
      assetImagePath: 'assets/images/artikel_stunting.jpg',
      penulis: 'Pego',
      deskripsi:
          'Stunting merupakan suatu keadaan di mana tinggi badan anak lebih rendah dari rata-rata untuk usianya karena kekurangan nutrisi yang berlangsung dalam jangka waktu yang lama. Hal ini dapat disebabkan oleh kurangnya asupan gizi pada ibu selama kehamilan atau pada anak saat sedang dalam masa pertumbuhan.',
      pengertian:
          'Stunting adalah masalah kurang gizi kronis yang disebabkan oleh asupan gizi yang kurang dalam waktu cukup lama akibat pemberian makanan yang tidak sesuai dengan kebutuhan gizi. Stunting dapat terjadi mulai janin masih dalam kandungan dan baru nampak saat anak berusia dua tahun (Kementerian Kesehatan Republik Indonesia, 2016). Stunting dan kekurangan gizi lainnya yang terjadi pada 1.000 HPK tidak hanya menyebabkan hambatan pertumbuhan fisik dan meningkatkan kerentanan terhadap penyakit, tetapi juga mengancam perkembangan kognitif yang akan berpengaruh pada tingkat kecerdasan saat ini dan produktivitas anak di masa dewasanya.',
      isiLengkap: '',
    ),
    ArtikelModel(
      id: 'artikel_2',
      judul:
          'Selain Stunting, Wasting Juga Salah Satu Bentuk Masalah Gizi Anak yang Perlu Diwaspadai',
      kategori: 'Artikel',
      subKategori: ['Stunting', 'Wasting'],
      tanggal: '26 Agustus 2026',
      assetImagePath: 'assets/images/artikel_wasting.jpg',
      penulis: 'Pego',
      deskripsi:
          'Wasting merupakan kondisi ketika berat badan anak menurun drastis hingga berada di bawah rentang normal untuk tinggi badannya. Kondisi ini menunjukkan adanya penurunan berat badan secara akut dan parah yang memerlukan penanganan segera.',
      pengertian:
          'Wasting (gizi kurang akut) sering kali dipicu oleh asupan makanan yang sangat kurang dalam periode singkat, penyakit infeksi seperti diare berat, atau kombinasi keduanya. Anak dengan wasting memiliki risiko morbiditas yang meningkat bila tidak segera ditangani secara medis dan pemenuhan nutrisi adekuat.',
      isiLengkap: '',
    ),
    ArtikelModel(
      id: 'artikel_3',
      judul: 'Keluarga Bebas Stunting',
      kategori: 'Artikel',
      subKategori: ['Stunting'],
      tanggal: '26 Agustus 2026',
      assetImagePath: 'assets/images/artikel_keluarga_bebas_stunting.jpg',
      penulis: 'Pego',
      deskripsi:
          'Mewujudkan keluarga bebas stunting dimulai dari pemenuhan gizi seimbang sejak masa kehamilan hingga anak berusia dua tahun, serta didukung oleh sanitasi lingkungan yang higienis.',
      pengertian:
          'Program Keluarga Bebas Stunting berfokus pada intervensi gizi spesifik dan sensitif, termasuk pemantauan rutin tumbuh kembang balita di Posyandu/Fasyankes, edukasi MPASI bergizi, dan pola asuh keluarga yang responsif terhadap kesehatan anak.',
      isiLengkap: '',
    ),
  ];
}
