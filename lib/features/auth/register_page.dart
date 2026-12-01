import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/google_auth_service.dart';
import '../../core/services/user_service.dart';

import 'auth_choice_page.dart';
import 'lengkapi_profil_ibu_page.dart';
import 'login_page.dart';
import 'terms_page.dart';
import 'widgets/google_auth_dialog.dart';

/// Halaman Pendaftaran Akun Baru (Register Page) PediaGrow.
///
/// Spesifikasi:
/// 1. Khusus untuk role pengguna setelah klik "Daftar Akun Baru".
/// 2. Header (tombol kembali + judul "Daftar Akun Baru") TETAP DI ATAS (pinned 56dp).
///    - Tombol kembali: 12dp dari pinggir kiri.
///    - Judul: 12dp setelah tombol kembali, Lato Bold 20 (#000000).
/// 3. Ilustrasi keluarga (width: 247, height: 155).
/// 4. 4 TextFormField dengan label Lato 16 (#7F7F7F) + bintang merah (#B13535):
///    - Nama Pengguna (huruf saja)
///    - Email (valid Gmail)
///    - Kata Sandi (min 6 karakter, kombinasi huruf, angka, simbol)
///    - Konfirmasi Kata Sandi (harus cocok)
/// 5. Visual border: normal abu-abu, fokus biru (#3985E7), error merah (#B13535).
/// 6. Tombol "Daftar" (350x46, #3985E7, Lato Bold 20 putih).
/// 7. Pemisah "atau" (Lato 16, #C5C5C5).
/// 8. Tombol "Daftar dengan Google" (350x46, border, Lato Bold 20 #000000)
///    dengan dialog/bottom sheet pemilihan akun Google.
/// 9. Footer: Syarat & Ketentuan (menuju TermsPage) dan Masuk (menuju LoginPage).
/// 10. Seluruh batas konten berada 16dp dari pinggir kiri dan kanan layar.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  // Controller
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // FocusNode untuk visual border state & dismiss keyboard
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  // Toggle visibilitas kata sandi
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Loading state untuk tombol Google Sign-In (cegah double-tap)
  bool _isGoogleLoading = false;

  // Loading state saat proses daftar email/password
  bool _isLoading = false;

  // Mode validasi otomatis setelah tombol Daftar pertama kali ditekan
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    // Listener untuk memperbarui border fokus secara reaktif
    _nameFocus.addListener(() => setState(() {}));
    _emailFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
    _confirmPasswordFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() {
        _autoValidateMode = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    setState(() => _isLoading = true);

    final result = await UserService().registerWithEmail(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Gagal mendaftar.'),
          backgroundColor: const Color(0xFFDC2626),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Pendaftaran berhasil! Silakan lengkapi profil Bunda...',
        ),
        backgroundColor: Color(0xFF3985E7),
        duration: Duration(seconds: 2),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LengkapiProfilIbuPage()),
      (route) => false,
    );
  }

  /// Memulai alur Google Sign-In menggunakan [GoogleAuthService].
  /// Menampilkan native OS account picker — pengguna memilih akun Google
  /// yang terdaftar di perangkat mereka sendiri.
  Future<void> _handleGoogleSignIn() async {
    FocusScope.of(context).unfocus();

    if (_isGoogleLoading) return; // Cegah double-tap

    setState(() => _isGoogleLoading = true);

    try {
      final result = await GoogleAuthService().signIn();

      if (!mounted) return;

      if (result.isCancelled) {
        // Pengguna membatalkan dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Daftar dengan Google dibatalkan.',
              style: GoogleFonts.lato(color: Colors.white),
            ),
            backgroundColor: const Color(0xFF667781),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      if (!result.isSuccess) {
        showGoogleAuthErrorDialog(
          context,
          errorMessage: result.errorMessage ?? 'Gagal daftar dengan Google.',
          statusCode: result.statusCode,
        );
        return;
      }

      final account = result.account!;

      // Berhasil — tampilkan pesan sambutan lalu navigasi ke beranda
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Selamat datang, ${account.displayName ?? account.email}!',
            style: GoogleFonts.lato(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF3985E7),
          duration: const Duration(milliseconds: 1500),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LengkapiProfilIbuPage(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      showGoogleAuthErrorDialog(
        context,
        errorMessage: 'Gagal daftar dengan Google: $e',
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B1014) : Colors.white;
    final inputTextColor =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF1A2228);
    final dividerColor =
        isDark ? const Color(0xFF2C363D) : const Color(0xFFC5C5C5);
    final orTextColor =
        isDark ? const Color(0xFF8696A0) : const Color(0xFFC5C5C5);
    final googleButtonBg =
        isDark ? const Color(0xFF1A2228) : Colors.white;
    final googleButtonBorder =
        isDark ? const Color(0xFF2C363D) : const Color(0xFFD1D5DB);
    final googleButtonText =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000);
    final footerTextColor =
        isDark ? const Color(0xFFD1D7DB) : const Color(0xFF000000);

    final systemOverlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: bgColor,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    // Scaffold dengan resizeToAvoidBottomInset: true agar terdorong keyboard
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlay,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Scaffold(
          backgroundColor: bgColor,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Column(
              children: [
                // ---------------------------------------------------------------
                // HEADER TETAP BERADA PADA POSISI ATAS (56dp) - WARNA PERSIS DENGAN BACKGROUND
                // ---------------------------------------------------------------
                _buildFixedHeader(context, isDark, bgColor),

              // ---------------------------------------------------------------
              // KONTEN FORMULIR YANG DAPAT DI-SCROLL
              // ---------------------------------------------------------------
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _autoValidateMode,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),

                        // 1. Gambar Ilustrasi Keluarga Adaptif Light & Dark Mode (height 155, model 11/12 family_illustration)
                        Center(
                          child: SizedBox(
                            height: 155,
                            child: Image.asset(
                              isDark
                                  ? 'assets/images/register_family_dark.png'
                                  : 'assets/images/register_family.png',
                              cacheWidth: 720,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/images/register_family.png',
                                  cacheWidth: 720,
                                  fit: BoxFit.contain,
                                );
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 2. Field: Nama Pengguna
                        _buildFieldTitle('Nama Pengguna', isDark),
                        TextFormField(
                          key: const Key('name_field'),
                          controller: _nameController,
                          focusNode: _nameFocus,
                          keyboardType: TextInputType.name,
                          textInputAction: TextInputAction.next,
                          cursorColor: const Color(0xFF3985E7),
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: inputTextColor,
                          ),
                          decoration: _buildInputDecoration(
                            hintText: 'Masukkan nama lengkap anda',
                            isDark: isDark,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama pengguna wajib diisi';
                            }
                            // Harus huruf saja (spasi diperbolehkan)
                            final regex = RegExp(r'^[a-zA-Z\s]+$');
                            if (!regex.hasMatch(value.trim())) {
                              return 'Nama pengguna harus diisikan dengan huruf saja';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 18),

                        // 3. Field: Email
                        _buildFieldTitle('Email', isDark),
                        TextFormField(
                          key: const Key('email_field'),
                          controller: _emailController,
                          focusNode: _emailFocus,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          cursorColor: const Color(0xFF3985E7),
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: inputTextColor,
                          ),
                          decoration: _buildInputDecoration(
                            hintText: 'Masukkan email aktif anda',
                            isDark: isDark,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email wajib diisi';
                            }
                            final trimmed = value.trim();
                            // Format email valid dan harus domain Gmail
                            final gmailRegex = RegExp(
                              r'^[a-zA-Z0-9._%+-]+@gmail\.com$',
                            );
                            if (!gmailRegex.hasMatch(trimmed)) {
                              return 'Email harus berupa akun Gmail yang valid (@gmail.com)';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 18),

                        // 4. Field: Kata Sandi
                        _buildFieldTitle('Kata Sandi', isDark),
                        TextFormField(
                          key: const Key('password_field'),
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          cursorColor: const Color(0xFF3985E7),
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: inputTextColor,
                          ),
                          decoration: _buildInputDecoration(
                            hintText: 'Min. 6 karakter (huruf besar, kecil, angka, simbol)',
                            isDark: isDark,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: const Color(0xFF8696A0),
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Kata sandi wajib diisi';
                            }
                            if (value.length < 6) {
                              return 'Kata sandi minimal 6 karakter';
                            }
                            final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
                            final hasLower = RegExp(r'[a-z]').hasMatch(value);
                            final hasDigit = RegExp(r'[0-9]').hasMatch(value);
                            const specialChars =
                                r'''~!@#$%^&*_-+=`|(){}[]:;"'<>,.?/''';
                            final hasSpecial =
                                value.split('').any(specialChars.contains);

                            if (!hasUpper) {
                              return 'Kata sandi harus mengandung huruf kapital (A-Z)';
                            }
                            if (!hasLower) {
                              return 'Kata sandi harus mengandung huruf kecil (a-z)';
                            }
                            if (!hasDigit) {
                              return 'Kata sandi harus mengandung angka (0-9)';
                            }
                            if (!hasSpecial) {
                              return 'Kata sandi harus mengandung karakter khusus / simbol';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 18),

                        // 5. Field: Konfirmasi Kata Sandi
                        _buildFieldTitle('Konfirmasi Kata Sandi', isDark),
                        TextFormField(
                          key: const Key('confirm_password_field'),
                          controller: _confirmPasswordController,
                          focusNode: _confirmPasswordFocus,
                          obscureText: _obscureConfirmPassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _handleRegister(),
                          cursorColor: const Color(0xFF3985E7),
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: inputTextColor,
                          ),
                          decoration: _buildInputDecoration(
                            hintText: 'Ulangi kata sandi yang dimasukkan',
                            isDark: isDark,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: const Color(0xFF8696A0),
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword =
                                      !_obscureConfirmPassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Konfirmasi kata sandi wajib diisi';
                            }
                            if (value != _passwordController.text) {
                              return 'Konfirmasi kata sandi tidak cocok dengan kata sandi';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 28),

                        // 6. Tombol Daftar (weight/width 350, height 46)
                        Center(
                          child: SizedBox(
                            width: math.min(
                              350.0,
                              MediaQuery.of(context).size.width - 32,
                            ),
                            height: 46.0,
                            child: ElevatedButton(
                              key: const Key('register_button'),
                              onPressed: _isLoading ? null : _handleRegister,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF3985E7),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(26),
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Daftar',
                                  style: GoogleFonts.lato(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFFFFFFF),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 7. Garis Pemisah "atau"
                        Center(
                          child: SizedBox(
                            width: math.min(
                              350.0,
                              MediaQuery.of(context).size.width - 32,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: dividerColor,
                                    thickness: 1.0,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Text(
                                    'atau',
                                    style: GoogleFonts.lato(
                                      fontSize: 16,
                                      fontWeight: FontWeight.normal,
                                      color: orTextColor,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: dividerColor,
                                    thickness: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 8. Tombol Daftar dengan Google (weight/width 350, height 46)
                        Center(
                          child: SizedBox(
                            width: math.min(
                              350.0,
                              MediaQuery.of(context).size.width - 32,
                            ),
                            height: 46.0,
                            child: OutlinedButton(
                              key: const Key('google_register_button'),
                              // Gunakan _handleGoogleSignIn() yang real; nonaktifkan saat loading
                              onPressed: _isGoogleLoading
                                  ? null
                                  : _handleGoogleSignIn,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0,
                                ),
                                backgroundColor: googleButtonBg,
                                foregroundColor: googleButtonText,
                                side: BorderSide(
                                  color: googleButtonBorder,
                                  width: 1.0,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(26),
                                ),
                              ),
                              child: _isGoogleLoading
                                  // Loading spinner saat menunggu Google account picker
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Color(0xFF3985E7),
                                            ),
                                      ),
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const _GoogleGLogo(size: 24),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Daftar dengan Google',
                                            style: GoogleFonts.lato(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: googleButtonText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // 9. Teks Syarat & Ketentuan
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                            ),
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  height: 1.4,
                                  fontWeight: FontWeight.normal,
                                  color: footerTextColor,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Dengan mendaftar anda telah membaca dan menyetujui ',
                                  ),
                                  TextSpan(
                                    text: 'Syarat & Ketentuan',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF3985E7),
                                      fontWeight: FontWeight.bold,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => const TermsPage(),
                                          ),
                                        );
                                      },
                                  ),
                                  const TextSpan(text: ' dari Tim PediaGrow'),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 10. Teks Sudah memiliki Akun? Masuk
                        Center(
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                                color: footerTextColor,
                              ),
                              children: [
                                const TextSpan(text: 'Sudah memiliki Akun? '),
                                TextSpan(
                                  text: 'Masuk',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    color: const Color(0xFF3985E7),
                                    fontWeight: FontWeight.bold,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const LoginPage(),
                                        ),
                                      );
                                    },
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  }

  /// Header yang TETAP BERADA PADA POSISI ATAS (56dp) saat konten di-scroll.
  /// Warna headerBg disamakan persis 100% dengan background halaman di bawahnya.
  Widget _buildFixedHeader(BuildContext context, bool isDark, Color headerBg) {
    final headerTextColor =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000);

    return Container(
      height: 56.0,
      color: headerBg,
      padding: const EdgeInsets.only(left: 12.0, right: 12.0),
      child: Row(
        children: [
          // Button back terletak 12dp dari pinggir kiri layar
          GestureDetector(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const AuthChoicePage()),
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Icon(Icons.arrow_back, color: headerTextColor, size: 24),
            ),
          ),
          // Nama halaman terletak 12dp setelah button back
          const SizedBox(width: 12.0),
          Text(
            'Daftar Akun Baru',
            style: GoogleFonts.lato(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: headerTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// Judul setiap TextFormField (Lato reguler 16 #7F7F7F) + bintang merah (#B13535).
  Widget _buildFieldTitle(String label, bool isDark) {
    final titleColor =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: RichText(
        text: TextSpan(
          text: label,
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.normal,
            color: titleColor,
          ),
          children: [
            TextSpan(
              text: '*',
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.normal,
                color: const Color(0xFFDC2626),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dekorasi TextFormField:
  /// - Bentuk: Kotak (OutlineInputBorder) dengan radius 10dp
  /// - Normal: border abu-abu (#CBD5E1 / #2C363D di dark mode)
  /// - Fokus: border biru (#3985E7)
  /// - Error: border merah (#DC2626) + pesan error #DC2626
  InputDecoration _buildInputDecoration({
    required String hintText,
    required bool isDark,
    Widget? suffixIcon,
  }) {
    final fillColor = isDark ? const Color(0xFF1A2228) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF2C363D) : const Color(0xFFD1D7DB);

    return InputDecoration(
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintText: hintText,
      hintStyle: GoogleFonts.lato(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: const Color(0xFF8696A0),
      ),
      suffixIcon: suffixIcon,
      // Border normal (kotak dengan corner radius 10)
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor),
      ),
      // Border saat fokus (biru #3985E7)
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF3985E7), width: 1.5),
      ),
      // Border saat error (merah #DC2626)
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2.0),
      ),
      // Pesan error di bawah dengan warna #DC2626
      errorStyle: GoogleFonts.lato(
        color: const Color(0xFFDC2626),
        fontSize: 13,
        height: 1.25,
      ),
    );
  }
}

/// Logo 'G' Google resmi saat ini dengan 4 warna (Biru, Merah, Kuning, Hijau).
class _GoogleGLogo extends StatelessWidget {
  final double size;

  const _GoogleGLogo({this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: const _GoogleGLogoPainter(),
    );
  }
}

class _GoogleGLogoPainter extends CustomPainter {
  const _GoogleGLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    // 1. Biru (#4285F4) - Palang horizontal dan lengkungan kanan
    final paintBlue = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final pathBlue = Path()
      ..moveTo(23.75, 12.27)
      ..cubicTo(23.75, 11.57, 23.69, 10.87, 23.56, 10.2)
      ..lineTo(12.0, 10.2)
      ..lineTo(12.0, 14.71)
      ..lineTo(18.6, 14.71)
      ..cubicTo(18.31, 16.23, 17.46, 17.53, 16.2, 18.39)
      ..lineTo(16.2, 21.44)
      ..lineTo(20.08, 21.44)
      ..cubicTo(22.35, 19.35, 23.75, 16.27, 23.75, 12.27)
      ..close();
    canvas.drawPath(pathBlue, paintBlue);

    // 2. Hijau (#34A853) - Lengkungan bawah
    final paintGreen = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.fill;
    final pathGreen = Path()
      ..moveTo(12.0, 24.0)
      ..cubicTo(15.24, 24.0, 17.95, 22.92, 19.93, 21.09)
      ..lineTo(16.05, 18.04)
      ..cubicTo(14.97, 18.76, 13.6, 19.2, 12.0, 19.2)
      ..cubicTo(8.88, 19.2, 6.23, 17.1, 5.28, 14.27)
      ..lineTo(1.25, 14.27)
      ..lineTo(1.25, 17.42)
      ..cubicTo(3.26, 21.36, 7.33, 24.0, 12.0, 24.0)
      ..close();
    canvas.drawPath(pathGreen, paintGreen);

    // 3. Kuning (#FBBC05) - Lengkungan kiri
    final paintYellow = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.fill;
    final pathYellow = Path()
      ..moveTo(5.28, 14.27)
      ..cubicTo(5.03, 13.55, 4.9, 12.78, 4.9, 12.0)
      ..cubicTo(4.9, 11.22, 5.03, 10.45, 5.28, 9.73)
      ..lineTo(5.28, 6.58)
      ..lineTo(1.25, 6.58)
      ..cubicTo(0.45, 8.18, 0.0, 9.99, 0.0, 12.0)
      ..cubicTo(0.0, 14.01, 0.45, 15.82, 1.25, 17.42)
      ..lineTo(5.28, 14.27)
      ..close();
    canvas.drawPath(pathYellow, paintYellow);

    // 4. Merah (#EA4335) - Lengkungan atas
    final paintRed = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.fill;
    final pathRed = Path()
      ..moveTo(12.0, 4.75)
      ..cubicTo(13.77, 4.75, 15.35, 5.36, 16.6, 6.55)
      ..lineTo(20.02, 3.13)
      ..cubicTo(17.95, 1.19, 15.24, 0.0, 12.0, 0.0)
      ..cubicTo(7.33, 0.0, 3.26, 2.64, 1.25, 6.58)
      ..lineTo(5.28, 9.73)
      ..cubicTo(6.23, 6.9, 8.88, 4.75, 12.0, 4.75)
      ..close();
    canvas.drawPath(pathRed, paintRed);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
