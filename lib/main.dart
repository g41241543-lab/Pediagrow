import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'features/splash/splash_page.dart';

import 'core/services/local_push_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/session_service.dart';
import 'core/services/staff_auth_service.dart';
import 'core/services/superadmin_notification_service.dart';
import 'core/services/theme_service.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Pastikan seluruh font dimuat dari aset lokal (assets/google_fonts/) tanpa mengunduh dari internet.
  GoogleFonts.config.allowRuntimeFetching = false;

  // ── Fase 1: Inisialisasi WAJIB sebelum UI muncul ──────────────────────────
  // Firebase harus selesai terlebih dahulu (prasyarat semua service lainnya).
  await Firebase.initializeApp();

  // ThemeService dan SessionService hanya membaca SharedPreferences (lokal, cepat).
  // Sekaligus pre-load font utama dari asset lokal (assets/google_fonts/) agar frame 1 bebas jeda.
  await Future.wait([
    ThemeService().init(),
    SessionService().init(),
    GoogleFonts.pendingFonts([
      GoogleFonts.lato(),
      GoogleFonts.lato(fontWeight: FontWeight.bold),
      GoogleFonts.baloo2(fontWeight: FontWeight.bold),
    ]),
  ]);

  // Mengatur status bar transparan dan ikon gelap agar menyatu dengan background putih
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const MyApp());

  // ── Fase 2: Background init setelah UI sudah tampil ───────────────────────
  // ensureSuperadminSeeded hanya perlu berjalan sekali setelah setup awal.
  // Jalankan di background agar tidak memblokir startup.
  StaffAuthService().ensureSuperadminSeeded().catchError((Object e) {
    debugPrint('[main] ensureSuperadminSeeded error: $e');
  });

  // Service notifikasi (hanya baca local storage) — tidak perlu blocking.
  Future.wait([
    LocalPushService().init(),
    NotificationService().init(),
    SuperadminNotificationService().init(),
  ]).catchError((Object e) {
    debugPrint('[main] background notification init error: $e');
    return <void>[];
  });
}


class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    SessionService().handleAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeService().themeModeNotifier,
        StaffAuthService().currentStaffNotifier,
      ]),
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: SessionService.navigatorKey,
          scaffoldMessengerKey: SessionService.scaffoldMessengerKey,
          title: 'PediaGrow',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeService().flutterThemeMode,
          theme: ThemeService.lightTheme,
          darkTheme: ThemeService.darkTheme,
          scrollBehavior: const _AppScrollBehavior(),
          home: const SplashPage(
            animationDuration: Duration(milliseconds: 5000),
          ),
        );
      },
    );
  }
}

/// Menjamin seluruh halaman aplikasi bebas dari efek ketarik (overscroll stretch Android 12+)
/// dan efek membal/lentur (bouncing iOS), menerapkan clamping physics yang tegas secara konsisten.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}
