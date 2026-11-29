import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pediagrow/features/pengguna/konsultasi/menunggu_persetujuan_page.dart';
import 'package:pediagrow/models/doctor_model.dart';

void main() {
  group('MenungguPersetujuanPage (BookingDokterPage) Widget Tests', () {
    testWidgets('Renders booking page with default doctor dr. Reny, Sp.A', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: MenungguPersetujuanPage(),
        ),
      );

      await tester.pumpAndSettle(const Duration(milliseconds: 1200));

      // Header verification
      expect(find.text('Formulir Booking Dokter'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // Doctor verification (fallback DoctorModel.defaultDoctor)
      expect(find.text('dr. Reny, Sp.A'), findsOneWidget);
      expect(find.text('Spesialis Anak'), findsWidgets);

      // Booking sections verification
      expect(find.text('Pilih Tanggal Booking'), findsOneWidget);
      expect(find.text('Pilih Sesi Waktu'), findsOneWidget);
    });

    testWidgets('Renders page dynamically with custom doctor dr. Ahmad Nuri, Sp. A', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const customDoctor = DoctorModel(
        id: 'doc-1',
        name: 'dr. Ahmad Nuri, Sp. A',
        specialization: 'Spesialis Anak Konsultan',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: MenungguPersetujuanPage(doctor: customDoctor),
        ),
      );

      await tester.pumpAndSettle(const Duration(milliseconds: 1200));

      expect(find.text('dr. Ahmad Nuri, Sp. A'), findsOneWidget);
      expect(find.text('Spesialis Anak Konsultan'), findsOneWidget);
      expect(find.text('dr. Reny, Sp.A'), findsNothing);
    });

    testWidgets('Back button navigates back', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MenungguPersetujuanPage(),
                    ),
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.byType(MenungguPersetujuanPage), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // Verified popped back
      expect(find.byType(MenungguPersetujuanPage), findsNothing);
      expect(find.text('Buka'), findsOneWidget);
    });
  });
}
