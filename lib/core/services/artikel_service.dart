import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/artikel_model.dart';
import '../../models/staff_account_model.dart';
import 'staff_auth_service.dart';
import 'superadmin_notification_service.dart';

/// Service untuk mengelola data Artikel Kesehatan di Cloud Firestore
/// (collection `artikel_kesehatan`).
///
/// Dipakai oleh:
/// - Sisi Pengguna/Dokter: `ArtikelKesehatanPage`, `DetailArtikelPage` (baca saja)
/// - Sisi PMIK/Superadmin: tambah, edit, dan hapus artikel
///
/// Cara kerja:
/// 1. Satu listener `snapshots()` ke Firestore menyimpan hasilnya di memori.
///    Pencarian dilakukan di memori, jadi mengetik di kolom cari tidak menambah
///    jumlah baca Firestore.
/// 2. Perubahan dari perangkat lain langsung masuk lewat listener dan tercermin
///    di [articlesNotifier].
/// 3. Jika collection masih kosong, 3 artikel default di
///    [ArtikelModel.seedArticles] diisikan otomatis.
class ArtikelService {
  static final ArtikelService _instance = ArtikelService._internal();
  factory ArtikelService() => _instance;
  ArtikelService._internal();

  static const String _collectionName = 'artikel_kesehatan';

  CollectionReference<Map<String, dynamic>>? get _col {
    try {
      return FirebaseFirestore.instance.collection(_collectionName);
    } catch (_) {
      return null;
    }
  }

  final ValueNotifier<List<ArtikelModel>> _articlesNotifier =
      ValueNotifier<List<ArtikelModel>>([]);

  /// Notifier untuk mendengarkan perubahan daftar artikel secara real-time.
  ValueListenable<List<ArtikelModel>> get articlesNotifier => _articlesNotifier;

  /// Daftar artikel saat ini di memori (unmodifiable).
  List<ArtikelModel> get currentArticles =>
      List<ArtikelModel>.unmodifiable(_articlesNotifier.value);

  /// Mengurutkan daftar artikel dari yang paling baru berdasarkan `createdAt`
  /// (fallback ke perbandingan `id` jika `createdAt` belum tersedia).
  static List<ArtikelModel> sortLatest(List<ArtikelModel> articles) {
    final sorted = List<ArtikelModel>.from(articles);
    sorted.sort((a, b) {
      final ta = a.createdAt;
      final tb = b.createdAt;
      if (ta != null && tb != null) {
        final cmp = tb.compareTo(ta);
        if (cmp != 0) return cmp;
      } else if (tb != null) {
        return 1;
      } else if (ta != null) {
        return -1;
      }
      return (b.id ?? '').compareTo(a.id ?? '');
    });
    return sorted;
  }

  /// Testing helper untuk menyetel data artikel tanpa Firebase
  void setArticlesForTesting(List<ArtikelModel> articles) {
    _articlesNotifier.value = List.of(articles);
  }

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  Completer<void>? _ready;
  bool _isFullListening = false;

  // ---------------------------------------------------------------------------
  // LISTENER & SEED
  // ---------------------------------------------------------------------------

