import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../../models/child_model.dart';
import '../../../../../../models/resume_medis_model.dart';
import '../../../../../../models/user_model.dart';
import '../../../../../../shared/widgets/child_avatar.dart';
import '../../../../../../shared/widgets/child_live_avatar.dart';
import '../../../../../../shared/widgets/doctor_live_avatar.dart';
import '../../../../../../shared/widgets/pedia_banner.dart';

/// Halaman Detail Resume Medis versi Dokter (read-only).
///
/// Dokter hanya dapat melihat data resume medis setelah dibuat dari alur
/// konsultasi yang selesai. Tidak ada tombol Hapus maupun Edit.
class DetailResumeMedisPage extends StatefulWidget {
  final ResumeMedisModel resume;
  final ChildModel? child;
  final UserModel? parentUser;
  final String? initialSuccessMessage;
  final bool fromConsultationFlow;

  const DetailResumeMedisPage({
    super.key,
    required this.resume,
    this.child,
    this.parentUser,
    this.initialSuccessMessage,
    this.fromConsultationFlow = false,
  });

  @override
  State<DetailResumeMedisPage> createState() => _DetailResumeMedisPageState();
}

class _DetailResumeMedisPageState extends State<DetailResumeMedisPage> {
  static const Color _colorPrimaryBlue = Color(0xFF2A85FF);

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _colorTextBlack =>
      _isDark ? const Color(0xFFE9EDEF) : const Color(0xFF1A2228);
  Color get _colorLabelGrey =>
      _isDark ? const Color(0xFF8696A0) : const Color(0xFF667781);
  Color get _colorBorder =>
      _isDark ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF);
  Color get _colorSoftBlue =>
      _isDark ? const Color(0xFF1E293B) : const Color(0xFFEBF5FF);
  Color get _colorReadOnlyBg =>
      _isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();
    if (widget.initialSuccessMessage != null &&
        widget.initialSuccessMessage!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          PediaBanner.showSuccess(
            context,
            message: widget.initialSuccessMessage!,
          );
        }
      });
    }
  }

  String _formatNum(double? numVal) {
    if (numVal == null) return '-';
    if (numVal == numVal.toInt()) {
      return numVal.toInt().toString();
    }
    return numVal.toString();
  }

  void _handleBack() {
    if (widget.fromConsultationFlow) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final resume = widget.resume;
    final childName = resume.childName.isNotEmpty
        ? resume.childName
        : widget.child?.name ?? 'Anak';
    final parentName = widget.parentUser?.name ?? 'Orang Tua $childName';

    final bbVal = resume.bbSaatIni > 0
        ? _formatNum(resume.bbSaatIni)
        : (widget.child?.weightKg != null
            ? _formatNum(widget.child!.weightKg!)
            : '-');
    final tbVal = resume.tbSaatIni > 0
        ? _formatNum(resume.tbSaatIni)
        : (widget.child?.heightCm != null
            ? _formatNum(widget.child!.heightCm!)
            : '-');

    return PopScope(
      canPop: !widget.fromConsultationFlow,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: _isDark ? const Color(0xFF0B1014) : Colors.white,
        appBar: AppBar(
          backgroundColor: _isDark ? const Color(0xFF0B1014) : Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: _colorTextBlack),
            onPressed: _handleBack,
          ),
          title: Text(
            'Detail Resume Medis',
            style: GoogleFonts.lato(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _colorTextBlack,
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
                // 1. Card Header Pasien (Soft Blue)
                _buildPatientSummaryCard(childName, parentName),
                const SizedBox(height: 24),

                // ── SEKSI 1: Formulir Hasil Pemeriksaan Dokter ───────────
                _buildSectionHeader(
                  'Formulir Hasil Pemeriksaan Dokter',
                  'Data pemeriksaan dan anamnesis pasien.',
                  Icons.assignment_outlined,
                ),
                const SizedBox(height: 14),

                // Dokter Pemeriksa
                _buildDoctorInfoCard(),
                const SizedBox(height: 12),

                // Tanggal & Waktu Konsultasi
                Row(
                  children: [
                    Expanded(
                      child: _buildDisplayField(
                        label: 'Tanggal Konsultasi',
                        value: resume.consultationDate,
                        icon: Icons.calendar_today_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDisplayField(
                        label: 'Waktu Sesi',
                        value: resume.consultationTime,
                        icon: Icons.access_time_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Berat Badan & Tinggi Badan Saat Ini
                Row(
                  children: [
                    Expanded(
                      child: _buildDisplayField(
                        label: 'Berat Badan Saat Ini (kg)',
                        value: bbVal,
                        icon: Icons.scale_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDisplayField(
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
                  label: 'Keluhan Anak (Anamnesis)',
                  value: resume.complaint.isNotEmpty ? resume.complaint : '-',
                  icon: Icons.chat_bubble_outline_rounded,
                  maxLines: 4,
                ),
                const SizedBox(height: 24),

                // ── SEKSI 2: Catatan Medis Dokter ────────────────────────
                _buildSectionHeader(
                  'Catatan Medis Dokter',
                  'Hasil diagnosis, ringkasan kondisi, dan anjuran dokter.',
                  Icons.medical_services_outlined,
                ),
                const SizedBox(height: 14),

                // Diagnosis / Asesmen Medis
                _buildDisplayField(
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
                  label: 'Ringkasan Kondisi & Tindakan',
                  value: resume.summary.isNotEmpty ? resume.summary : '-',
                  icon: Icons.notes_rounded,
                  maxLines: 3,
                ),
                const SizedBox(height: 14),

                // Anjuran / Saran Perawatan Medis
                _buildRecommendationsDisplay(),
                const SizedBox(height: 14),

                // Resep Obat / Terapi
                _buildDisplayField(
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
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WIDGET HELPERS
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildPatientSummaryCard(String childName, String parentName) {
    final resume = widget.resume;
    final effectiveChildId =
        resume.childId.isNotEmpty ? resume.childId : (widget.child?.id ?? '');
    final isGirl = ChildAvatar.isFemaleGender(
      gender: widget.child?.gender,
      child: widget.child,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _colorSoftBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isDark ? const Color(0xFF334155) : const Color(0xFFD6E4FF),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ChildLiveAvatar(
            childId: effectiveChildId,
            childName: childName,
            photoUrl: widget.child?.photoUrl,
            gender: widget.child?.gender ?? '',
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
                    color: _colorTextBlack,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Orang Tua: $parentName',
                  style: GoogleFonts.lato(
                    fontSize: 13,
                    color: _colorLabelGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorInfoCard() {
    final resume = widget.resume;
    final spec = resume.doctorSpecialization.isNotEmpty
        ? resume.doctorSpecialization
        : 'Dokter Spesialis Anak';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _colorReadOnlyBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _colorBorder),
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
                        color: _colorLabelGrey,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 12.0,
                      color: _colorLabelGrey,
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
                    color: _colorTextBlack,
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

  Widget _buildSectionHeader(String title, String subtitle, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _colorSoftBlue,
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
                  color: _colorTextBlack,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: _colorLabelGrey,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDisplayField({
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
                color: _colorTextBlack,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.lock_outline_rounded,
                size: 13, color: Color(0xFF8696A0)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _colorReadOnlyBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _colorBorder),
          ),
          child: Row(
            crossAxisAlignment: maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(top: maxLines > 1 ? 2.0 : 0),
                child: Icon(icon, size: 19, color: _colorLabelGrey),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value.isNotEmpty ? value : '-',
                  style: GoogleFonts.lato(
                    fontSize: 13.5,
                    color: _colorTextBlack,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                  maxLines: maxLines,
                  overflow:
                      maxLines == 1 ? TextOverflow.ellipsis : TextOverflow.visible,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationsDisplay() {
    final recommendations = widget.resume.recommendations;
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
                color: _colorTextBlack,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.lock_outline_rounded,
                size: 13, color: Color(0xFF8696A0)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _colorReadOnlyBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _colorBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Icon(Icons.check_circle_outline_rounded,
                    size: 19, color: _colorLabelGrey),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: recommendations.isEmpty
                    ? Text(
                        '-',
                        style: GoogleFonts.lato(
                          fontSize: 13.5,
                          color: _colorTextBlack,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: recommendations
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
                                color: _colorTextBlack,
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
