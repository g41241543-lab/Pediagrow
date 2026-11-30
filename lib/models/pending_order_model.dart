import 'package:cloud_firestore/cloud_firestore.dart';

import 'booking_consultation_model.dart';
import 'child_model.dart';
import 'doctor_model.dart';

/// Model data untuk transaksi pembayaran konsultasi Midtrans yang masih menunggu (Pending)
/// sebelum batas waktu pembayaran berakhir.
class PendingOrderModel {
  final String orderId;
  final String userId;
  final int amount;
  final String status; // 'pending' | 'paid' | 'failed' | 'expired' | 'cancelled'
  final String transactionStatus;
  final String redirectUrl;
  final DoctorModel doctor;
  final ChildModel child;
  final DateTime scheduledDate;
  final String scheduledTimeSlot;
  final DateTime scheduledStartDateTime;
  final DateTime scheduledEndDateTime;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool bookingCreated;

  const PendingOrderModel({
    required this.orderId,
    required this.userId,
    required this.amount,
    required this.status,
    required this.transactionStatus,
    required this.redirectUrl,
    required this.doctor,
    required this.child,
    required this.scheduledDate,
    required this.scheduledTimeSlot,
    required this.scheduledStartDateTime,
    required this.scheduledEndDateTime,
    required this.createdAt,
    required this.expiresAt,
    this.bookingCreated = false,
  });

  bool get isPaid {
    final s = status.toLowerCase().trim();
    final tx = transactionStatus.toLowerCase().trim();
    return s == 'paid' || tx == 'settlement' || tx == 'capture';
  }

  bool get isCancelledOrFailed {
    final s = status.toLowerCase().trim();
    final tx = transactionStatus.toLowerCase().trim();
    return s == 'failed' ||
        s == 'expired' ||
        s == 'cancelled' ||
        tx == 'expire' ||
        tx == 'cancel' ||
        tx == 'deny' ||
        tx == 'failure';
  }

  bool get isPaymentDeadlinePassed => DateTime.now().isAfter(expiresAt);

  bool get isSchedulePassed => DateTime.now().isAfter(scheduledEndDateTime);

  bool get isExpired =>
      isCancelledOrFailed || isPaymentDeadlinePassed || isSchedulePassed;

  bool get isPending => !isPaid && !isExpired;

  int get remainingSeconds {
    final diff = expiresAt.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  /// Format tanggal standar Indonesia: "Senin, 12 Oktober 2026"
  String get formattedDate {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final dayName = days[scheduledDate.weekday - 1];
    final dayNum = scheduledDate.day;
    final monthName = months[scheduledDate.month - 1];
    final year = scheduledDate.year;

    return '$dayName, $dayNum $monthName $year';
  }

  PendingOrderModel copyWith({
    String? orderId,
    String? userId,
    int? amount,
    String? status,
    String? transactionStatus,
    String? redirectUrl,
    DoctorModel? doctor,
    ChildModel? child,
    DateTime? scheduledDate,
    String? scheduledTimeSlot,
    DateTime? scheduledStartDateTime,
    DateTime? scheduledEndDateTime,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? bookingCreated,
  }) {
    return PendingOrderModel(
      orderId: orderId ?? this.orderId,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      transactionStatus: transactionStatus ?? this.transactionStatus,
      redirectUrl: redirectUrl ?? this.redirectUrl,
      doctor: doctor ?? this.doctor,
      child: child ?? this.child,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTimeSlot: scheduledTimeSlot ?? this.scheduledTimeSlot,
      scheduledStartDateTime:
          scheduledStartDateTime ?? this.scheduledStartDateTime,
      scheduledEndDateTime: scheduledEndDateTime ?? this.scheduledEndDateTime,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      bookingCreated: bookingCreated ?? this.bookingCreated,
    );
  }

  factory PendingOrderModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return PendingOrderModel.fromMap(doc.data() ?? {}, id: doc.id);
  }