  /// Memastikan listener aktif dan data pertama sudah diterima.
  /// Jika [limit] diisi dan listener penuh belum aktif, hanya berlangganan
  /// [limit] dokumen terbaru agar halaman Beranda tidak mengunduh seluruh koleksi.
  Future<void> _ensureListening({int? limit}) {
    if (_col == null) {
      if (_articlesNotifier.value.isEmpty) {
        _articlesNotifier.value = List.of(ArtikelModel.seedArticles);
      }
      return Future.value();
    }

    final existing = _ready;
    if (existing != null && (_isFullListening || limit != null)) {
      return existing.isCompleted ? Future.value() : existing.future;
    }

    // Upgrade dari listener terbatas ke listener penuh saat daftar lengkap dibuka.
    _subscription?.cancel();
    _subscription = null;
    _isFullListening = limit == null;

    final completer = Completer<void>();
    _ready = completer;

    () async {
      try {
        final col = _col;
        if (col == null) {
          if (_articlesNotifier.value.isEmpty) {
            _articlesNotifier.value = List.of(ArtikelModel.seedArticles);
          }
          if (!completer.isCompleted) completer.complete();
          return;
        }

        await _seedIfEmpty();

        final Query<Map<String, dynamic>> query = limit != null
            ? col.orderBy('createdAt', descending: true).limit(limit)
            : col;

        _subscription = query.snapshots().listen(
          (snap) {
            // Dokumen yang timestamp-nya belum terisi dianggap paling baru.
            final now = DateTime.now();
            final docs = snap.docs.toList()
              ..sort((a, b) {
                final ta =
                    (a.data()['createdAt'] as Timestamp?)?.toDate() ?? now;
                final tb =
                    (b.data()['createdAt'] as Timestamp?)?.toDate() ?? now;
                return ta.compareTo(tb);
              });
            _articlesNotifier.value =
                docs.map(ArtikelModel.fromFirestore).toList();
            if (!completer.isCompleted) completer.complete();
          },
          onError: (Object e) {
            debugPrint('Listener artikel_kesehatan error: $e');
            if (!completer.isCompleted) completer.completeError(e);
            // Reset supaya pemanggilan berikutnya mencoba ulang.
            _subscription?.cancel();
            _subscription = null;
            _ready = null;
            _isFullListening = false;
          },
        );
      } catch (e) {
        debugPrint('Init artikel_kesehatan error: $e');
        if (_articlesNotifier.value.isEmpty) {
          _articlesNotifier.value = List.of(ArtikelModel.seedArticles);
        }
        if (!completer.isCompleted) completer.complete();
      }
    }();

    return completer.future;
  }

