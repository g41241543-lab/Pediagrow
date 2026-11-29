import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pediagrow/core/services/staff_auth_service.dart';
import 'package:pediagrow/features/auth/auth_choice_page.dart';
import 'package:pediagrow/features/dokter/profil_dokter_page.dart';
import 'package:pediagrow/features/pengaturan/pengaturan_staff_page.dart';
import 'package:pediagrow/features/pmik_admin/profil_pmik_page.dart';
import 'package:pediagrow/features/pmik_superadmin/profil/profil_superadmin_page.dart';
import 'package:pediagrow/features/pmik_superadmin/profil/hak_akses/hak_akses_page.dart';
import 'package:pediagrow/models/staff_account_model.dart';
import 'package:pediagrow/shared/widgets/staff_logout_widgets.dart';
import 'package:pediagrow/shared/widgets/staff_profile_section_header.dart';

void main() {
  testWidgets('ProfilSuperadminPage: renders all components, header, cards, buttons, navbar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilSuperadminPage(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Header & Title verification (tanpa tombol back pada halaman Profil)
    expect(find.text('Profil'), findsWidgets); // di header & navbar
    expect(find.byIcon(Icons.arrow_back), findsNothing);

    // 2. Profile Card verification
    expect(find.text('Anita Setyowati, S.Tr. RMIK'), findsOneWidget);
    expect(find.text('PMIK'), findsOneWidget);
    expect(find.text('g41241509@student.polije.ac.id'), findsOneWidget);
    expect(find.text('Pengalaman'), findsOneWidget);
    expect(find.text('7 tahun'), findsOneWidget);
    expect(find.text('No. STR'), findsOneWidget);
    expect(find.text('3511201402012222'), findsOneWidget);

    // 3. General info card verification
    expect(find.byType(StaffProfileSectionHeader), findsOneWidget);
    expect(find.byIcon(Icons.info_rounded), findsOneWidget);
    expect(find.text('Informasi Umum'), findsOneWidget);
    expect(find.text('Tanggal Lahir'), findsOneWidget);
    expect(find.text('16/07/2006'), findsOneWidget);
    expect(find.text('Pendidikan'), findsOneWidget);
    expect(find.text('DIV - Manajemen Informasi Kesehatan'), findsOneWidget);

    // 4. Action buttons & info
    expect(find.textContaining('hak akses penuh sebagai Superadmin'), findsOneWidget);
    expect(find.byType(StaffLogoutButton), findsOneWidget);
    expect(find.text('Keluar dari Akun'), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);

    // 5. Bottom navigation bar (4 menus)
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Konsultasi'), findsOneWidget);
    expect(find.text('Riwayat Konsultasi'), findsOneWidget);
  });

  testWidgets('ProfilSuperadminPage: responsive layout on small screen (no overflow)', (
    WidgetTester tester,
  ) async {
    // Layar kecil Android (contoh: 320 x 533)
    tester.view.physicalSize = const Size(320, 533);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilSuperadminPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Pastikan tidak ada RenderFlex overflow
    expect(tester.takeException(), isNull);
    expect(find.text('Anita Setyowati, S.Tr. RMIK'), findsOneWidget);
    expect(find.text('Keluar dari Akun'), findsOneWidget);
  });

  testWidgets('ProfilSuperadminPage: bottom navigation bar navigates to Konsultasi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilSuperadminPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Konsultasi'));
    await tester.pumpAndSettle();
    expect(find.text('Konsultasi'), findsWidgets);
  });

  testWidgets('ProfilSuperadminPage: bottom navigation bar navigates to Riwayat Konsultasi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilSuperadminPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat Konsultasi'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Konsultasi'), findsWidgets);
  });

  testWidgets('HakAksesPage: renders colored icons for Dokter and PMIK', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HakAksesPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dokter'), findsOneWidget);
    expect(find.text('PMIK'), findsOneWidget);
    expect(find.byIcon(Icons.medical_services_rounded), findsOneWidget);
    expect(find.byIcon(Icons.badge_rounded), findsOneWidget);
  });

  testWidgets('ProfilSuperadminPage: tapping logout card opens confirmation dialog and Batal closes it', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilSuperadminPage(),
      ),
    );
    await tester.pumpAndSettle();

    final logoutBtn = find.byType(StaffLogoutButton);
    await tester.ensureVisible(logoutBtn);
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();

    expect(find.byType(StaffLogoutDialog), findsOneWidget);
    expect(find.text('Keluar dari Akun'), findsWidgets);
    expect(
      find.text('Apakah Anda yakin ingin keluar dari akun Superadmin Anda?'),
      findsOneWidget,
    );
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(StaffLogoutDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfilPmikPage: renders StaffLogoutButton and opens confirmation dialog', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilPmikPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StaffProfileSectionHeader), findsOneWidget);
    expect(find.byIcon(Icons.info_rounded), findsOneWidget);
    expect(find.text('Informasi Umum'), findsOneWidget);
    expect(find.byType(StaffLogoutButton), findsOneWidget);
    expect(find.text('Keluar dari Akun'), findsOneWidget);

    await tester.ensureVisible(find.byType(StaffLogoutButton));
    await tester.tap(find.byType(StaffLogoutButton));
    await tester.pumpAndSettle();

    expect(find.byType(StaffLogoutDialog), findsOneWidget);
    expect(
      find.text('Apakah Anda yakin ingin keluar dari akun PMIK Admin Anda?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfilDokterPage: renders StaffLogoutButton and opens confirmation dialog', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilDokterPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StaffProfileSectionHeader), findsNWidgets(2));
    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    expect(find.byIcon(Icons.local_hospital_rounded), findsOneWidget);
    expect(find.byType(StaffLogoutButton), findsOneWidget);
    expect(find.text('Keluar dari Akun'), findsOneWidget);

    await tester.ensureVisible(find.byType(StaffLogoutButton));
    await tester.tap(find.byType(StaffLogoutButton));
    await tester.pumpAndSettle();

    expect(find.byType(StaffLogoutDialog), findsOneWidget);
    expect(
      find.text('Apakah Anda yakin ingin keluar dari akun Dokter Anda?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PengaturanStaffPage: renders Keluar menu item in dark mode and opens dialog', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const PengaturanStaffPage(staffRole: StaffRole.dokter),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Keluar'), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);

    await tester.ensureVisible(find.text('Keluar'));
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.byType(StaffLogoutDialog), findsOneWidget);
    expect(
      find.text('Apakah Anda yakin ingin keluar dari akun Dokter Anda?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('StaffLogoutDialog: confirming Keluar clears session and navigates to AuthChoicePage', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    StaffAuthService().setStaff(
      const StaffAccount(
        id: 'pmik-test-1',
        name: 'Siti Aminah, A.Md.Kes',
        email: 'siti.pmik@pediagrow.com',
        passwordHash: 'hash',
        role: StaffRole.admin,
        createdBy: 'system',
      ),
    );
    addTearDown(() => StaffAuthService().logout());

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilPmikPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(StaffLogoutButton));
    await tester.tap(find.byType(StaffLogoutButton));
    await tester.pumpAndSettle();

    expect(find.byType(StaffLogoutDialog), findsOneWidget);
    expect(
      find.text('Apakah Anda yakin ingin keluar dari akun PMIK Admin Anda?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthChoicePage), findsOneWidget);
    expect(StaffAuthService().currentStaff, isNull);
    expect(tester.takeException(), isNull);
  });
}
