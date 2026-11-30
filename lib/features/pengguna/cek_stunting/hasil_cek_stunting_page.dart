import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/services/child_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../shared/widgets/illustration_forest_footer.dart';
import '../../../shared/widgets/pedia_bottom_nav_bar.dart';
import '../beranda/beranda_page.dart';
import '../konsultasi/daftar_dokter_page.dart';
import 'form_cek_stunting_page.dart';
import 'preview_hasil_cek_stunting_page.dart';
import 'widgets/cek_stunting_form_widgets.dart';

/// Halaman Hasil Cek Stunting PediaGrow.
///
/// Menyajikan hasil analisis Random Forest & GridSearchCV dalam tata letak
/// seragam dengan [FormCekStuntingPage]: header putih bersih, hero banner
/// profil anak, ringkasan field standar (`borderRadius: 12`), kartu
/// status prediksi yang eye-catching, rekomendasi, dan tombol cetak PDF.
class HasilCekStuntingPage extends StatelessWidget {
  final StuntingAnalysisResult result;
  final String namaAnak;
  final String jenisKelamin;
  final String usiaDeskripsi;
  final double beratBadanSekarang;
  final double tinggiBadanSekarang;
  final bool isAsiEksklusif;
  final String tanggalPemeriksaan;
  final String tanggalLahir;
  final String beratBadanLahir;
  final String tinggiBadanLahir;

  // Palet Warna Resmi PediaGrow
  static const Color colorPrimaryBlue = CekStuntingPalette.primaryBlue;
  static const Color colorTealGreen = CekStuntingPalette.tealGreen;
  static const Color colorDangerRed = CekStuntingPalette.dangerDarkRed;
  static const Color colorAccentLime = Color(0xFFB2CC08);
  static const Color colorTextBlack = Color(0xFF000000);