  /// Isi artikel default jika collection masih kosong.
  /// ID dokumen dibuat tetap (artikel_1 ... artikel_3) sehingga aman jika
  /// dijalankan dua perangkat bersamaan (tidak menghasilkan duplikat).
  Future<void> _seedIfEmpty() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('artikel_kesehatan_seeded') == true) return;

      final col = _col;
      if (col == null) return;
      final check = await col.limit(1).get();
      if (check.docs.isNotEmpty) {
        await prefs.setBool('artikel_kesehatan_seeded', true);
        return;
      }

      final batch = FirebaseFirestore.instance.batch();
      _addSeedToBatch(batch);
      await batch.commit();
      await prefs.setBool('artikel_kesehatan_seeded', true);
    } catch (e) {
      // Jangan menggagalkan pemuatan daftar hanya karena seed gagal.
      debugPrint('Seed artikel_kesehatan dilewati: $e');
    }
  }

  void _addSeedToBatch(WriteBatch batch) {
    final col = _col;
    if (col == null) return;
    // createdAt dibuat berurutan agar urutan artikel 1..3 tetap terjaga.
    final base = DateTime(2026, 8, 26);
    var i = 0;
    for (final artikel in ArtikelModel.seedArticles) {
      final stamp = Timestamp.fromDate(base.add(Duration(minutes: i++)));
      batch.set(col.doc(artikel.id), {
        ...artikel.toFirestore(),
        'createdAt': stamp,
        'updatedAt': stamp,
      });
    }
  }

  // ---------------------------------------------------------------------------
  // PUBLIC API
  // ---------------------------------------------------------------------------

  /// Memuat hanya [limit] artikel terbaru (ideal untuk halaman Beranda).
  Future<List<ArtikelModel>> getLatestArticles({int limit = 8}) async {
    await _ensureListening(limit: limit);
    return sortLatest(_articlesNotifier.value).take(limit).toList();
  }

  /// Memuat seluruh artikel (opsional difilter judul).
  /// Tanda tangan fungsi sama dengan versi SQLite sebelumnya.
  Future<List<ArtikelModel>> getAllArticles({String? searchQuery}) async {
    await _ensureListening();
    final query = searchQuery?.trim() ?? '';
    if (query.isEmpty) return List<ArtikelModel>.of(_articlesNotifier.value);
    return filterArticles(query);
  }

  /// Mengambil satu artikel berdasarkan ID dokumen.
  Future<ArtikelModel?> getArticleById(String id) async {
    final col = _col;
    if (col == null) {
      return _articlesNotifier.value.cast<ArtikelModel?>().firstWhere(
            (art) => art?.id == id,
            orElse: () => null,
          );
    }
    final doc = await col.doc(id).get();
    return doc.exists ? ArtikelModel.fromFirestore(doc) : null;
  }

  /// Filter lokal cepat untuk live searching judul.
  List<ArtikelModel> filterArticles(String query) {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return currentArticles;
    return currentArticles
        .where((art) => art.judul.toLowerCase().contains(cleanQuery))
        .toList();
  }

  CollectionReference<Map<String, dynamic>> get _colNonNull {
    final col = _col;
    if (col == null) throw StateError('Firebase Firestore tidak tersedia.');
    return col;
  }

  // ---------------------------------------------------------------------------
  // MANAJEMEN DATA OLEH PMIK (ADMIN & SUPERADMIN)
  // ---------------------------------------------------------------------------

  void _checkWritePermission() {
    final staff = StaffAuthService().currentStaff;
    if (staff != null && staff.role == StaffRole.dokter) {
      if (!staff.hasPermission('edit_artikel_kesehatan')) {
        throw StateError(
          '403 Forbidden: Role Dokter memerlukan izin edit_artikel_kesehatan untuk mengelola Artikel Kesehatan',
        );
      }
    }
  }

  /// Tambah artikel baru. Mengembalikan ID dokumen.
  Future<String> tambahArtikel(ArtikelModel artikel) async {
    _checkWritePermission();
    final Map<String, dynamic> data = {
      ...artikel.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    String docId;
    if (artikel.id != null && artikel.id!.isNotEmpty) {
      await _colNonNull.doc(artikel.id).set(data);
      docId = artikel.id!;
    } else {
      final ref = await _colNonNull.add(data);
      docId = ref.id;
    }
    await SuperadminNotificationService().notifyArtikelTambah(artikel.judul);
    return docId;
  }

  /// Perbarui artikel yang ada. Mengembalikan 1 jika berhasil,
  /// 0 jika artikel tidak punya ID.
  Future<int> updateArtikel(ArtikelModel artikel) async {
    _checkWritePermission();
    final id = artikel.id;
    if (id == null || id.isEmpty) return 0;
    await _colNonNull.doc(id).update({
      ...artikel.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await SuperadminNotificationService().notifyArtikelUbah(artikel.judul);
    return 1;
  }

  /// Hapus artikel. Mengembalikan 1 jika berhasil.
  Future<int> hapusArtikel(String id, {String judul = 'Artikel'}) async {
    _checkWritePermission();
    await _colNonNull.doc(id).delete();
    await SuperadminNotificationService().notifyArtikelHapus(judul);
    return 1;
  }

  /// Kosongkan seluruh artikel (untuk menguji tampilan kosong).
  /// Hati-hati: ini menghapus data di Firestore untuk semua pengguna.
  Future<void> clearAllArticles() async {
    _checkWritePermission();
    final existing = await _colNonNull.get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  /// Hapus semua artikel lalu isi ulang dengan 3 artikel default.
  Future<void> resetToDefault() async {
    _checkWritePermission();
    final existing = await _colNonNull.get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    _addSeedToBatch(batch);
    await batch.commit();
  }

  /// Hentikan listener (misalnya saat logout).
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    _ready = null;
    _isFullListening = false;
  }
}