  factory PendingOrderModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
  }) {
    final now = DateTime.now();
    final createdAt =
        BookingConsultationModel.parseIndonesianDate(map['createdAt']) ?? now;
    final expiresAt =
        BookingConsultationModel.parseIndonesianDate(map['expiresAt']) ??
        createdAt.add(const Duration(minutes: 15));

    final scheduledDate =
        BookingConsultationModel.parseIndonesianDate(map['scheduledDate']) ??
        now;
    final scheduledTimeSlot = (map['scheduledTimeSlot'] as String?) ?? '';

    final startDt = BookingConsultationModel.resolveStartDateTime(
      BookingConsultationModel.parseIndonesianDate(
        map['scheduledStartDateTime'],
      ),
      scheduledDate,
      scheduledTimeSlot,
    );
    final rawEnd = BookingConsultationModel.parseIndonesianDate(
      map['scheduledEndDateTime'],
    );
    final endDt = rawEnd ?? startDt.add(const Duration(minutes: 30));

    final doctorMap = map['doctor'];
    final DoctorModel doctor = doctorMap is Map
        ? DoctorModel.fromMap({
            ...Map<String, dynamic>.from(doctorMap),
            if (doctorMap['id'] != null) 'id': doctorMap['id'].toString(),
          })
        : DoctorModel(
            id: (map['doctorId'] as String?) ?? '',
            name: (map['doctorName'] as String?) ?? 'Dokter Anak',
            specialization: 'Spesialis Anak',
            consultationFee: (map['amount'] as num?)?.toInt() ?? 35000,
          );

    final childMap = map['child'];
    final ChildModel child = childMap is Map
        ? ChildModel.fromMap(Map<String, dynamic>.from(childMap))
        : ChildModel(
            id: (map['childId'] as String?) ?? '',
            name: (map['childName'] as String?) ?? 'Ananda',
            ownerId: (map['userId'] as String?) ?? '',
          );

    return PendingOrderModel(
      orderId: (map['orderId'] as String?) ?? id ?? '',
      userId: (map['userId'] as String?) ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 35000,
      status: (map['status'] as String?) ?? 'pending',
      transactionStatus: (map['transactionStatus'] as String?) ?? 'pending',
      redirectUrl: (map['redirectUrl'] as String?) ?? '',
      doctor: doctor,
      child: child,
      scheduledDate: scheduledDate,
      scheduledTimeSlot: scheduledTimeSlot,
      scheduledStartDateTime: startDt,
      scheduledEndDateTime: endDt,
      createdAt: createdAt,
      expiresAt: expiresAt,
      bookingCreated: map['bookingCreated'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'userId': userId,
      'amount': amount,
      'status': status,
      'transactionStatus': transactionStatus,
      'redirectUrl': redirectUrl,
      'serviceName': 'Konsultasi Dokter Spesialis Anak',
      'doctorName': doctor.name,
      'doctorId': doctor.id,
      'doctor': {
        'id': doctor.id,
        'name': doctor.name,
        'specialization': doctor.specialization,
        'avatar_url': doctor.avatarUrl,
        'asset_image_path': doctor.assetImagePath,
        'experience_years': doctor.experienceYears,
        'str_number': doctor.strNumber,
        'hospital': doctor.hospital,
        'places_of_practice': doctor.placesOfPractice,
        'consultation_fee': doctor.consultationFee,
        'is_online': doctor.isOnline,
        'staff_account_id': doctor.staffAccountId,
        'email': doctor.email,
      },
      'childName': child.name,
      'childId': child.id,
      'child': child.toMap(),
      'scheduledDate': scheduledDate.toIso8601String(),
      'scheduledTimeSlot': scheduledTimeSlot,
      'scheduledStartDateTime': Timestamp.fromDate(scheduledStartDateTime),
      'scheduledEndDateTime': Timestamp.fromDate(scheduledEndDateTime),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'bookingCreated': bookingCreated,
    };
  }
}
