import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../models/resume_medis_model.dart';
import 'riwayat_konsultasi_admin_model.dart';

/// Service untuk memuat dan menyinkronkan data Riwayat Konsultasi secara Real-Time
/// dari database Firebase Firestore untuk PMIK Superadmin dan Dokter.
///
/// Sumber data yang digabungkan secara real-time:
/// 1. Collection 'resume_medis'      — sumber UTAMA (konsultasi yang sudah selesai)
/// 2. Collection 'consultation_booking' — sumber pendukung (booking berstatus 'Selesai')
/// 3. Collection 'riwayat_konsultasi'   — sumber legacy jika ada
/// 4. Collection 'children'             — untuk data anak (jenis kelamin, tanggal lahir)
///
/// CATATAN: BookingService otomatis menghapus booking dari 'consultation_booking'
/// setelah expired, sehingga 'resume_medis' adalah sumber utama riwayat yang sudah selesai.
class RiwayatKonsultasiAdminService {
  static final RiwayatKonsultasiAdminService _instance =
      RiwayatKonsultasiAdminService._internal();
  factory RiwayatKonsultasiAdminService() => _instance;
  RiwayatKonsultasiAdminService._internal();

  /// Cache riwayat konsultasi terakhir di memori agar perpindahan halaman/tab
  /// dapat langsung menampilkan data seketika (0 ms) tanpa kedipan (flash of empty state).
  List<RiwayatKonsultasiAdminItem>? _cachedRiwayat;
  List<RiwayatKonsultasiAdminItem>? get cachedRiwayat => _cachedRiwayat;

