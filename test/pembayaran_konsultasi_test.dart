import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pediagrow/core/services/booking_service.dart';
import 'package:pediagrow/core/services/child_service.dart';
import 'package:pediagrow/core/services/user_service.dart';
import 'package:pediagrow/features/pengguna/konsultasi/daftar_dokter_page.dart';
import 'package:pediagrow/features/pengguna/konsultasi/pembayaran_konsultasi_page.dart';
import 'package:pediagrow/models/child_model.dart';
import 'package:pediagrow/models/doctor_model.dart';
import 'package:pediagrow/models/pending_order_model.dart';
import 'package:pediagrow/models/user_model.dart';

void main() {
  final sampleDoctor = DoctorModel(
    id: 'doc_1',
    name: 'dr. Reny Diah Pujiastuti. Sp. A',
    specialization: 'Spesialis Anak',
    consultationFee: 35000,
  );

  final sampleChild = ChildModel(
    id: 'child_1',
    name: 'Fatimah',
    gender: 'Perempuan',
    birthDate: DateTime(2022, 10, 15),
    ownerId: 'user_1',
  );

  final scheduledDate = DateTime(2026, 12, 11);
  final startDt = DateTime(2026, 12, 11, 9, 0);
  final endDt = DateTime(2026, 12, 11, 9, 30);

  setUp(() {
    UserService().currentUserNotifier.value = const UserModel(
      id: 'user_1',
      name: 'Ibu Fatimah',
      email: 'ibu@example.com',
    );
    ChildService().childrenNotifier.value = [sampleChild];
    BookingService().bookingsNotifier.value = [];
    BookingService().pendingOrdersNotifier.value = [];
  });

  tearDown(() {
    BookingService().pendingOrdersNotifier.value = [];
    BookingService().bookingsNotifier.value = [];
  });

  testWidgets(
    'PembayaranKonsultasiPage (Gambar 1): hanya tampilkan ringkasan & rincian tanpa pilih metode pembayaran',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: PembayaranKonsultasiPage(
            doctor: sampleDoctor,
            child: sampleChild,
            selectedDate: scheduledDate,
            selectedTimeSlot: '09:00 - 09:30 WIB',
            startDateTime: startDt,
            endDateTime: endDt,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pembayaran Konsultasi'), findsOneWidget);
      expect(find.text('Selesaikan pembayaran dalam waktu'), findsOneWidget);
      expect(find.text('dr. Reny Diah Pujiastuti. Sp. A'), findsOneWidget);
      expect(find.text('Fatimah'), findsOneWidget);
      expect(find.text('Rincian Biaya'), findsOneWidget);
      expect(find.text('Bayar Sekarang'), findsOneWidget);

      // Pastikan seluruh metode pembayaran manual (kotak merah) sudah dihapus
      expect(find.text('Pilih Metode Pembayaran'), findsNothing);
      expect(find.text('Virtual Account (VA)'), findsNothing);
      expect(find.text('QRIS (Instant)'), findsNothing);
      expect(find.text('Pilih Bank Virtual Account'), findsNothing);
      expect(find.text('Petunjuk / Cara Pembayaran'), findsNothing);
    },
  );

  testWidgets(
    'PembayaranKonsultasiPage dengan pending order (Gambar 3): tampilkan Transaksi Midtrans Aktif tanpa pilih metode pembayaran',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final pendingOrder = PendingOrderModel(
        orderId: 'ORDER-1796024950472',
        userId: 'user_1',
        amount: 35000,
        status: 'pending',
        transactionStatus: 'pending',
        redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/test',
        doctor: sampleDoctor,
        child: sampleChild,
        scheduledDate: scheduledDate,
        scheduledTimeSlot: '09:00 - 09:30 WIB',
        scheduledStartDateTime: startDt,
        scheduledEndDateTime: endDt,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(minutes: 14)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PembayaranKonsultasiPage(
            doctor: sampleDoctor,
            child: sampleChild,
            selectedDate: scheduledDate,
            selectedTimeSlot: '09:00 - 09:30 WIB',
            startDateTime: startDt,
            endDateTime: endDt,
            existingPendingOrder: pendingOrder,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Transaksi Midtrans Aktif'), findsOneWidget);
      expect(find.text('ORDER-1796024950472'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
      expect(find.text('Salin Order ID'), findsOneWidget);
      expect(find.text('Salin Link Bayar'), findsOneWidget);
      expect(find.text('Buka di Chrome'), findsOneWidget);
      expect(find.text('Buka Bayar'), findsOneWidget);
      expect(find.text('Cek Status Bayar'), findsOneWidget);
      expect(find.text('Batalkan Pesanan'), findsOneWidget);

      // Pastikan tidak ada Pilih Metode Pembayaran
      expect(find.text('Pilih Metode Pembayaran'), findsNothing);
      expect(find.text('Virtual Account (VA)'), findsNothing);
      expect(find.text('QRIS (Instant)'), findsNothing);
    },
  );

  testWidgets(
    'Jadwal Konsultasi (Gambar 2): tampilkan jadwal status Pending, buka halaman pembayaran Midtrans, dan batalkan pesanan',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final activePending = PendingOrderModel(
        orderId: 'ORDER-1796024950472',
        userId: 'user_1',
        amount: 35000,
        status: 'pending',
        transactionStatus: 'pending',
        redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/test',
        doctor: sampleDoctor,
        child: sampleChild,
        scheduledDate: scheduledDate,
        scheduledTimeSlot: '09:00 - 09:30 WIB',
        scheduledStartDateTime: startDt,
        scheduledEndDateTime: endDt,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(minutes: 14)),
      );

      final expiredPending = PendingOrderModel(
        orderId: 'ORDER-EXPIRED-1',
        userId: 'user_1',
        amount: 35000,
        status: 'pending',
        transactionStatus: 'pending',
        redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/expired',
        doctor: sampleDoctor,
        child: sampleChild,
        scheduledDate: scheduledDate,
        scheduledTimeSlot: '10:00 - 10:30 WIB',
        scheduledStartDateTime: startDt.add(const Duration(hours: 1)),
        scheduledEndDateTime: endDt.add(const Duration(hours: 1)),
        createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
        expiresAt: DateTime.now().subtract(const Duration(minutes: 5)),
      );

      BookingService().pendingOrdersNotifier.value = [
        activePending,
        expiredPending,
      ];

      await tester.pumpWidget(
        const MaterialApp(home: DaftarDokterPage(initialTabIndex: 1)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Jadwal Booking Saya'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Lanjutkan Bayar'), findsOneWidget);
      expect(find.text('09:00 - 09:30 WIB'), findsOneWidget);
      // Order yang sudah melewati batas waktu tidak ditampilkan
      expect(find.text('10:00 - 10:30 WIB'), findsNothing);

      // Tap tombol Lanjutkan Bayar -> masuk ke halaman Gambar 3 tanpa pilih metode pembayaran
      await tester.tap(find.text('Lanjutkan Bayar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(PembayaranKonsultasiPage), findsOneWidget);
      expect(find.text('Transaksi Midtrans Aktif'), findsOneWidget);
      expect(find.text('ORDER-1796024950472'), findsOneWidget);
      expect(find.text('Pilih Metode Pembayaran'), findsNothing);
      expect(find.text('Batalkan Pesanan'), findsOneWidget);

      // Tap tombol Batalkan Pesanan -> muncul dialog konfirmasi
      await tester.ensureVisible(find.text('Batalkan Pesanan'));
      await tester.tap(find.text('Batalkan Pesanan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Batalkan Pesanan?'), findsOneWidget);
      expect(find.text('Ya, Batalkan'), findsOneWidget);

      // Konfirmasi batalkan pesanan -> kembali ke Jadwal Konsultasi & order terhapus
      await tester.tap(find.text('Ya, Batalkan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        BookingService().pendingOrdersNotifier.value.any(
          (o) => o.orderId == 'ORDER-1796024950472',
        ),
        isFalse,
      );
      expect(find.byType(DaftarDokterPage), findsOneWidget);
      expect(find.text('ORDER-1796024950472'), findsNothing);
      expect(find.text('09:00 - 09:30 WIB'), findsNothing);
    },
  );
}
