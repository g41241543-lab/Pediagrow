import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../../models/child_model.dart';
import '../../../../../../models/resume_medis_model.dart';
import '../../../../../../models/user_model.dart';
import '../../../../../../shared/widgets/child_avatar.dart';
import '../../../../../../shared/widgets/child_live_avatar.dart';
import '../../../../../../shared/widgets/doctor_live_avatar.dart';

/// Halaman Detail Resume Medis versi PMIK (read-only).
///
/// PMIK hanya dapat melihat data resume medis.
/// Tidak ada tombol Hapus, Edit, atau mode pengeditan apa pun.
class DetailResumeMedisPage extends StatelessWidget {
  final ResumeMedisModel resume;
  final ChildModel? child;
  final UserModel? parentUser;

  const DetailResumeMedisPage({
    super.key,
    required this.resume,
    this.child,
    this.parentUser,
  });

  static const Color _colorPrimaryBlue = Color(0xFF2A85FF);

  bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  Color _colorTextBlack(BuildContext context) =>
      _isDark(context) ? const Color(0xFFE9EDEF) : const Color(0xFF1A2228);
  Color _colorLabelGrey(BuildContext context) =>
      _isDark(context) ? const Color(0xFF8696A0) : const Color(0xFF667781);
  Color _colorBorder(BuildContext context) =>
      _isDark(context) ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF);
  Color _colorSoftBlue(BuildContext context) =>
      _isDark(context) ? const Color(0xFF1E293B) : const Color(0xFFEBF5FF);
  Color _colorReadOnlyBg(BuildContext context) =>
      _isDark(context) ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);

  String _formatNum(double? numVal) {
    if (numVal == null) return '-';
    if (numVal == numVal.toInt()) return numVal.toInt().toString();
    return numVal.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final childName = resume.childName.isNotEmpty
        ? resume.childName
        : child?.name ?? 'Anak';
    final parentName = parentUser?.name ?? 'Orang Tua $childName';

    final bbVal = resume.bbSaatIni > 0
        ? _formatNum(resume.bbSaatIni)
        : (child?.weightKg != null ? _formatNum(child!.weightKg!) : '-');
    final tbVal = resume.tbSaatIni > 0
        ? _formatNum(resume.tbSaatIni)
        : (child?.heightCm != null ? _formatNum(child!.heightCm!) : '-');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B1014) : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0B1014) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _colorTextBlack(context)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Detail Resume Medis',
          style: GoogleFonts.lato(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _colorTextBlack(context),
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Card Header Pasien
              _buildPatientSummaryCard(context, childName, parentName),
              const SizedBox(height: 24),

              // ── SEKSI 1: Formulir Hasil Pemeriksaan Dokter ───────────
              _buildSectionHeader(
                context,
                'Formulir Hasil Pemeriksaan Dokter',
                'Data pemeriksaan dan anamnesis pasien.',
                Icons.assignment_outlined,
              ),
              const SizedBox(height: 14),

              // Dokter Pemeriksa
              _buildDoctorInfoCard(context),
              const SizedBox(height: 12),

              // Tanggal & Waktu Konsultasi
              Row(
                children: [
                  Expanded(
                    child: _buildDisplayField(
                      context,
                      label: 'Tanggal Konsultasi',
                      value: resume.consultationDate,
                      icon: Icons.calendar_today_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDisplayField(
                      context,
                      label: 'Waktu Sesi',
                      value: resume.consultationTime,
                      icon: Icons.access_time_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Berat & Tinggi Badan
              Row(
                children: [
                  Expanded(
                    child: _buildDisplayField(
                      context,
                      label: 'Berat Badan Saat Ini (kg)',
                      value: bbVal,
                      icon: Icons.scale_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDisplayField(
                      context,
                      label: 'Tinggi Badan Saat Ini (cm)',
                      value: tbVal,
                      icon: Icons.straighten_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Keluhan Anak (Anamnesis)
              _buildDisplayField(
                context,
                label: 'Keluhan Anak (Anamnesis)',
                value: resume.complaint.isNotEmpty ? resume.complaint : '-',
                icon: Icons.chat_bubble_outline_rounded,
                maxLines: 4,
              ),
              const SizedBox(height: 24),

              // ── SEKSI 2: Catatan Medis Dokter ────────────────────────
              _buildSectionHeader(
                context,
                'Catatan Medis Dokter',
                'Hasil diagnosis, ringkasan kondisi, dan anjuran dokter.',
                Icons.medical_services_outlined,
              ),
              const SizedBox(height: 14),

              // Diagnosis / Asesmen Medis
              _buildDisplayField(
                context,
                label: 'Diagnosis / Asesmen Medis',
                value: resume.doctorAssessment.isNotEmpty
                    ? resume.doctorAssessment
                    : '-',
                icon: Icons.biotech_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 14),

              // Ringkasan Kondisi & Tindakan
              _buildDisplayField(
                context,
                label: 'Ringkasan Kondisi & Tindakan',
                value: resume.summary.isNotEmpty ? resume.summary : '-',
                icon: Icons.notes_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 14),

              // Anjuran / Saran Perawatan
              _buildRecommendationsDisplay(context),
              const SizedBox(height: 14),

              // Resep Obat / Terapi
              _buildDisplayField(
                context,
                label: 'Resep Obat / Terapi',
                value: resume.prescription.isNotEmpty &&
                        resume.prescription != '-'
                    ? resume.prescription
                    : '-',
                icon: Icons.medication_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Card Header Pasien ───────────────────────────────────────────────────
  Widget _buildPatientSummaryCard(
      BuildContext context, String childName, String parentName) {
    final effectiveChildId =
        resume.childId.isNotEmpty ? resume.childId : (child?.id ?? '');
    final isGirl = ChildAvatar.isFemaleGender(
      gender: child?.gender,
      child: child,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _colorSoftBlue(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isDark(context)
              ? const Color(0xFF334155)
              : const Color(0xFFD6E4FF),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ChildLiveAvatar(
            childId: effectiveChildId,
            childName: childName,
            photoUrl: child?.photoUrl,
            gender: child?.gender ?? '',
            isGirl: isGirl,
            size: 52.0,
            shape: BoxShape.circle,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  childName,
                  style: GoogleFonts.lato(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    color: _colorTextBlack(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Orang Tua: $parentName',
                  style: GoogleFonts.lato(
                    fontSize: 13,
                    color: _colorLabelGrey(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Card Dokter Pemeriksa ────────────────────────────────────────────────
  Widget _buildDoctorInfoCard(BuildContext context) {
    final spec = resume.doctorSpecialization.isNotEmpty
        ? resume.doctorSpecialization
        : 'Dokter Spesialis Anak';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _colorReadOnlyBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _colorBorder(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          DoctorLiveAvatar(
            doctorId: resume.doctorId,
            doctorName: resume.doctorName,
            fallbackPhoto: resume.doctorPhoto,
            size: 44.0,
            shape: BoxShape.circle,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Dokter Pemeriksa',
                      style: GoogleFonts.lato(
                        fontSize: 11.5,
                        color: _colorLabelGrey(context),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 12.0,
                      color: _colorLabelGrey(context),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  resume.doctorName.isNotEmpty ? resume.doctorName : 'Dokter',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lato(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: _colorTextBlack(context),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  spec,
                  style: GoogleFonts.lato(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    color: _colorPrimaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section Header ───────────────────────────────────────────────────────
  Widget _buildSectionHeader(
      BuildContext context, String title, String subtitle, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _colorSoftBlue(context),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _colorPrimaryBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.lato(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: _colorTextBlack(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: _colorLabelGrey(context),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Field Read-only ──────────────────────────────────────────────────────
  Widget _buildDisplayField(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.lato(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _colorTextBlack(context),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.lock_outline_rounded,
                size: 13, color: const Color(0xFF8696A0)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _colorReadOnlyBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _colorBorder(context)),
          ),
          child: Row(
            crossAxisAlignment: maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(top: maxLines > 1 ? 2.0 : 0),
                child: Icon(icon, size: 19, color: _colorLabelGrey(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value.isNotEmpty ? value : '-',
                  style: GoogleFonts.lato(
                    fontSize: 13.5,
                    color: _colorTextBlack(context),
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                  maxLines: maxLines,
                  overflow: maxLines == 1
                      ? TextOverflow.ellipsis
                      : TextOverflow.visible,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Field Rekomendasi Read-only ──────────────────────────────────────────
  Widget _buildRecommendationsDisplay(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Anjuran / Saran Perawatan Medis',
              style: GoogleFonts.lato(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _colorTextBlack(context),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.lock_outline_rounded,
                size: 13, color: const Color(0xFF8696A0)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _colorReadOnlyBg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _colorBorder(context)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Icon(Icons.check_circle_outline_rounded,
                    size: 19, color: _colorLabelGrey(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: resume.recommendations.isEmpty
                    ? Text(
                        '-',
                        style: GoogleFonts.lato(
                          fontSize: 13.5,
                          color: _colorTextBlack(context),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: resume.recommendations
                            .asMap()
                            .entries
                            .map((entry) {
                          final idx = entry.key + 1;
                          final text = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 3.0),
                            child: Text(
                              '$idx. $text',
                              style: GoogleFonts.lato(
                                fontSize: 13.5,
                                color: _colorTextBlack(context),
                                height: 1.45,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
