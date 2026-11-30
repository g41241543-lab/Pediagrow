import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pediagrow/core/services/child_service.dart';
import 'package:pediagrow/core/services/stunting_limit_service.dart';
import 'package:pediagrow/core/services/theme_service.dart';
import 'package:pediagrow/features/pengguna/beranda/widgets/forest_cloud_painter.dart';
import 'package:pediagrow/features/pengguna/cek_stunting/form_cek_stunting_page.dart';
import 'package:pediagrow/features/pengguna/cek_stunting/hasil_cek_stunting_page.dart';
import 'package:pediagrow/features/pengguna/cek_stunting/widgets/cek_stunting_form_widgets.dart';
import 'package:pediagrow/features/pengguna/cek_stunting/widgets/pego_analysis_overlay.dart';
import 'package:pediagrow/features/pengguna/cek_stunting/widgets/pego_robot_widget.dart';
import 'package:pediagrow/models/child_model.dart';

void main() {
  setUp(() {
    ChildService().clear();
    StuntingLimitService().resetForTesting('default');
    StuntingLimitService().resetForTesting('child_test_1');
  });

  final testChild = ChildModel(
    id: 'child_test_1',
    name: 'Fatimah',
    gender: 'Perempuan',
    birthDate: DateTime(2025, 5, 22),
    birthWeightKg: 3.1,
    birthHeightCm: 50.0,
    weightKg: 9.1,
    heightCm: 77.0,
  );

  group('FormCekStuntingPage UI & Field Parity Tests', () {
    testWidgets(
      'Renders all required fields, hero banner, and nav bar without overflow on small screen (320x600)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeService.lightTheme,
            home: FormCekStuntingPage(child: testChild),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cek Stunting'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(
          find.text('Lengkapi Informasi Tentang Si Kecil!'),
          findsOneWidget,
        );

        // Semua 9 field wajib tampil
        expect(find.text('Nama Lengkap'), findsOneWidget);
        expect(find.text('Jenis Kelamin'), findsOneWidget);
        expect(find.text('Tanggal Lahir'), findsOneWidget);
        expect(find.text('Tanggal Cek Stunting'), findsOneWidget);
        expect(find.text('Berat Badan Saat Lahir'), findsOneWidget);
        expect(find.text('Tinggi Badan Saat Lahir'), findsOneWidget);
        expect(find.textContaining('Berat Badan Sekarang'), findsWidgets);
        expect(find.textContaining('Tinggi Badan Sekarang'), findsWidgets);
        expect(
          find.textContaining(
            'Apakah hingga saat ini si kecil mendapatkan ASI secara penuh?',
          ),
          findsOneWidget,
        );

        // Data anak dari birthWeightKg / birthHeightCm terisi benar
        expect(find.text('Fatimah'), findsWidgets);
        expect(find.text('Perempuan'), findsWidgets);
        expect(find.text('22/05/2025'), findsOneWidget);
        expect(find.text('3.1'), findsOneWidget);
        expect(find.text('50'), findsOneWidget);

        // Opsi Ya / Tidak & Tombol CTA
        expect(find.text('Ya'), findsOneWidget);
        expect(find.text('Tidak'), findsOneWidget);
        expect(find.text('CEK SEKARANG!'), findsOneWidget);

        // Pastikan ilustrasi PEGO, awan header/hero, kuota, dan tombol Ganti tidak ditampilkan,
        // serta header menggunakan latar putih pada Light Mode
        expect(find.byType(PegoAnimatingWidget), findsNothing);
        expect(find.byType(PegoRobotWidget), findsNothing);
        expect(find.textContaining('Kuota'), findsNothing);
        expect(find.text('Ganti'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(CekStuntingTopAppBar),
            matching: find.byType(ForestCloudWidget),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(CekStuntingHeroSection),
            matching: find.byType(ForestCloudWidget),
          ),
          findsNothing,
        );
        final topBarContainer = tester.widget<Container>(
          find.descendant(
            of: find.byType(CekStuntingTopAppBar),
            matching: find.byType(Container).first,
          ),
        );
        expect(topBarContainer.color, Colors.white);

        // Bottom nav bar
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Konsultasi'), findsOneWidget);
        expect(find.text('Riwayat Konsultasi'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);
      },
    );

    testWidgets('Renders cleanly in Dark Mode without overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeService.darkTheme,
          home: FormCekStuntingPage(child: testChild),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data Pengukuran Sekarang'), findsOneWidget);
      expect(find.text('CEK SEKARANG!'), findsOneWidget);
    });

    testWidgets(
      'Shows validation errors when required inputs are empty and clears them on input',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeService.lightTheme,
            home: FormCekStuntingPage(child: testChild),
          ),
        );
        await tester.pumpAndSettle();

        final cekBtn = find.text('CEK SEKARANG!');
        await tester.ensureVisible(cekBtn);
        await tester.tap(cekBtn);
        await tester.pumpAndSettle();

        expect(find.text('Berat badan sekarang wajib diisi'), findsOneWidget);
        expect(find.text('Tinggi badan sekarang wajib diisi'), findsOneWidget);
        expect(
          find.text('Silakan pilih jawaban Ya atau Tidak'),
          findsOneWidget,
        );

        // Isi berat badan -> error hilang
        final fields = find.byType(TextFormField);
        await tester.ensureVisible(fields.at(0));
        await tester.enterText(fields.at(0), '9.1');
        await tester.pumpAndSettle();
        expect(find.text('Berat badan sekarang wajib diisi'), findsNothing);

        // Isi tinggi badan -> error hilang
        await tester.ensureVisible(fields.at(1));
        await tester.enterText(fields.at(1), '77');
        await tester.pumpAndSettle();
        expect(find.text('Tinggi badan sekarang wajib diisi'), findsNothing);

        // Pilih Ya -> error ASI hilang
        final yaBtn = find.text('Ya');
        await tester.ensureVisible(yaBtn);
        await tester.tap(yaBtn);
        await tester.pumpAndSettle();
        expect(find.text('Silakan pilih jawaban Ya atau Tidak'), findsNothing);
      },
    );

    testWidgets(
      'Shows non-blocking warning when input is outside typical training range',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeService.lightTheme,
            home: FormCekStuntingPage(child: testChild),
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.ensureVisible(fields.at(0));
        await tester.enterText(fields.at(0), '2.2');
        await tester.pumpAndSettle();

        expect(find.textContaining('2.9 - 24.5 kg'), findsOneWidget);
      },
    );

    testWidgets(
      'Submits valid data, runs Pego analysis overlay, shows sheet, and navigates to HasilCekStuntingPage',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeService.lightTheme,
            home: FormCekStuntingPage(child: testChild),
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.ensureVisible(fields.at(0));
        await tester.enterText(fields.at(0), '9.1');
        await tester.ensureVisible(fields.at(1));
        await tester.enterText(fields.at(1), '77');

        final yaBtn = find.text('Ya');
        await tester.ensureVisible(yaBtn);
        await tester.tap(yaBtn);
        await tester.pumpAndSettle();

        final cekBtn = find.text('CEK SEKARANG!');
        await tester.ensureVisible(cekBtn);
        await tester.tap(cekBtn);
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(PegoAnalysisOverlay), findsOneWidget);
        expect(find.text('Pego sedang menganalisis'), findsOneWidget);

        // Selesaikan sekuens animasi Pego
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 1650));
        await tester.pump(const Duration(milliseconds: 1900));
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pumpAndSettle();

        expect(find.text('Lihat Hasil Lengkap'), findsOneWidget);
        expect(find.text('Tutup'), findsOneWidget);

        await tester.tap(find.text('Lihat Hasil Lengkap'));
        await tester.pumpAndSettle();

        expect(find.byType(HasilCekStuntingPage), findsOneWidget);
        expect(find.text('Hasil Analisis Stunting'), findsOneWidget);
      },
    );
  });
}