  FirebaseFirestore? get _db {
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  /// Stream daftar riwayat konsultasi lengkap secara real-time.
  /// Menggabungkan data dari resume_medis, consultation_booking, dan riwayat_konsultasi.
  Stream<List<RiwayatKonsultasiAdminItem>> streamRiwayatKonsultasi() {
    final db = _db;
    if (db == null) {
      return Stream.value([]);
    }

    final controller =
        StreamController<List<RiwayatKonsultasiAdminItem>>.broadcast();

    // Cache lokal untuk menggabungkan stream dari beberapa collections
    Map<String, Map<String, dynamic>> childrenMap = {};
    List<ResumeMedisModel> resumeModels = [];
    List<Map<String, dynamic>> bookingDocs = [];
    List<Map<String, dynamic>> riwayatDocs = [];
    bool hasLoadedResumes = false;
    bool hasLoadedBookings = false;

    StreamSubscription? subChildren;
    StreamSubscription? subResumes;
    StreamSubscription? subBookings;
    StreamSubscription? subRiwayat;

    void emitCombined() {
      if (controller.isClosed) return;
      // Jangan emit data sebelum kedua sumber data riwayat utama (resume_medis dan booking) menyelesaikan snapshot pertamanya
      if (!hasLoadedResumes || !hasLoadedBookings) return;

      try {
        final List<RiwayatKonsultasiAdminItem> items = [];
        final Set<String> processedKeys = {};

        // ──────────────────────────────────────────────────────────────────────
        // SUMBER 1 (UTAMA): resume_medis — parsing via ResumeMedisModel.fromFirestore
        // agar field mapping 100% konsisten dengan yang ditulis oleh BuatResumeMedisDokterPage.
        // ──────────────────────────────────────────────────────────────────────
        for (final r in resumeModels) {
          // Normalisasi status: hanya tampilkan yang selesai
          final rawStatus = r.status.toLowerCase();
          if (rawStatus.contains('jadwal') ||
              rawStatus.contains('terjadwal') ||
              rawStatus.contains('booking') ||
              rawStatus.contains('dibatalkan') ||
              rawStatus.contains('cancel')) {
            continue;
          }

          final parsedDate = parseAnyDate(r.consultationDate);
          final formattedDate = parsedDate != null
              ? formatIndonesianDate(parsedDate)
              : r.consultationDate;

          // Coba ambil data anak dari childrenMap untuk gender & birth_date
          final childData = (r.childId.isNotEmpty ? childrenMap[r.childId] : null) ??
              childrenMap[r.childName.toLowerCase().trim()];
          final String gender = childData?['gender']?.toString() ?? 'Perempuan';
          final DateTime? birthDate = parseAnyDate(
            childData?['birth_date'] ?? childData?['tanggal_lahir'],
          );
          final String? photoUrl = childData?['photo_url']?.toString() ??
              childData?['photoUrl']?.toString() ??
              childData?['avatar']?.toString() ??
              childData?['avatarPath']?.toString() ??
              childData?['foto']?.toString() ??
              childData?['foto_url']?.toString();

          final itemKey =
              '${r.childName.toLowerCase().trim()}_${r.doctorName.toLowerCase().trim()}_$formattedDate';
          if (!processedKeys.contains(itemKey)) {
            processedKeys.add(itemKey);
            items.add(
              RiwayatKonsultasiAdminItem(
                id: r.id.isNotEmpty ? r.id : 'resume_${items.length}',
                childId: r.childId,
                childName: r.childName,
                childGender: gender,
                childBirthDate: birthDate,
                childAge: r.childAgeAtConsultation.isNotEmpty
                    ? r.childAgeAtConsultation
                    : null,
                doctorId: r.doctorId,
                doctorName: r.doctorName,
                consultationDate: parsedDate,
                formattedDate: formattedDate,
                status: 'Selesai',
                complaint: r.complaint.isNotEmpty ? r.complaint : r.complaintShort,
                summary: r.summary,
                resumeMedisId: r.id,
                sessionId: r.sessionId,
                createdAt: r.createdAt,
                childPhotoUrl: photoUrl,
              ),
            );
          }
        }

        // ──────────────────────────────────────────────────────────────────────
        // SUMBER 2: consultation_booking — booking yang masih berstatus 'Selesai'
        // (sebelum dihapus otomatis oleh BookingService)
        // ──────────────────────────────────────────────────────────────────────
        for (final b in bookingDocs) {
          final rawStatus = b['status']?.toString() ?? '';
          if (!rawStatus.toLowerCase().contains('selesai') &&
              !rawStatus.toLowerCase().contains('completed')) {
            continue;
          }

          final id = b['id']?.toString() ?? '';
          final childMap = b['child'] is Map ? b['child'] as Map : {};
          final doctorMap = b['doctor'] is Map ? b['doctor'] as Map : {};

          final childName =
              (childMap['name'] ?? b['child_name'] ?? 'Anak').toString();
          final childId =
              (childMap['id'] ?? b['child_id'] ?? '').toString();
          final doctorId =
              (doctorMap['id'] ?? b['doctor_id'] ?? '').toString();
          final doctorName = (doctorMap['name'] ??
                  b['doctor_name'] ??
                  'Dokter Spesialis Anak')
              .toString();

          final rawDate = b['scheduledDate'] ??
              b['scheduled_date'] ??
              b['bookingDate'] ??
              b['createdAt'];
          final parsedDate = parseAnyDate(rawDate);
          final formattedDate = parsedDate != null
              ? formatIndonesianDate(parsedDate)
              : '';

          final childData = childrenMap[childId] ??
              childrenMap[childName.toLowerCase().trim()];
          String gender = childData?['gender'] ??
              childMap['gender'] ??
              b['child_gender'] ??
              'Perempuan';
          DateTime? birthDate = parseAnyDate(
            childData?['birth_date'] ??
                childData?['tanggal_lahir'] ??
                childMap['birthDate'],
          );

          final complaint =
              (b['complaint'] ?? b['keluhan'] ?? '').toString();

          final itemKey =
              '${childName.toLowerCase().trim()}_${doctorName.toLowerCase().trim()}_$formattedDate';
          if (!processedKeys.contains(itemKey)) {
            processedKeys.add(itemKey);
            items.add(
              RiwayatKonsultasiAdminItem(
                id: id.isNotEmpty ? id : 'book_${items.length}',
                childId: childId,
                childName: childName,
                childGender: gender,
                childBirthDate: birthDate,
                doctorId: doctorId,
                doctorName: doctorName,
                consultationDate: parsedDate,
                formattedDate: formattedDate,
                status: 'Selesai',
                complaint: complaint,
                sessionId: b['sessionId']?.toString(),
                createdAt: parseAnyDate(b['createdAt']),
              ),
            );
          }
        }

        // ──────────────────────────────────────────────────────────────────────
        // SUMBER 3 (LEGACY): riwayat_konsultasi
        // ──────────────────────────────────────────────────────────────────────
        for (final data in riwayatDocs) {
          final rawStatus =
              data['status']?.toString().toLowerCase() ?? 'selesai';
          if (rawStatus.contains('jadwal') ||
              rawStatus.contains('terjadwal') ||
              rawStatus.contains('booking')) {
            continue;
          }

          final id = data['id']?.toString() ?? '';
          final childName =
              data['child_name'] ?? data['child']?['name'] ?? 'Anak';
          final childId = data['child_id']?.toString() ??
              data['child']?['id']?.toString() ??
              '';
          final doctorId = data['doctor_id']?.toString() ??
              data['doctor']?['id']?.toString() ??
              '';
          final doctorName =
              data['doctor_name'] ?? data['doctor']?['name'] ?? 'Dokter';
          final rawDate = data['consultation_date'] ??
              data['tanggal_konsultasi'] ??
              data['created_at'];
          final parsedDate = parseAnyDate(rawDate);
          final formattedDate = data['formatted_date'] ??
              (parsedDate != null ? formatIndonesianDate(parsedDate) : '');

          final childData = childrenMap[childId] ??
              childrenMap[childName.toString().toLowerCase().trim()];
          String gender =
              childData?['gender'] ?? data['child_gender'] ?? 'Perempuan';
          DateTime? birthDate = parseAnyDate(
            childData?['birth_date'] ??
                childData?['tanggal_lahir'] ??
                data['birth_date'],
          );

          final complaint =
              (data['complaint'] ?? data['keluhan'] ?? '').toString();
          final summary = (data['summary'] ?? data['ringkasan'] ?? '').toString();

          final itemKey =
              '${childName.toString().toLowerCase().trim()}_${doctorName.toString().toLowerCase().trim()}_$formattedDate';
          if (!processedKeys.contains(itemKey)) {
            processedKeys.add(itemKey);
            items.add(
              RiwayatKonsultasiAdminItem(
                id: id.isNotEmpty ? id : 'riwayat_${items.length}',
                childId: childId,
                childName: childName.toString(),
                childGender: gender,
                childBirthDate: birthDate,
                childAge: data['child_age']?.toString(),
                doctorId: doctorId,
                doctorName: doctorName.toString(),
                consultationDate: parsedDate,
                formattedDate: formattedDate,
                status: 'Selesai',
                complaint: complaint,
                summary: summary,
                resumeMedisId: data['resume_medis_id']?.toString(),
                createdAt: parseAnyDate(data['created_at']),
              ),
            );
          }
        }

        // Urutkan terbaru di atas
        items.sort((a, b) {
          final aDate = a.consultationDate ?? a.createdAt ?? DateTime(2000);
          final bDate = b.consultationDate ?? b.createdAt ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });

        _cachedRiwayat = items;
        controller.add(items);
      } catch (e) {
        debugPrint('[RiwayatKonsultasiAdminService] emitCombined error: $e');
        if (hasLoadedResumes || _cachedRiwayat != null) {
          controller.add(_cachedRiwayat ?? []);
        }
      }
    }

    // ─── Listeners ke Firestore Collections ───
    try {
      // 1. Data Anak dari Firestore
      subChildren = db.collection('children').snapshots().listen((snap) {
        childrenMap.clear();
        for (final doc in snap.docs) {
          final data = doc.data();
          childrenMap[doc.id] = data;
          final name = data['name']?.toString().toLowerCase().trim();
          if (name != null && name.isNotEmpty) {
            childrenMap[name] = data;
          }
        }
        if (hasLoadedResumes || _cachedRiwayat != null) {
          emitCombined();
        }
      }, onError: (_) {
        if (hasLoadedResumes || _cachedRiwayat != null) {
          emitCombined();
        }
      });

      // 2. Resume Medis — sumber UTAMA riwayat konsultasi yang sudah selesai
      // Menggunakan ResumeMedisModel.fromFirestore untuk parsing field yang konsisten
      // Tidak menggunakan orderBy agar tidak perlu composite index Firestore
      subResumes = db.collection('resume_medis').snapshots().listen((snap) {
        hasLoadedResumes = true;
        resumeModels = snap.docs
            .map((d) {
              try {
                return ResumeMedisModel.fromFirestore(
                    d as DocumentSnapshot<Map<String, dynamic>>);
              } catch (e) {
                debugPrint('[RiwayatKonsultasiAdminService] parse error doc ${d.id}: $e');
                return null;
              }
            })
            .whereType<ResumeMedisModel>()
            .toList();
        emitCombined();
      }, onError: (e) {
        debugPrint('[RiwayatKonsultasiAdminService] resume_medis error: $e');
        hasLoadedResumes = true;
        emitCombined();
      });

      // 3. Consultation Booking — sumber pendukung (booking berstatus Selesai)
      subBookings = db
          .collection('consultation_booking')
          .snapshots()
          .listen((snap) {
        hasLoadedBookings = true;
        bookingDocs = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
        emitCombined();
      }, onError: (e) {
        debugPrint('[RiwayatKonsultasiAdminService] consultation_booking error: $e');
        hasLoadedBookings = true;
        emitCombined();
      });

      // 4. Riwayat Konsultasi (legacy) — jika collection ini ada
      subRiwayat = db
          .collection('riwayat_konsultasi')
          .snapshots()
          .listen((snap) {
        riwayatDocs = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
        if (hasLoadedResumes || _cachedRiwayat != null) {
          emitCombined();
        }
      }, onError: (_) {
        if (hasLoadedResumes || _cachedRiwayat != null) {
          emitCombined();
        }
      });
    } catch (e) {
      debugPrint('[RiwayatKonsultasiAdminService] listener error: $e');
      if (hasLoadedResumes || _cachedRiwayat != null) {
        controller.add(_cachedRiwayat ?? []);
      }
    }

    controller.onListen = () {
      if (_cachedRiwayat != null) {
        controller.add(_cachedRiwayat!);
      }
    };

    controller.onCancel = () {
      subChildren?.cancel();
      subResumes?.cancel();
      subBookings?.cancel();
      subRiwayat?.cancel();
      controller.close();
    };

    return controller.stream;
  }
}