  const HasilCekStuntingPage({
    super.key,
    required this.result,
    required this.namaAnak,
    required this.jenisKelamin,
    required this.usiaDeskripsi,
    required this.beratBadanSekarang,
    required this.tinggiBadanSekarang,
    required this.isAsiEksklusif,
    required this.tanggalPemeriksaan,
    this.tanggalLahir = '22/05/2025',
    this.beratBadanLahir = '2.9',
    this.tinggiBadanLahir = '50',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Pengguna telah melakukan cek stunting, tandai agar notifikasi pengingat otomatis terjadwal
    NotificationService().markStuntingCheckedThisMonth();

    final bool isNormal = result.status == StuntingStatus.normal;
    final String predictionText = isNormal ? 'TIDAK STUNTING' : 'STUNTING';
    final Color predictionBgColor = isNormal ? colorTealGreen : colorDangerRed;
    final matchedChild = ChildService().activeChild;

    return Scaffold(
      backgroundColor: CekStuntingPalette.scaffoldBg(isDark),
      bottomNavigationBar: const PediaBottomNavBar(selectedIndex: -1),
      body: Column(
        children: [
          // 1. Header Tetap Putih Bersih (56 dp + SafeArea top)
          CekStuntingTopAppBar(
            title: 'Cek Stunting',
            isDark: isDark,
            onBack: () => Navigator.of(context).maybePop(),
          ),

          // 2. Konten Utama Scrollable agar bebas overflow pada layar kecil
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Banner Profil Anak
                  CekStuntingHeroSection(
                    child: matchedChild?.name == namaAnak ? matchedChild : null,
                    childName: 'Ananda $namaAnak',
                    gender: jenisKelamin,
                    ageText: usiaDeskripsi,
                    showGenderChip: false,
                    badgeLabel: 'Skrining AI • Selesai',
                    headline: 'Hasil Analisis Stunting',
                    subtitle:
                        'Berikut ringkasan pengukuran si Kecil dan hasil skrining dari Pego.',
                    isDark: isDark,
                  ),

                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card Hasil Prediksi Klasifikasi Random Forest (Tampil Menonjol)
                        _buildPredictionResultCard(
                          predictionText: predictionText,
                          backgroundColor: predictionBgColor,
                          isNormal: isNormal,
                          isDark: isDark,
                        ),

                        const SizedBox(height: 14),

                        // Warning / Information Box dengan Border Dashed #B2CC08
                        _buildWarningInformationBox(isDark),

                        const SizedBox(height: 16),

                        // Card Informasi Hasil Pemeriksaan (Field Seragam)
                        _buildExaminationInfoCard(isDark),

                        const SizedBox(height: 16),

                        // Card Rekomendasi Pencegahan Stunting
                        _buildRecommendationCard(context, isNormal, isDark),

                        const SizedBox(height: 20),

                        // Dua Tombol Action Horizontal: Cetak Hasil & Selesai
                        _buildActionButtons(context, isDark),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Ilustrasi Footer Landscape (Menempel ke Nav Bar)
                  const IllustrationForestFooter(fit: BoxFit.fitWidth),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. CARD INFORMASI HASIL PEMERIKSAAN (FIELD SERAGAM)
  // ===========================================================================
  Widget _buildExaminationInfoCard(bool isDark) {
    final String displayBeratSekarang = beratBadanSekarang % 1 == 0
        ? beratBadanSekarang.toInt().toString()
        : beratBadanSekarang.toStringAsFixed(1);

    final String displayTinggiSekarang = tinggiBadanSekarang % 1 == 0
        ? tinggiBadanSekarang.toInt().toString()
        : tinggiBadanSekarang.toStringAsFixed(1);

    final isGirl = jenisKelamin.toLowerCase().contains('perempuan');
    final genderColor = isGirl
        ? (isDark ? const Color(0xFFFB7185) : const Color(0xFFEC4899))
        : (isDark ? const Color(0xFF38BDF8) : colorPrimaryBlue);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CekStuntingPalette.cardBg(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: CekStuntingPalette.cardBorder(isDark),
          width: 1.0,
        ),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CekStuntingSectionHeader(
            icon: Icons.fact_check_outlined,
            title: 'Ringkasan Data Pemeriksaan',
            badgeText: 'Tersimpan',
            accentColor: colorPrimaryBlue,
            badgeBgColor: isDark
                ? const Color(0xFF141C22)
                : const Color(0xFFF1F5F9),
            badgeTextColor: CekStuntingPalette.textMuted(isDark),
            isDark: isDark,
          ),
          const SizedBox(height: 14),

          // 1. Nama Lengkap
          CekStuntingReadOnlyField(
            label: 'Nama Lengkap',
            value: namaAnak,
            prefixIcon: Icons.person_outline_rounded,
            isDark: isDark,
          ),
          const SizedBox(height: 12),

          // 2. Jenis Kelamin
          CekStuntingReadOnlyField(
            label: 'Jenis Kelamin',
            value: jenisKelamin,
            prefixIcon: isGirl ? Icons.female_rounded : Icons.male_rounded,
            prefixIconColor: genderColor,
            isDark: isDark,
          ),
          const SizedBox(height: 12),

          // 3 & 4. Tanggal Lahir & Tanggal Cek Stunting
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: CekStuntingReadOnlyField(
                  label: 'Tanggal Lahir',
                  value: tanggalLahir,
                  suffixIcon: Icons.calendar_month_outlined,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CekStuntingReadOnlyField(
                  label: 'Tanggal Cek Stunting',
                  value: tanggalPemeriksaan,
                  suffixIcon: Icons.calendar_month_outlined,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 5 & 6. Berat & Tinggi Badan Saat Lahir
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: CekStuntingReadOnlyField(
                  label: 'Berat Badan Saat Lahir',
                  value: beratBadanLahir,
                  unit: 'kg',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CekStuntingReadOnlyField(
                  label: 'Tinggi Badan Saat Lahir',
                  value: tinggiBadanLahir,
                  unit: 'cm',
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 7 & 8. Berat & Tinggi Badan Sekarang
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: CekStuntingReadOnlyField(
                  label: 'Berat Badan Sekarang',
                  value: displayBeratSekarang,
                  unit: 'kg',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CekStuntingReadOnlyField(
                  label: 'Tinggi Badan Sekarang',
                  value: displayTinggiSekarang,
                  unit: 'cm',
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 9. Pertanyaan Pemberian ASI Penuh
          CekStuntingFieldLabel(
            label:
                'Apakah hingga saat ini si kecil mendapatkan ASI secara penuh?',
            isDark: isDark,
          ),
          const SizedBox(height: 8),
          CekStuntingAsiSelector(
            value: isAsiEksklusif,
            isDark: isDark,
            readOnly: true,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. WARNING / INFORMATION BOX (BORDER DASHED #B2CC08)
  // ===========================================================================
  Widget _buildWarningInformationBox(bool isDark) {
    return CustomPaint(
      painter: DashedRectPainter(
        color: isDark ? const Color(0xFFEAB308) : colorAccentLime,
        strokeWidth: 1.6,
        gap: 4.0,
        dashLength: 7.0,
        borderRadius: 14.0,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF713F12).withValues(alpha: 0.14)
              : const Color(0xFFFEFCE8).withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          'Hasil cek stunting tidak akurat 100%. Berdasarkan data anda, Pego berhasil memprediksi bahwa si kecil:',
          textAlign: TextAlign.center,
          style: GoogleFonts.lato(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CekStuntingPalette.textPrimary(isDark),
            height: 1.4,
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. CARD HASIL PREDIKSI (DYNAMIC RANDOM FOREST)
  // ===========================================================================
  Widget _buildPredictionResultCard({
    required String predictionText,
    required Color backgroundColor,
    required bool isNormal,
    required bool isDark,
  }) {
    final List<Color> gradientColors = isNormal
        ? const [Color(0xFF3CC3A6), Color(0xFF0D9488)]
        : const [Color(0xFFDC2626), Color(0xFFB13535)];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: backgroundColor.withValues(alpha: 0.32),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isNormal
                    ? Icons.verified_rounded
                    : Icons.warning_amber_rounded,
                color: Colors.white,
                size: 24,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  predictionText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lato(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Keyakinan Model ${(result.confidenceProbability * 100).toStringAsFixed(1)}% • Z-Score TB/U ${result.zScoreHeightForAge.toStringAsFixed(2)} SD',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. CARD REKOMENDASI PENCEGAHAN STUNTING
  // ===========================================================================
  Widget _buildRecommendationCard(
    BuildContext context,
    bool isNormal,
    bool isDark,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: CekStuntingPalette.cardBg(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CekStuntingPalette.cardBorder(isDark)),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card Biru PediaGrow
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  CekStuntingPalette.brandBlue,
                  CekStuntingPalette.primaryBlue,
                ],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(17),
                topRight: Radius.circular(17),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Rekomendasi',
                  style: GoogleFonts.lato(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // Body Card dengan Rekomendasi Berpoin
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upaya yang bisa dilakukan untuk pencegahan stunting yaitu :',
                  style: GoogleFonts.lato(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: CekStuntingPalette.textPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 8),
                _buildRecommendationBullet(
                  'Pemberian pola asuh yang tepat',
                  isDark,
                ),
                _buildRecommendationBullet(
                  'Memberikan MPASI yang optimal',
                  isDark,
                ),
                _buildRecommendationBullet(
                  'Mengobati penyakit yang dialami anak',
                  isDark,
                ),
                _buildRecommendationBullet(
                  'Perbaikan kebersihan lingkungan',
                  isDark,
                ),
                _buildRecommendationBullet(
                  'Menerapkan hidup bersih keluarga',
                  isDark,
                ),
                if (!isNormal) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DaftarDokterPage(),
                        ),
                      );
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Konsultasikan dengan dokter',
                            style: GoogleFonts.lato(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? const Color(0xFF60A5FA)
                                  : colorPrimaryBlue,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : colorPrimaryBlue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationBullet(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5, right: 8),
            child: Icon(
              Icons.check_circle_rounded,
              size: 14,
              color: CekStuntingPalette.tealGreen,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.lato(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFD1D7DB)
                    : const Color(0xFF1E293B),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. ACTION BUTTONS: CETAK HASIL & SELESAI
  // ===========================================================================
  Widget _buildActionButtons(BuildContext context, bool isDark) {
    return Row(
      children: [
        // Tombol Cetak Hasil
        Expanded(
          child: SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PreviewHasilCekStuntingPage(
                      result: result,
                      namaAnak: namaAnak,
                      jenisKelamin: jenisKelamin,
                      tanggalLahir: tanggalLahir,
                      tanggalPemeriksaan: tanggalPemeriksaan,
                      beratBadanLahir: beratBadanLahir,
                      tinggiBadanLahir: tinggiBadanLahir,
                      beratBadanSekarang: beratBadanSekarang,
                      tinggiBadanSekarang: tinggiBadanSekarang,
                      isAsiEksklusif: isAsiEksklusif,
                      usiaDeskripsi: usiaDeskripsi,
                    ),
                  ),
                );
              },
              icon: Icon(
                Icons.print_outlined,
                size: 18,
                color: isDark ? const Color(0xFF60A5FA) : colorPrimaryBlue,
              ),
              label: Text(
                'Cetak Hasil',
                style: GoogleFonts.lato(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? const Color(0xFF60A5FA) : colorPrimaryBlue,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor:
                    isDark ? const Color(0xFF1A2228) : Colors.white,
                side: const BorderSide(color: colorPrimaryBlue, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Tombol Selesai
        Expanded(
          child: SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const BerandaPage()),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorPrimaryBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                'Selesai',
                style: GoogleFonts.lato(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// CUSTOM PAINTER: DASHED ROUNDED RECTANGLE BORDER
// =============================================================================
class DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dashLength;
  final double borderRadius;

  DashedRectPainter({
    required this.color,
    this.strokeWidth = 2.0,
    this.gap = 4.0,
    this.dashLength = 6.0,
    this.borderRadius = 12.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(borderRadius),
    );

    final Path path = Path()..addRRect(rrect);
    final ui.PathMetric metric = path.computeMetrics().first;

    double distance = 0.0;
    while (distance < metric.length) {
      final double end = (distance + dashLength < metric.length)
          ? distance + dashLength
          : metric.length;
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance += dashLength + gap;
    }
  }

  @override
  bool shouldRepaint(covariant DashedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.borderRadius != borderRadius;
  }
}
