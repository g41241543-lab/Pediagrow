import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pediagrow/features/pmik_superadmin/profil/hak_akses/tambah_pmik_akses_page.dart';

void main() {
  group('TambahPmikAksesPage password field tests', () {
    testWidgets('renders Kata Sandi Akun PMIK card with default value and visibility toggle',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: TambahPmikAksesPage(
            createdByEmail: 'superadmin@pediagrow.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kata Sandi Akun PMIK'), findsOneWidget);
      expect(find.text('Masukkan kata sandi PMIK'), findsOneWidget);

      final passwordFieldFinder = find.widgetWithText(
        TextFormField,
        'PmikPassword123!',
      );
      expect(passwordFieldFinder, findsOneWidget);

      EditableText editable = tester.widget(
        find.descendant(
          of: passwordFieldFinder,
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      editable = tester.widget(
        find.descendant(
          of: passwordFieldFinder,
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('validates empty and short password on Simpan', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: TambahPmikAksesPage(
            createdByEmail: 'superadmin@pediagrow.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final passwordField = find.widgetWithText(
        TextFormField,
        'PmikPassword123!',
      );
      await tester.enterText(passwordField, '');
      await tester.pump();

      final listScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;

      await tester.scrollUntilVisible(
        find.text('Simpan'),
        300,
        scrollable: listScrollable,
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Kata sandi akun PMIK wajib diisi'),
        -300,
        scrollable: listScrollable,
      );
      expect(find.text('Kata sandi akun PMIK wajib diisi'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Masukkan kata sandi PMIK'),
        '12345',
      );
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Simpan'),
        300,
        scrollable: listScrollable,
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Minimal 6 karakter'),
        -300,
        scrollable: listScrollable,
      );
      expect(find.text('Minimal 6 karakter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
