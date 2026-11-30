import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user_model.dart';
import 'child_service.dart';
import 'session_service.dart';
import 'staff_auth_service.dart';
import 'storage_service.dart';

/// Hasil dari proses daftar/masuk pengguna dengan email & password.
class UserAuthResult {
  final bool isSuccess;
  final String? errorMessage;

  const UserAuthResult._({required this.isSuccess, this.errorMessage});

  factory UserAuthResult.success() => const UserAuthResult._(isSuccess: true);

  factory UserAuthResult.failure(String message) =>
      UserAuthResult._(isSuccess: false, errorMessage: message);
}

/// Service singleton untuk mengelola data & autentikasi pengguna masyarakat
/// (bukan staff) melalui Firestore, collection 'users'.
///
/// Menggunakan [ValueNotifier] agar perubahan data pengguna (nama, username, foto profil, dll.)
/// dapat didengar secara reaktif oleh widget UI secara dinamis real-time.
class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  static const String _collection = 'users';
  static const String _prefKeyUserId = 'current_user_id';

  FirebaseFirestore? get _db {
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  /// State pengguna aktif. Default: state tamu (belum login).
  final ValueNotifier<UserModel> currentUserNotifier = ValueNotifier<UserModel>(
    const UserModel(id: '', name: 'Tamu', email: ''),
  );

  /// Subscription listener dokumen user di Firestore
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSubscription;

  /// Mengambil data pengguna aktif saat ini
  UserModel get currentUser => currentUserNotifier.value;

  /// Apakah ada pengguna yang sedang login (bukan tamu)
  bool get isLoggedIn => currentUserNotifier.value.id.isNotEmpty;

  String _hashPassword(String rawPassword) {
    final bytes = utf8.encode(rawPassword);
    return sha256.convert(bytes).toString();
  }

  // ---------------------------------------------------------------------
  // INISIALISASI & PERSISTENSI SESI
  // ---------------------------------------------------------------------

  /// Inisialisasi sesi pengguna saat aplikasi dibuka:
  /// 1. Cek validitas sesi 30 hari via [SessionService].
  /// 2. Jika valid, muat data pengguna dari Firestore dan mulai listener real-time.
  /// 3. Jika sudah kadaluarsa (>= 30 hari) atau belum ada sesi, pastikan state tamu.
  Future<void> init() async {
    try {
      final hasValid = await SessionService().hasValidPenggunaSession();
      if (!hasValid) {
        currentUserNotifier.value = const UserModel(
          id: '',
          name: 'Tamu',
          email: '',
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final savedUserId =
          prefs.getString(_prefKeyUserId) ??
          prefs.getString('pediagrow_session_user_id');

      final db = _db;
      if (db == null || savedUserId == null || savedUserId.isEmpty) return;

      final doc = await db.collection(_collection).doc(savedUserId).get();
      if (doc.exists && doc.data() != null) {
        final user = UserModel.fromMap({...doc.data()!, 'id': doc.id});
        currentUserNotifier.value = user;
        _startListeningToUser(savedUserId);
        await ChildService().loadChildrenForCurrentUser();
      }
    } catch (e) {
      debugPrint('[UserService] init error: $e');
    }
  }

  /// Mulai mendengarkan pembaruan data pengguna di Firestore secara real-time
  void _startListeningToUser(String userId) {
    _userSubscription?.cancel();
    if (userId.isEmpty) return;

    final db = _db;
    if (db == null) return;

    try {
      _userSubscription = db
          .collection(_collection)
          .doc(userId)
          .snapshots()
          .listen(
            (snapshot) {
              if (snapshot.exists && snapshot.data() != null) {
                final updated = UserModel.fromMap({
                  ...snapshot.data()!,
                  'id': snapshot.id,
                });
                currentUserNotifier.value = updated;
              }
            },
            onError: (error) {
              debugPrint('[UserService] listen error: $error');
            },
          );
    } catch (e) {
      debugPrint('[UserService] start listening error: $e');
    }
  }

  Future<void> _saveSession(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyUserId, userId);
      await SessionService().savePenggunaSession(userId: userId);
    } catch (e) {
      debugPrint('[UserService] saveSession error: $e');
    }
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKeyUserId);
      await SessionService().clearSession();
    } catch (e) {
      debugPrint('[UserService] clearSession error: $e');
    }
  }

  // ---------------------------------------------------------------------
  // DAFTAR & MASUK DENGAN EMAIL / USERNAME / PASSWORD
  // ---------------------------------------------------------------------

  /// Mendaftarkan pengguna baru dengan nama/username, email, dan password.
  /// Menolak jika email sudah terdaftar sebelumnya.
  Future<UserAuthResult> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? username,
  }) async {
    try {
      final db = _db;
      if (db == null) {
        return UserAuthResult.failure('Koneksi database tidak tersedia.');
      }

      final normalizedEmail = email.trim().toLowerCase();

      // Email staf tidak boleh dipakai mendaftar sebagai pengguna biasa
      if (await StaffAuthService().isStaffEmail(normalizedEmail)) {
        return UserAuthResult.failure(
          'Email ini sudah terdaftar. Silakan masuk.',
        );
      }

      final existing = await db
          .collection(_collection)
          .where('email', isEqualTo: normalizedEmail)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        return UserAuthResult.failure(
          'Email ini sudah terdaftar. Silakan masuk.',
        );
      }

      final cleanName = name.trim();
      final cleanUsername = (username?.trim().isNotEmpty == true)
          ? username!.trim()
          : cleanName;

      final newUser = UserModel(
        id: '', // diisi otomatis oleh Firestore
        name: cleanName,
        username: cleanUsername,
        email: normalizedEmail,
        passwordHash: _hashPassword(password),
      );

      final docRef = await db.collection(_collection).add({
        ...newUser.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Akun baru langsung login agar pengguna dapat langsung melengkapi profil ibu
      final createdUser = newUser.copyWith(id: docRef.id);
      currentUserNotifier.value = createdUser;
      await _saveSession(docRef.id);
      _startListeningToUser(docRef.id);

      return UserAuthResult.success();
    } catch (e) {
      debugPrint('[UserService] registerWithEmail error: $e');
      return UserAuthResult.failure('Gagal mendaftar: $e');
    }
  }

  /// Login pengguna dengan email atau username & password.
  Future<UserAuthResult> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final db = _db;
      if (db == null) {
        return UserAuthResult.failure('Koneksi database tidak tersedia.');
      }

      final input = email.trim();
      final normalizedEmail = input.toLowerCase();

      // 1. Coba cari berdasarkan email
      var query = await db
          .collection(_collection)
          .where('email', isEqualTo: normalizedEmail)
          .limit(1)
          .get();

      // 2. Jika tidak ditemukan, coba cari berdasarkan username
      if (query.docs.isEmpty) {
        query = await db
            .collection(_collection)
            .where('username', isEqualTo: input)
            .limit(1)
            .get();
      }

      // 3. Jika masih kosong, coba cari berdasarkan field name
      if (query.docs.isEmpty) {
        query = await db
            .collection(_collection)
            .where('name', isEqualTo: input)
            .limit(1)
            .get();
      }

      if (query.docs.isEmpty) {
        return UserAuthResult.failure(
          'Akun belum terdaftar. Silakan daftar dulu.',
        );
      }

      final doc = query.docs.first;
      final user = UserModel.fromMap({...doc.data(), 'id': doc.id});

      final inputHash = _hashPassword(password);
      if (inputHash != user.passwordHash) {
        return UserAuthResult.failure('Password salah.');
      }

      currentUserNotifier.value = user;
      await _saveSession(doc.id);
      _startListeningToUser(doc.id);

      return UserAuthResult.success();
    } catch (e) {
      debugPrint('[UserService] loginWithEmail error: $e');
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('permission-denied') ||
          errorStr.contains('permission denied') ||
          errorStr.contains('caller does not have permission')) {
        return UserAuthResult.failure(
          'Akses ditolak. Firestore Security Rules perlu diperbarui.\n'
          'Hubungi administrator aplikasi.',
        );
      }
      if (errorStr.contains('unavailable') || errorStr.contains('network')) {
        return UserAuthResult.failure(
          'Gagal terhubung ke server. Periksa koneksi internet Anda.',
        );
      }
      return UserAuthResult.failure('Gagal masuk: $e');
    }
  }

  // ---------------------------------------------------------------------
  // MASUK DENGAN GOOGLE
  // ---------------------------------------------------------------------

  /// Dipanggil setelah GoogleAuthService berhasil sign-in.
  /// Jika email belum pernah dipakai, otomatis buat akun baru di Firestore.
  /// Jika sudah ada, langsung masuk dengan data yang tersimpan.
  Future<void> loginWithGoogle(GoogleSignInAccount account) async {
    try {
      final db = _db;
      if (db == null) return;

      final normalizedEmail = account.email.trim().toLowerCase();

      final query = await db
          .collection(_collection)
          .where('email', isEqualTo: normalizedEmail)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        final displayName = (account.displayName != null &&
                account.displayName!.trim().isNotEmpty)
            ? account.displayName!.trim()
            : normalizedEmail.split('@').first;
        final newUser = UserModel(
          id: '',
          name: displayName,
          username: displayName,
          email: normalizedEmail,
          avatarPath: account.photoUrl,
        );
        final docRef = await db.collection(_collection).add({
          ...newUser.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        final savedUser = newUser.copyWith(id: docRef.id);
        currentUserNotifier.value = savedUser;
        await _saveSession(docRef.id);
        _startListeningToUser(docRef.id);
      } else {
        final doc = query.docs.first;
        var user = UserModel.fromMap({...doc.data(), 'id': doc.id});
        // Perbarui nama dari Google jika sebelumnya kosong
        final googleName = (account.displayName != null &&
                account.displayName!.trim().isNotEmpty)
            ? account.displayName!.trim()
            : null;
        if (googleName != null &&
            (user.name.trim().isEmpty ||
                user.name.trim().toLowerCase() == 'tamu')) {
          user = user.copyWith(name: googleName, username: googleName);
          await db
              .collection(_collection)
              .doc(doc.id)
              .update({'name': googleName, 'username': googleName});
        }
        // Update avatar jika tersedia dari Google
        if (account.photoUrl != null &&
            account.photoUrl!.isNotEmpty &&
            (user.avatarPath == null || user.avatarPath!.isEmpty)) {
          user = user.copyWith(avatarPath: account.photoUrl);
          await db
              .collection(_collection)
              .doc(doc.id)
              .update({'avatarPath': account.photoUrl});
        }
        currentUserNotifier.value = user;
        await _saveSession(doc.id);
        _startListeningToUser(doc.id);
      }
    } catch (e) {
      debugPrint('[UserService] loginWithGoogle error: $e');
    }
  }

  // ---------------------------------------------------------------------
  // PROFIL
  // ---------------------------------------------------------------------

  /// Memperbarui foto profil pengguna:
  /// upload ke Firebase Storage jika path lokal, lalu simpan URL ke Firestore.
  Future<void> updateAvatar(String? path) async {
    if (path == null || path.isEmpty) {
      currentUserNotifier.value = currentUserNotifier.value.copyWith(
        avatarPath: path,
      );
      await _syncCurrentUserToFirestore();
      return;
    }
    try {
      final url = await StorageService.uploadIfLocal(
        path,
        folder: StorageService.profilIbu,
        fileName: currentUserNotifier.value.id,
      );
      currentUserNotifier.value = currentUserNotifier.value.copyWith(
        avatarPath: url,
      );
    } catch (_) {
      // Gagal upload: simpan path lokal sebagai fallback sementara
      currentUserNotifier.value = currentUserNotifier.value.copyWith(
        avatarPath: path,
      );
    }
    await _syncCurrentUserToFirestore();
  }

  /// Memperbarui nama lengkap pengguna (lokal + Firestore)
  Future<void> updateName(String newName) async {
    currentUserNotifier.value = currentUserNotifier.value.copyWith(
      name: newName,
    );
    await _syncCurrentUserToFirestore();
  }

  /// Memperbarui username pengguna (lokal + Firestore)
  Future<void> updateUsername(String newUsername) async {
    currentUserNotifier.value = currentUserNotifier.value.copyWith(
      username: newUsername,
    );
    await _syncCurrentUserToFirestore();
  }

  /// Memperbarui profil pengguna secara lengkap (lokal + Firestore)
  Future<void> updateProfile({
    String? name,
    String? username,
    String? email,
    String? phone,
    String? gender,
    String? birthDate,
    String? province,
    String? city,
    String? district,
    String? subDistrict,
    String? noKk,
    String? nik,
  }) async {
    currentUserNotifier.value = currentUserNotifier.value.copyWith(
      name: name,
      username: username,
      email: email,
      phone: phone,
      gender: gender,
      birthDate: birthDate,
      province: province,
      city: city,
      district: district,
      subDistrict: subDistrict,
      noKk: noKk,
      nik: nik,
    );
    await _syncCurrentUserToFirestore();
  }

  /// Memperbarui Nomor Kartu Keluarga (KK) pengguna (lokal + Firestore)
  Future<void> updateNoKk(String noKk) async {
    currentUserNotifier.value = currentUserNotifier.value.copyWith(
      noKk: noKk.trim(),
    );
    await _syncCurrentUserToFirestore();
  }

  // ---------------------------------------------------------------------
  // UBAH KATA SANDI
  // ---------------------------------------------------------------------

  /// Mengubah kata sandi pengguna biasa (ibu/pengguna).
  /// Memvalidasi kesesuaian oldPassword dengan kata sandi saat ini di Firestore.
  Future<UserAuthResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final user = currentUserNotifier.value;
      if (user.id.isEmpty) {
        return UserAuthResult.failure('Sesi pengguna tidak valid.');
      }
      final db = _db;
      if (db == null) {
        return UserAuthResult.failure('Koneksi database tidak tersedia.');
      }

      final docSnap = await db.collection(_collection).doc(user.id).get();
      if (!docSnap.exists) {
        return UserAuthResult.failure('Akun pengguna tidak ditemukan.');
      }

      final data = docSnap.data() ?? {};
      final currentHash =
          data['passwordHash'] ?? data['password'] ?? user.passwordHash;

      // Jika akun sudah memiliki kata sandi, verifikasi kata sandi lama
      if (currentHash != null && currentHash.toString().isNotEmpty) {
        final oldHash = _hashPassword(oldPassword.trim());
        if (oldHash != currentHash.toString()) {
          return UserAuthResult.failure('Kata sandi saat ini tidak sesuai.');
        }
      }

      final newHash = _hashPassword(newPassword.trim());
      await db.collection(_collection).doc(user.id).update({
        'passwordHash': newHash,
      });

      currentUserNotifier.value = user.copyWith(passwordHash: newHash);
      return UserAuthResult.success();
    } catch (e) {
      debugPrint('[UserService] changePassword error: $e');
      return UserAuthResult.failure('Gagal mengubah kata sandi: $e');
    }
  }

  /// Menyimpan perubahan data pengguna yang sedang login ke Firestore.
  Future<void> _syncCurrentUserToFirestore() async {
    final user = currentUserNotifier.value;
    if (user.id.isEmpty) return;
    try {
      final db = _db;
      if (db == null) return;
      await db.collection(_collection).doc(user.id).update(user.toMap());
    } catch (e) {
      debugPrint('[UserService] sync error: $e');
    }
  }

  /// Mengatur ulang sesi pengguna (logout)
  void logout() {
    _userSubscription?.cancel();
    _userSubscription = null;
    _clearSession();
    ChildService().clear();
    currentUserNotifier.value = const UserModel(
      id: '',
      name: 'Tamu',
      email: '',
    );
  }
}
