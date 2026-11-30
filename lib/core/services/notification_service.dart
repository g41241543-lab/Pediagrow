import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/booking_consultation_model.dart';
import '../../models/notification_model.dart';
import 'local_push_service.dart';
import 'user_service.dart';

/// Item pengingat jadwal booking yang masih menunggu waktu tiba
class _PendingBookingReminder {
  final String id;
  final String doctorName;
  final String childName;
  final String dateFormatted;
  final String timeSlot;
  final DateTime scheduledTime;

  _PendingBookingReminder({
    required this.id,
    required this.doctorName,
    required this.childName,
    required this.dateFormatted,
    required this.timeSlot,
    required this.scheduledTime,
  });
}

/// Service singleton untuk mengelola sistem notifikasi PediaGrow.
/// Notifikasi pengguna disimpan secara persisten per akun (`user_notifications_{userId}`),
/// sehingga notifikasi tidak hilang saat logout dan tidak bercampur ke akun lain.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  NotificationService._internal();

  /// Menghasilkan kunci penyimpanan terisolasi khusus untuk akun pengguna yang sedang login
  String _getStorageKeyForUser([String? customUid]) {
    final uid = customUid ?? UserService().currentUser.id;
    if (uid.isNotEmpty) {
      return 'user_notifications_$uid';
    }
    final email = UserService().currentUser.email;
    if (email.isNotEmpty) {
      return 'user_notifications_${email.replaceAll('@', '_').replaceAll('.', '_')}';
    }
    return 'user_notifications_guest';
  }

  /// State daftar notifikasi secara reaktif
  final ValueNotifier<List<NotificationItem>> notificationsNotifier =
      ValueNotifier<List<NotificationItem>>([]);

  /// Jumlah notifikasi yang belum dibaca (untuk badge di ikon lonceng)
  final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  bool _isInitialized = false;
  String _lastKnownUserId = '';

  /// Inisialisasi service: memuat data yang tersimpan dari SharedPreferences
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;
    _lastKnownUserId = UserService().currentUser.id;
    _attachUserListener();
    await _loadFromPrefs();
  }

  /// Memuat notifikasi untuk akun tertentu secara eksplisit (misal saat login/restore)
  Future<void> loadForUser(String userId) async {
    _lastKnownUserId = userId;
    await _loadFromPrefs();
  }

  void _attachUserListener() {
    UserService().currentUserNotifier.addListener(() async {
      final newUid = UserService().currentUser.id;
      if (newUid != _lastKnownUserId) {
        _lastKnownUserId = newUid;
        // Reset agar user baru mendapat init yang bersih
        _isInitialized = false;
        // Batalkan timer & antrean pengingat akun sebelumnya saat ganti akun / logout
        cancelAllPendingReminders();
        await _loadFromPrefs();
      }
    });
  }

  String _getStuntingCheckedStorageKey([String? customUid]) {
    final uid = customUid ?? UserService().currentUser.id;
    if (uid.isNotEmpty) return 'stunting_checked_months_$uid';
    return 'stunting_checked_months_guest';
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final checkedList = prefs.getStringList(_getStuntingCheckedStorageKey());
      _stuntingCheckedMonths
        ..clear()
        ..addAll(checkedList ?? const []);

      final key = _getStorageKeyForUser();
      var jsonList = prefs.getStringList(key);

      // Migrasi data legacy — HANYA migrasi notifikasi yang benar-benar milik
      // akun aktif. Tanpa filter ini, notifikasi akun lain bisa bocor ke akun baru.
      if (jsonList == null || jsonList.isEmpty) {
        final currentUid = UserService().currentUser.id;
        if (currentUid.isNotEmpty) {
          final legacyList = prefs.getStringList('user_notifications_v2');
          if (legacyList != null && legacyList.isNotEmpty) {
            final ownedItems = legacyList.where((str) {
              try {
                final map = json.decode(str) as Map<String, dynamic>;
                final rid = map['recipientId'] as String?;
                // Hanya migrasikan item yang secara eksplisit milik user ini
                return rid != null && rid == currentUid;
              } catch (_) {
                return false;
              }
            }).toList();
            if (ownedItems.isNotEmpty) {
              jsonList = ownedItems;
              await prefs.setStringList(key, ownedItems);
            }
          }
        }
      }

      if (jsonList != null && jsonList.isNotEmpty) {
        final List<NotificationItem> loaded = [];
        for (final str in jsonList) {
          try {
            final Map<String, dynamic> map =
                json.decode(str) as Map<String, dynamic>;
            loaded.add(NotificationItem.fromMap(map));
          } catch (e) {
            debugPrint('[NotificationService] Parse error: $e');
          }
        }

        // Saring hanya notifikasi milik akun aktif.
        // Notifikasi tanpa recipientId TIDAK ditampilkan ke user yang sudah login
        // (hanya untuk guest/belum login), mencegah bocor ke akun lain.
        final currentUid = UserService().currentUser.id;
        final filtered = loaded.where((item) {
          if (item.recipientId == null || item.recipientId!.isEmpty) {
            // Notif tanpa pemilik hanya tampil ke guest (belum login)
            return currentUid.isEmpty;
          }
          if (currentUid.isEmpty) return false;
          return item.recipientId == currentUid;
        }).toList();

        notificationsNotifier.value = filtered;
        unreadCountNotifier.value =
            filtered.where((item) => !item.isRead).length;
      } else {
        notificationsNotifier.value = [];
        unreadCountNotifier.value = 0;
      }
    } catch (e) {
      debugPrint('[NotificationService] _loadFromPrefs error: $e');
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> jsonList = notificationsNotifier.value
          .map((item) => json.encode(item.toMap()))
          .toList();
      await prefs.setStringList(_getStorageKeyForUser(), jsonList);
    } catch (e) {
      debugPrint('[NotificationService] _saveToPrefs error: $e');
    }
  }

  /// Menghapus satu notifikasi berdasarkan ID dan menyimpannya ke local storage
  Future<void> deleteNotification(String id) async {
    final currentList = List<NotificationItem>.from(notificationsNotifier.value);
    final removed = currentList.where((item) => item.id == id).toList();
    currentList.removeWhere((item) => item.id == id);
    notificationsNotifier.value = currentList;
    final unreadRemoved = removed.where((item) => !item.isRead).length;
    if (unreadRemoved > 0) {
      unreadCountNotifier.value =
          (unreadCountNotifier.value - unreadRemoved).clamp(0, 999);
    }
    await _saveToPrefs();
  }

  /// Menghapus seluruh notifikasi milik akun aktif dari memori dan local storage
  Future<void> clearNotifications() async {
    notificationsNotifier.value = [];
    unreadCountNotifier.value = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_getStorageKeyForUser());
    } catch (e) {
      debugPrint('[NotificationService] clearNotifications error: $e');
    }
  }

  /// Timer pengecekan waktu tiba pengingat jadwal konsultasi
  Timer? _reminderCheckTimer;
  final List<_PendingBookingReminder> _pendingBookingReminders = [];
  final Set<String> _triggeredReminderIds = {};

  void _startReminderCheckTimer() {
    if (_pendingBookingReminders.isEmpty) return;
    _reminderCheckTimer?.cancel();
    _reminderCheckTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      checkPendingBookingReminders();
    });
  }

  /// Mengambil seluruh notifikasi saat ini
  List<NotificationItem> get notifications => notificationsNotifier.value;

  /// Jumlah notifikasi yang belum dibaca
  int get unreadCount => unreadCountNotifier.value;

  // ---------------------------------------------------------------------------
  // STATUS CEK STUNTING PER BULAN
  // Kunci: "YYYY_MM" — misal "2026_09"
  // ---------------------------------------------------------------------------

  /// Set bulan-tahun yang sudah dilakukan cek stunting (misal {"2026_09"})
  final Set<String> _stuntingCheckedMonths = {};

  Future<void> _saveStuntingCheckedMonths() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _getStuntingCheckedStorageKey(),
        _stuntingCheckedMonths.toList(),
      );
    } catch (e) {
      debugPrint('[NotificationService] _saveStuntingCheckedMonths error: $e');
    }
  }

  /// Menandai bahwa pengguna telah melakukan cek stunting pada bulan saat ini.
  /// Otomatis menghapus notifikasi pengingat stunting dari daftar sehingga
  /// tidak lagi muncul untuk hari ini maupun besok dalam rentang tanggal 1–10.
  void markStuntingCheckedThisMonth({DateTime? currentDate}) {
    final now = currentDate ?? DateTime.now();
    final key = '${now.year}_${now.month.toString().padLeft(2, '0')}';
    _stuntingCheckedMonths.add(key);
    _saveStuntingCheckedMonths();

    // Otomatis hilangkan notifikasi pengingat stunting dari daftar notifikasi
    final currentList = List<NotificationItem>.from(notificationsNotifier.value);
    int removedUnread = 0;
    final beforeLen = currentList.length;
    currentList.removeWhere((item) {
      if (item.type == NotificationType.stunting) {
        if (!item.isRead) removedUnread++;
        return true;
      }
      return false;
    });
    notificationsNotifier.value = currentList;
    if (removedUnread > 0) {
      unreadCountNotifier.value =
          (unreadCountNotifier.value - removedUnread).clamp(0, 999);
    }
    if (currentList.length != beforeLen) {
      _saveToPrefs();
    }
  }

  /// Mengecek apakah pengguna sudah cek stunting pada bulan tertentu
  bool hasCheckedStuntingForMonth(DateTime date) {
    final key = '${date.year}_${date.month.toString().padLeft(2, '0')}';
    return _stuntingCheckedMonths.contains(key);
  }

  /// [Deprecated — gunakan markStuntingCheckedThisMonth()] untuk kompatibilitas lama
  bool get hasCheckedStuntingThisMonth =>
      hasCheckedStuntingForMonth(DateTime.now());

  /// [Deprecated] Hanya untuk kompatibilitas lama
  void resetStuntingCheckedStatus() {
    // Tidak diperlukan lagi — tracking dilakukan per bulan secara otomatis
  }

  // ---------------------------------------------------------------------------
  // MANAJEMEN NOTIFIKASI
  // ---------------------------------------------------------------------------

  /// Menambahkan notifikasi baru ke dalam daftar (duplikasi ID dan duplikasi konten dicegah).
  /// Notifikasi baru muncul di posisi paling atas.
  /// Sekaligus menampilkan notifikasi sistem (status bar HP) via [LocalPushService].
  void addNotification(NotificationItem item, {bool showPush = true}) {
    final currentUid = UserService().currentUser.id;
    final itemToSave = item.recipientId == null && currentUid.isNotEmpty
        ? item.copyWith(recipientId: currentUid)
        : item;

    final currentList = List<NotificationItem>.from(notificationsNotifier.value);

    // 1. Abaikan jika ID sudah pernah tercatat (TUGAS 1: cegah duplikasi per kejadian)
    if (currentList.any((element) => element.id == itemToSave.id)) {
      debugPrint('[NotificationService] Notifikasi ID ${itemToSave.id} sudah tercatat, abaikan.');
      return;
    }

    // 2. Cegah duplikasi notifikasi (title & message sama dalam 2 detik)
    final now = itemToSave.date;
    final isDuplicate = currentList.any((element) {
      final sameText = element.title.trim() == itemToSave.title.trim() &&
          element.message.trim() == itemToSave.message.trim();
      final diffSeconds = (element.date.difference(now)).inSeconds.abs();
      return sameText && diffSeconds <= 2;
    });

    if (isDuplicate) {
      debugPrint('[NotificationService] Notifikasi duplikat diabaikan: "${itemToSave.title}"');
      return;
    }

    currentList.insert(0, itemToSave);
    notificationsNotifier.value = currentList;

    // Jumlah badge belum dibaca selalu sama persis dengan baris belum dibaca (TUGAS 1)
    unreadCountNotifier.value = currentList.where((i) => !i.isRead).length;
    _saveToPrefs();

    // Tampilkan notifikasi sistem (push lokal) jika diminta.
    // Gunakan itemToSave.title secara eksplisit agar judul di HP selalu konsisten
    // dengan judul yang tercatat di daftar notifikasi aplikasi.
    if (showPush) {
      LocalPushService().showWithExactTitle(
        title: itemToSave.title,
        body: itemToSave.message,
        targetRole: PushRole.pengguna,
        targetUserId: itemToSave.recipientId ?? (currentUid.isNotEmpty ? currentUid : null),
        recordInApp: false,
      );
    }
  }

  /// Menambahkan notifikasi yang dipicu dari LocalPushService.show ke menu aplikasi
  void addNotificationFromPush({
    required String title,
    required String message,
    NotificationType? type,
  }) {
    final now = DateTime.now();
    final detectedType = type ?? detectType(title, message);
    final currentUid = UserService().currentUser.id;
    final newItem = NotificationItem(
      id: 'user_push_${now.millisecondsSinceEpoch}',
      title: title,
      message: message,
      date: now,
      type: detectedType,
      recipientId: currentUid.isNotEmpty ? currentUid : null,
    );
    addNotification(newItem, showPush: false);
  }

  /// Mendeteksi kategori [NotificationType] berdasarkan judul dan pesan notifikasi
  NotificationType detectType(String title, String message) {
    final lower = '${title.toLowerCase()} ${message.toLowerCase()}';
    if (lower.contains('stunting') ||
        lower.contains('pemeriksaan') ||
        lower.contains('pertumbuhan') ||
        lower.contains('grafik') ||
        lower.contains('batas input')) {
      return NotificationType.stunting;
    }
    if (lower.contains('booking') ||
        lower.contains('konsultasi') ||
        lower.contains('janji')) {
      return NotificationType.consultation;
    }
    if (lower.contains('artikel')) return NotificationType.article;
    if (lower.contains('resep') || lower.contains('mpasi')) {
      return NotificationType.recipe;
    }
    if (lower.contains('anak')) {
      return NotificationType.child;
    }
    if (lower.contains('profil') ||
        lower.contains('ibu') ||
        lower.contains('orang tua') ||
        lower.contains('sandi') ||
        lower.contains('password')) {
      return NotificationType.profile;
    }
    return NotificationType.system;
  }

  /// Tandai semua notifikasi sebagai sudah dibaca (dipanggil saat buka halaman notifikasi)
  void markAllAsRead() {
    final currentList = notificationsNotifier.value;
    if (currentList.isEmpty) return;
    // Update isRead = true untuk semua item
    final updatedList = currentList
        .map((item) => item.isRead ? item : item.copyWith(isRead: true))
        .toList();
    notificationsNotifier.value = updatedList;
    unreadCountNotifier.value = 0;
    _saveToPrefs();
  }

  // ---------------------------------------------------------------------------
  // PENGINGAT CEK STUNTING BULANAN
  // ---------------------------------------------------------------------------

  /// Sistem otomatis memeriksa dan menambahkan pengingat cek stunting bulanan.
  void checkMonthlyStuntingReminder({DateTime? currentDate}) {
    final now = currentDate ?? DateTime.now();
    final day = now.day;

    // Hanya proses jika tanggal masih di rentang 1–10
    if (day < 1 || day > 10) return;

    // Jika pengguna sudah cek stunting bulan ini, hentikan notifikasi
    if (hasCheckedStuntingForMonth(now)) return;

    // ID unik harian: stunting_reminder_YYYY_MM_DD
    final id =
        'stunting_reminder_${now.year}_${now.month.toString().padLeft(2, '0')}_${day.toString().padLeft(2, '0')}';
    final alreadyExists =
        notificationsNotifier.value.any((item) => item.id == id);

    if (!alreadyExists) {
      final newItem = NotificationItem(
        id: id,
        title: 'Pengingat Bulanan',
        message:
            'Status stunting anak anda belum dicek pada bulan ini. Update sekarang supaya tumbuh kembangnya tetap terpantau optimal.',
        date: now,
        type: NotificationType.stunting,
      );
      addNotification(newItem);
    }
  }

  // ---------------------------------------------------------------------------
  // NOTIFIKASI KONSULTASI
  // ---------------------------------------------------------------------------

  /// Menambahkan notifikasi saat konsultasi chat dengan dokter telah berakhir.
  void addConsultationEndedNotification({DateTime? date, String? consultationId}) {
    final now = date ?? DateTime.now();
    final id = consultationId != null && consultationId.isNotEmpty
        ? 'consultation_ended_$consultationId'
        : 'consultation_ended_${now.millisecondsSinceEpoch}';
    final currentUid = UserService().currentUser.id;
    final newItem = NotificationItem(
      id: id,
      title: 'Konsultasi Selesai',
      message:
          'Konsultasi telah berakhir. Ketuk untuk melihat riwayat konsultasi Anda.',
      date: now,
      type: NotificationType.consultation,
      recipientId: currentUid.isNotEmpty ? currentUid : null,
    );
    addNotification(newItem);
  }

  /// Menambahkan notifikasi bahwa booking konsultasi dengan dokter berhasil dilakukan.
  /// Notifikasi ini langsung muncul di status bar HP dan tercatat di daftar notifikasi.
  void addBookingSuccessNotification({
    required String doctorName,
    required String childName,
    required String dateFormatted,
    required String timeSlot,
    DateTime? scheduledTime,
    DateTime? bookingDate,
    String? bookingId,
  }) {
    final now = DateTime.now();
    final id = bookingId != null && bookingId.isNotEmpty
        ? 'booking_success_$bookingId'
        : 'booking_success_${doctorName.trim()}_${childName.trim()}_${dateFormatted.replaceAll('/', '_')}_${timeSlot.replaceAll(':', '_').replaceAll(' ', '')}';

    final currentUid = UserService().currentUser.id;
    final newItem = NotificationItem(
      id: id,
      title: 'Booking Konsultasi Berhasil',
      message:
          'Booking konsultasi anak $childName bersama $doctorName pada $dateFormatted ($timeSlot) berhasil dilakukan dan telah tersambung dengan Google Kalender.',
      date: now,
      type: NotificationType.consultation,
      recipientId: currentUid.isNotEmpty ? currentUid : null,
    );
    addNotification(newItem);
  }

  /// Menambahkan / menjadwalkan notifikasi saat waktu konsultasi telah tiba.
  ///
  /// JIKA waktu jadwal konsultasi masih di masa depan (belum tiba), notifikasi
  /// dijadwalkan di sistem HP (status bar) via [LocalPushService.schedule] serta
  /// disimpan dalam antrean [_pendingBookingReminders], dan baru muncul di HP &
  /// daftar notifikasi aplikasi ketika waktu konsultasi tersebut telah tiba.
  void addBookingReminderNotification({
    required String doctorName,
    required String childName,
    required String dateFormatted,
    required String timeSlot,
    DateTime? scheduledTime,
    String? bookingId,
  }) {
    final now = DateTime.now();
    final id = bookingId != null && bookingId.isNotEmpty
        ? 'booking_reminder_$bookingId'
        : 'booking_reminder_${doctorName.trim()}_${childName.trim()}_${dateFormatted.replaceAll('/', '_')}_${timeSlot.replaceAll(':', '_').replaceAll(' ', '')}';

    const title = 'Waktu Konsultasi Telah Tiba';
    final message =
        'Waktu konsultasi telah tiba! Jadwal konsultasi anak $childName bersama $doctorName ($timeSlot) sudah dimulai. Silakan masuk ke ruang konsultasi.';

    // 1. Tentukan waktu mulai konsultasi secara presisi
    DateTime? effectiveTime = scheduledTime;
    if (effectiveTime == null) {
      final parsedDate =
          BookingConsultationModel.parseIndonesianDate(dateFormatted);
      if (parsedDate != null) {
        effectiveTime = BookingConsultationModel.resolveStartDateTime(
          null,
          parsedDate,
          timeSlot,
        );
      }
    }

    // 2. JIKA waktu jadwal konsultasi masih di masa depan (belum tiba)
    if (effectiveTime != null && effectiveTime.isAfter(now)) {
      final alreadyRegistered =
          _pendingBookingReminders.any((r) => r.id == id) ||
              _triggeredReminderIds.contains(id);
      if (!alreadyRegistered) {
        _pendingBookingReminders.add(
          _PendingBookingReminder(
            id: id,
            doctorName: doctorName,
            childName: childName,
            dateFormatted: dateFormatted,
            timeSlot: timeSlot,
            scheduledTime: effectiveTime,
          ),
        );
        _startReminderCheckTimer();

        // Jadwalkan notifikasi sistem di HP agar muncul saat waktu tiba (bahkan jika aplikasi ditutup)
        final notifIntId = id.hashCode.abs() % 0x7FFFFFFF;
        LocalPushService().schedule(
          id: notifIntId,
          title: title,
          body: message,
          scheduledDate: effectiveTime,
          targetRole: PushRole.pengguna,
          targetUserId: UserService().currentUser.id,
          recordInApp: false,
        );
      }
      // PENTING: Jika jadwal masih di masa depan, jangan pernah buat notifikasi sekarang!
      return;
    }

    // 3. JIKA waktu konsultasi tidak dapat ditentukan dengan pasti, jangan buat notifikasi prematur
    if (effectiveTime == null) {
      debugPrint(
        '[NotificationService] Waktu jadwal konsultasi tidak dapat ditentukan untuk $id, pengingat ditunda.',
      );
      return;
    }

    // 4. JIKA waktu konsultasi memang SUDAH TIBA saat ini:
    // Pastikan bahwa waktu saat ini benar-benar telah mencapai waktu mulai (now >= effectiveTime)
    // DAN sesi tersebut belum kadaluarsa lebih dari 2 jam (agar sesi lampau tidak memicu notifikasi baru secara anomali)
    final hasArrived =
        now.isAfter(effectiveTime) || now.isAtSameMomentAs(effectiveTime);
    final isNotTooOld = now.difference(effectiveTime).inHours < 2;

    if (hasArrived && isNotTooOld) {
      if (!_triggeredReminderIds.contains(id)) {
        _triggeredReminderIds.add(id);
        final currentUid = UserService().currentUser.id;
        final newItem = NotificationItem(
          id: id,
          title: title,
          message: message,
          date: effectiveTime,
          type: NotificationType.consultation,
          recipientId: currentUid.isNotEmpty ? currentUid : null,
        );
        addNotification(newItem);
      }
    }
  }

  /// Sinkronisasi daftar booking aktif dari Firestore untuk memastikan
  /// semua jadwal memiliki alarm/pengingat tepat waktu meskipun aplikasi
  /// baru dibuka kembali setelah ditutup.
  /// HANYA menyinkronkan booking yang benar-benar milik akun pengguna yang aktif.
  void syncActiveBookings(List<dynamic> bookings) {
    final currentUid = UserService().currentUser.id;
    if (currentUid.isEmpty) return;

    for (final b in bookings) {
      try {
        if (b.status == 'Dibatalkan' || b.isExpired) continue;
        // Validasi kepemilikan booking: HANYA untuk anak atau akun milik pengguna yang sedang login
        final isOwner = (b.userId != null && b.userId == currentUid) ||
            (b.child != null && b.child.ownerId == currentUid);
        if (!isOwner) continue;

        addBookingReminderNotification(
          doctorName: b.doctor.name,
          childName: b.child.name,
          dateFormatted: b.formattedDate,
          timeSlot: b.scheduledTimeSlot,
          scheduledTime: b.scheduledStartDateTime,
          bookingId: b.id,
        );
      } catch (e) {
        debugPrint('[NotificationService] syncActiveBookings item error: $e');
      }
    }
  }

  /// Memeriksa antrean pengingat jadwal booking konsultasi secara berkala.
  /// Notifikasi baru akan dikirimkan ke HP & sistem saat waktu jadwalnya sudah tiba.
  void checkPendingBookingReminders() {
    final now = DateTime.now();
    final toTrigger = <_PendingBookingReminder>[];

    _pendingBookingReminders.removeWhere((reminder) {
      if (_triggeredReminderIds.contains(reminder.id)) {
        return true;
      }
      if (now.isAfter(reminder.scheduledTime) ||
          now.isAtSameMomentAs(reminder.scheduledTime)) {
        // Cek jika belum kadaluarsa lebih dari 12 jam
        if (now.difference(reminder.scheduledTime).inHours < 12) {
          toTrigger.add(reminder);
        }
        return true;
      }
      return false;
    });

    for (final reminder in toTrigger) {
      _triggeredReminderIds.add(reminder.id);
      final currentUid = UserService().currentUser.id;
      final newItem = NotificationItem(
        id: reminder.id,
        title: 'Waktu Konsultasi Telah Tiba',
        message:
            'Waktu konsultasi telah tiba! Jadwal konsultasi anak ${reminder.childName} bersama ${reminder.doctorName} (${reminder.timeSlot}) sudah dimulai. Silakan masuk ke ruang konsultasi.',
        date: reminder.scheduledTime,
        type: NotificationType.consultation,
        recipientId: currentUid.isNotEmpty ? currentUid : null,
      );
      addNotification(newItem);
    }
  }

  // ---------------------------------------------------------------------------
  // PEMBATALAN PENGINGAT BOOKING (untuk saat booking dihapus)
  // ---------------------------------------------------------------------------

  /// Membatalkan pengingat jadwal konsultasi yang sudah terjadwal di sistem HP
  /// dan menghapusnya dari antrean pending, sehingga tidak muncul lagi.
  ///
  /// Dipanggil saat pengguna membatalkan/menghapus booking konsultasi.
  void cancelBookingReminder(String bookingId) {
    final reminderId = 'booking_reminder_$bookingId';

    // 1. Hapus dari antrean pengingat yang belum terpicu
    _pendingBookingReminders.removeWhere(
      (r) => r.id == reminderId || r.id.contains(bookingId),
    );

    // 2. Tandai sebagai sudah-dibatalkan agar tidak terpicu oleh timer
    _triggeredReminderIds.add(reminderId);

    // 3. Batalkan notifikasi terjadwal di sistem HP
    final notifIntId = reminderId.hashCode.abs() % 0x7FFFFFFF;
    LocalPushService().cancel(notifIntId);

    // 4. Hentikan timer jika tidak ada lagi pengingat
    if (_pendingBookingReminders.isEmpty) {
      _reminderCheckTimer?.cancel();
      _reminderCheckTimer = null;
    }

    debugPrint('[NotificationService] Pengingat booking $bookingId dibatalkan (id=$reminderId).');
  }

  /// Membatalkan dan mengosongkan seluruh pengingat terjadwal (saat logout atau ganti akun)
  void cancelAllPendingReminders() {
    for (final reminder in _pendingBookingReminders) {
      final notifIntId = reminder.id.hashCode.abs() % 0x7FFFFFFF;
      LocalPushService().cancel(notifIntId);
    }
    _pendingBookingReminders.clear();
    // Hapus juga daftar ID yang sudah dipicu agar tidak ada sisa dari sesi akun sebelumnya
    _triggeredReminderIds.clear();
    _reminderCheckTimer?.cancel();
    _reminderCheckTimer = null;
  }

  /// Menghentikan timer pengingat (berguna saat test atau teardown)
  void dispose() {
    _reminderCheckTimer?.cancel();
    _reminderCheckTimer = null;
  }
}
