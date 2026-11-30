import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pediagrow/core/services/resep_mpasi_service.dart';
import 'package:pediagrow/core/services/staff_auth_service.dart';
import 'package:pediagrow/features/pmik_superadmin/beranda/kelola_resep_mpasi/daftar_resep_mpasi_admin_page.dart';
import 'package:pediagrow/models/resep_mpasi_model.dart';
import 'package:pediagrow/models/staff_account_model.dart';
import 'package:pediagrow/shared/widgets/illustration_forest_footer.dart';
import 'package:pediagrow/shared/widgets/pedia_bottom_nav_bar.dart';
import 'package:pediagrow/shared/widgets/pedia_confirm_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final singleRecipe = ResepMpasiModel(
    id: 'resep_test_1',
    judul: 'Ikan Cakalang',
    kategoriUsia: '6-8 bulan',
    tanggal: '29 September 2026',
    bahan: const ['50 gr ikan cakalang'],
    caraMembuat: const ['Kukus ikan hingga matang'],
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StaffAuthService().currentStaffNotifier.value = StaffAccount(
      id: 'superadmin_1',
      name: 'Superadmin',
      email: 'superadmin@pediagrow.id',
      passwordHash: 'hash',
      role: StaffRole.superadmin,
      createdBy: 'system',
      createdAt: DateTime(2026, 1, 1),
    );
  });

  tearDown(() {
    StaffAuthService().currentStaffNotifier.value = null;
  });

  testWidgets(
    'Gambar 1 (1 menu): ilustrasi forest berada tepat di atas navbar dan tidak bergerak',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      ResepMpasiService().setRecipesForTesting([singleRecipe]);

      await tester.pumpWidget(
        const MaterialApp(home: DaftarResepMpasiAdminPage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Ikan Cakalang'), findsOneWidget);
      expect(find.byType(IllustrationForestFooter), findsOneWidget);
      expect(find.byType(PediaBottomNavBar), findsOneWidget);

      final forestBottomBefore = tester
          .getBottomLeft(find.byType(IllustrationForestFooter))
          .dy;
      final navbarTop = tester.getTopLeft(find.byType(PediaBottomNavBar)).dy;
      expect(forestBottomBefore, closeTo(navbarTop, 1.0));

      // Pastikan posisi forest tetap diam (tidak bergerak) saat layar di-drag
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -150));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final forestBottomAfter = tester
          .getBottomLeft(find.byType(IllustrationForestFooter))
          .dy;
      expect(forestBottomAfter, closeTo(forestBottomBefore, 0.5));
    },
  );

  testWidgets(
    'Banyak menu: ilustrasi forest berada di bawah seluruh daftar menu (tidak di belakang kartu)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final manyRecipes = List.generate(
        6,
        (i) => ResepMpasiModel(
          id: 'resep_many_$i',
          judul: 'Resep MPASI Ke-${i + 1}',
          kategoriUsia: '6-8 bulan',
          tanggal: '30 November 2026',
          bahan: const ['Bahan 1'],
          caraMembuat: const ['Langkah 1'],
        ),
      );
      ResepMpasiService().setRecipesForTesting(manyRecipes);

      await tester.pumpWidget(
        const MaterialApp(home: DaftarResepMpasiAdminPage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.scrollUntilVisible(
        find.byType(IllustrationForestFooter),
        300.0,
        scrollable: find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pump();

      final lastCardBottom = tester
          .getBottomLeft(find.text('Resep MPASI Ke-6'))
          .dy;
      final forestTop = tester
          .getTopLeft(find.byType(IllustrationForestFooter))
          .dy;
      expect(forestTop, greaterThanOrEqualTo(lastCardBottom));
    },
  );

  testWidgets(
    'Gambar 2 (0 menu / kosong): ilustrasi forest tetap tampil di atas navbar',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      ResepMpasiService().setRecipesForTesting(const []);

      await tester.pumpWidget(
        const MaterialApp(home: DaftarResepMpasiAdminPage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Belum ada resep MPASI'), findsOneWidget);
      expect(find.byType(IllustrationForestFooter), findsOneWidget);
      expect(find.byType(PediaBottomNavBar), findsOneWidget);

      final forestBottom = tester
          .getBottomLeft(find.byType(IllustrationForestFooter))
          .dy;
      final navbarTop = tester.getTopLeft(find.byType(PediaBottomNavBar)).dy;
      expect(forestBottom, closeTo(navbarTop, 1.0));
    },
  );

  testWidgets(
    'Hapus menu: tidak memunculkan dialog ganda saat tap cepat dan transisi bersih ke empty state',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      ResepMpasiService().setRecipesForTesting([singleRecipe]);

      await tester.pumpWidget(
        const MaterialApp(home: DaftarResepMpasiAdminPage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final deleteIcon = find.byIcon(Icons.delete_outline_rounded);
      expect(deleteIcon, findsOneWidget);

      // Tap tombol hapus dua kali cepat -> hanya boleh muncul 1 dialog konfirmasi
      await tester.tap(deleteIcon);
      await tester.tap(deleteIcon, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(PediaConfirmDialog), findsOneWidget);
      expect(find.text('Hapus Resep MPASI'), findsOneWidget);

      // Konfirmasi hapus -> menu terhapus dan muncul empty state dengan forest footer
      await tester.tap(find.text('Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(PediaConfirmDialog), findsNothing);
      expect(find.text('Ikan Cakalang'), findsNothing);
      expect(find.text('Belum ada resep MPASI'), findsOneWidget);
      expect(find.byType(IllustrationForestFooter), findsOneWidget);
    },
  );
}
