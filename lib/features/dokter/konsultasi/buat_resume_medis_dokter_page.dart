import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/services/booking_service.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/services/konsultasi_service.dart';
import '../../../core/services/local_push_service.dart';
import '../../../core/services/resume_medis_service.dart';
import '../../../core/services/staff_auth_service.dart';
import '../../../models/booking_consultation_model.dart';
import '../../../models/child_model.dart';
import '../../../models/resume_medis_model.dart';
import '../../../models/staff_account_model.dart';
import '../../../models/user_model.dart';
import '../../../shared/widgets/pedia_banner.dart';
import 'detail_resume_medis_dokter_page.dart';

class BuatResumeMedisDokterPage extends StatefulWidget {
  final ChildModel? child;
  final UserModel? parentUser;
  final String? parentName;
  final String? doctorName;
  final String? complaint;
  final double? weightKg;
  final double? heightCm;
  final String? sessionId;
  final BookingConsultationModel? booking;

  const BuatResumeMedisDokterPage({
    super.key,
    this.child,
    this.parentUser,
    this.parentName,
    this.doctorName,
    this.complaint,
    this.weightKg,
    this.heightCm,
    this.sessionId,
    this.booking,
  });

  @override
  State<BuatResumeMedisDokterPage> createState() =>
      _BuatResumeMedisDokterPageState();
}

class _BuatResumeMedisDokterPageState extends State<BuatResumeMedisDokterPage> {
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
      _isDark ? const Color(0xFF1E293B) : const Color(0xFFF0F7FF);
  Color get _colorReadOnlyBorder =>
      _isDark ? const Color(0xFF334155) : const Color(0xFFD6E8FA);

  final _formKey = GlobalKey<FormState>();

  late TextEditingController _assessmentController;
  late TextEditingController _summaryController;
  late TextEditingController _recommendationsController;
  late TextEditingController _prescriptionController;

  late String _doctorName;
  late String _consultationDate;
  late String _consultationTime;
  late String _bbSaatIni;
  late String _tbSaatIni;
  late String _complaint;
  late String _childName;
  late String _parentName;

  bool _isLoading = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _initReadOnlyData();
    _fetchSessionDataIfNeeded();
    _assessmentController = TextEditingController();
    _summaryController = TextEditingController();
    _recommendationsController = TextEditingController();
    _prescriptionController = TextEditingController();
  }

  void _initReadOnlyData() {
    final staff = StaffAuthService().currentStaff;
    _doctorName = widget.doctorName ?? staff?.name ?? 'dr. Spesialis Anak';

    final now = DateTime.now();
    const months = [
      'Januari','Februari','Maret','April','Mei','Juni',
      'Juli','Agustus','September','Oktober','November','Desember',
    ];

    final schedDate = widget.booking?.scheduledDate;
    if (schedDate != null) {
      _consultationDate = '${schedDate.day} ${months[schedDate.month - 1]} ${schedDate.year}';
    } else {
      _consultationDate = '${now.day} ${months[now.month - 1]} ${now.year}';
    }

    final slot = widget.booking?.scheduledTimeSlot;
    if (slot != null && slot.isNotEmpty) {
      _consultationTime = slot;
    } else {
      _consultationTime =
          '${now.hour.toString().padLeft(2,'0')}.${now.minute.toString().padLeft(2,'0')} WIB';
    }

    // Ambil berat badan saat ini (prioritas: formulir konsultasi > booking > child.weightKg)
    // JANGAN fallback ke birthWeightKg karena itu berat lahir!
    final bb = widget.weightKg ?? widget.booking?.weightKg ?? widget.child?.weightKg;
    _bbSaatIni = (bb != null && bb > 0)
        ? (bb % 1 == 0 ? bb.toInt().toString() : bb.toString())
        : '-';

    // Ambil tinggi badan saat ini (prioritas: formulir konsultasi > booking > child.heightCm)
    // JANGAN fallback ke birthHeightCm karena itu panjang lahir!
    final tb = widget.heightCm ?? widget.booking?.heightCm ?? widget.child?.heightCm;
    _tbSaatIni = (tb != null && tb > 0)
        ? (tb % 1 == 0 ? tb.toInt().toString() : tb.toString())
        : '-';

    final comp = widget.complaint ?? widget.booking?.complaint;
    _complaint = comp != null && comp.trim().isNotEmpty
        ? comp.trim()
        : '-';

    _childName = widget.child?.name.isNotEmpty == true
        ? widget.child!.name
        : 'Anak';

    _parentName = widget.parentUser?.name.isNotEmpty == true
        ? widget.parentUser!.name
        : widget.parentName ?? 'Orang Tua';
  }

  Future<void> _fetchSessionDataIfNeeded() async {
    final sessId = widget.sessionId;
    try {
      if (sessId != null && sessId.isNotEmpty) {
        final session = await KonsultasiService.instance.getSesi(sessId);
        if (session != null && mounted) {
          setState(() {
            if (_bbSaatIni == '-' && session.weightKg != null && session.weightKg! > 0) {
              final bb = session.weightKg!;
              _bbSaatIni = bb % 1 == 0 ? bb.toInt().toString() : bb.toString();
            }
            if (_tbSaatIni == '-' && session.heightCm != null && session.heightCm! > 0) {
              final tb = session.heightCm!;
              _tbSaatIni = tb % 1 == 0 ? tb.toInt().toString() : tb.toString();
            }
            if (_complaint == '-' && session.keluhanAwal != null && session.keluhanAwal!.trim().isNotEmpty) {
              _complaint = session.keluhanAwal!.trim();
            }
            if (session.parentName.trim().isNotEmpty &&
                !session.parentName.toLowerCase().startsWith('orang tua')) {
              _parentName = session.parentName.trim();
            }
          });
        }
      }

      // Jika _parentName masih berformat generik 'Orang Tua ...', cari nama akun dari koleksi 'users'
      if (_parentName.toLowerCase().startsWith('orang tua')) {
        final targetUid = widget.parentUser?.id.isNotEmpty == true
            ? widget.parentUser!.id
            : (widget.booking?.userId?.isNotEmpty == true
                ? widget.booking!.userId
                : (widget.child?.ownerId.isNotEmpty == true
                    ? widget.child!.ownerId
                    : null));
        if (targetUid != null && targetUid.isNotEmpty) {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(targetUid)
              .get();
          if (userDoc.exists && userDoc.data() != null && mounted) {
            final uData = userDoc.data()!;
            final realName = (uData['name'] as String?)?.trim() ??
                (uData['displayName'] as String?)?.trim() ??
                (uData['username'] as String?)?.trim();
            if (realName != null &&
                realName.isNotEmpty &&
                !realName.toLowerCase().startsWith('orang tua')) {
              setState(() {
                _parentName = realName;
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[BuatResumeMedis] Error fetching session / parent user: $e');
    }
  }

  @override
  void dispose() {
    _assessmentController.dispose();
    _summaryController.dispose();
    _recommendationsController.dispose();
    _prescriptionController.dispose();
    super.dispose();
  }

  Future<void> _simpanResumeMedis() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      // Aktifkan validasi interaktif hanya setelah tombol Simpan diklik
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      return;
    }
    setState(() => _isLoading = true);

    try {
      final childId = widget.child?.id ?? '';
      final userId = widget.parentUser?.id ?? widget.child?.ownerId ?? '';
      final staff = StaffAuthService().currentStaff;

      final recs = _recommendationsController.text
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final complaintText = _complaint == '-' ? '' : _complaint;
      final complaintShort = complaintText.length > 60
          ? '${complaintText.substring(0, 57)}...'
          : complaintText;

      final matchedDoc = staff != null ? DoctorService().findDoctorForStaff(staff) : null;
      final docId = matchedDoc?.id ?? staff?.id ?? '';
      final docPhoto = (matchedDoc?.avatarUrl != null && matchedDoc!.avatarUrl!.isNotEmpty)
          ? matchedDoc.avatarUrl
          : staff?.avatarPath;

      final resume = ResumeMedisModel(
        id: '',
        childId: childId,
        userId: userId,
        doctorId: docId,
        doctorName: _doctorName,
        doctorSpecialization: staff?.role == StaffRole.dokter
            ? 'Spesialis Anak'
            : 'Dokter Spesialis Anak',
        doctorPhoto: docPhoto,
        childName: _childName,
        childAgeAtConsultation: widget.child?.ageDescription.isNotEmpty == true
            ? widget.child!.ageDescription
            : '0 tahun',
        consultationDate: _consultationDate,
        consultationTime: _consultationTime,
        bbLahir: widget.child?.birthWeightKg ?? 0.0,
        bbSaatIni: double.tryParse(_bbSaatIni) ?? 0.0,
        tbLahir: widget.child?.birthHeightCm ?? 0.0,
        tbSaatIni: double.tryParse(_tbSaatIni) ?? 0.0,
        complaint: complaintText,
        complaintShort: complaintShort.isEmpty ? '-' : complaintShort,
        doctorAssessment: _assessmentController.text.trim(),
        summary: _summaryController.text.trim(),
        recommendations: recs,
        prescription: _prescriptionController.text.trim().isEmpty
            ? '-'
            : _prescriptionController.text.trim(),
        status: 'Selesai',
        sessionId: widget.sessionId,
        createdAt: DateTime.now(),
      );

      final newId = await ResumeMedisService().saveOrUpdateResumeMedis(resume);

      LocalPushService().show(
        title: 'Resume Medis Disimpan',
        body: 'Resume medis ananda "${resume.childName}" berhasil disimpan.',
        targetRole: PushRole.dokter,
      );

      // Tandai booking sebagai selesai agar hilang dari antrean aktif dokter & pengguna
      final currentChild = widget.child;
      final bookingId = widget.booking?.id ??
          BookingService().bookings.where((b) {
            if (currentChild == null) return false;
            return (b.child.id.isNotEmpty && b.child.id == currentChild.id) ||
                b.child.name.toLowerCase().trim() ==
                    currentChild.name.toLowerCase().trim();
          }).firstOrNull?.id;
      if (bookingId != null && bookingId.isNotEmpty) {
        BookingService().updateBookingStatus(bookingId, 'Selesai');
      }

      final savedResume = ResumeMedisModel(
        id: newId,
        childId: resume.childId,
        userId: resume.userId,
        doctorId: resume.doctorId,
        doctorName: resume.doctorName,
        doctorSpecialization: resume.doctorSpecialization,
        doctorPhoto: resume.doctorPhoto,
        childName: resume.childName,
        childAgeAtConsultation: resume.childAgeAtConsultation,
        consultationDate: resume.consultationDate,
        consultationTime: resume.consultationTime,
        bbLahir: resume.bbLahir,
        bbSaatIni: resume.bbSaatIni,
        tbLahir: resume.tbLahir,
        tbSaatIni: resume.tbSaatIni,
        complaint: resume.complaint,
        complaintShort: resume.complaintShort,
        doctorAssessment: resume.doctorAssessment,
        summary: resume.summary,
        recommendations: resume.recommendations,
        prescription: resume.prescription,
        status: resume.status,
        sessionId: resume.sessionId,
        createdAt: resume.createdAt,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DetailResumeMedisDokterPage(
            resume: savedResume,
            child: widget.child,
            parentUser: widget.parentUser,
            initialSuccessMessage: 'Berhasil Membuat Resume Medis',
            fromConsultationFlow: true,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        PediaBanner.showError(
          context,
          message: 'Gagal membuat resume medis: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Menampilkan dialog bahwa dokter wajib menyimpan resume medis sebelum keluar
  void _showCannotLeaveDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: _isDark ? const Color(0xFF1A2228) : Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.assignment_late_rounded,
                      color: _colorPrimaryBlue,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Resume Medis Wajib Disimpan',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lato(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: _colorTextBlack,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sesi konsultasi telah diakhiri. Dokter diwajibkan melengkapi dan menyimpan resume medis agar hasil pemeriksaan tercatat resmi pada rekam medis pasien anak.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lato(
                    fontSize: 13.5,
                    color: _colorLabelGrey,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _colorPrimaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Lanjutkan Mengisi',
                      style: GoogleFonts.lato(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showCannotLeaveDialog();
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
          onPressed: _showCannotLeaveDialog,
        ),
        title: Text('Buat Resume Medis',
            style: GoogleFonts.lato(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _colorTextBlack)),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPatientSummaryCard(),
                const SizedBox(height: 24),

                // ── SEKSI A: Formulir Keluhan (Read-Only) ─────────
                _buildSectionHeader(
                  'Formulir Hasil Pemeriksaan',
                  'Data diambil otomatis dari formulir keluhan anak',
                  Icons.assignment_outlined,
                ),
                const SizedBox(height: 14),
                _buildReadOnlyField(
                    label: 'Dokter Pemeriksa',
                    value: _doctorName,
                    icon: Icons.person_outline_rounded),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: _buildReadOnlyField(
                        label: 'Tanggal Konsultasi',
                        value: _consultationDate,
                        icon: Icons.calendar_today_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildReadOnlyField(
                        label: 'Waktu Sesi',
                        value: _consultationTime,
                        icon: Icons.access_time_rounded),
                  ),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: _buildReadOnlyField(
                        label: 'BB Saat Ini (kg)',
                        value: _bbSaatIni,
                        icon: Icons.scale_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildReadOnlyField(
                        label: 'TB Saat Ini (cm)',
                        value: _tbSaatIni,
                        icon: Icons.straighten_rounded),
                  ),
                ]),
                const SizedBox(height: 12),
                _buildReadOnlyComplaint(),
                const SizedBox(height: 24),

                // ── SEKSI B: Catatan Medis Dokter (Editable) ──────
                _buildSectionHeader(
                  'Catatan Medis Dokter',
                  'Lengkapi data klinis untuk rekam medis pasien',
                  Icons.medical_services_outlined,
                ),
                const SizedBox(height: 14),
                _buildEditableField(
                  label: 'Diagnosis / Asesmen Medis',
                  controller: _assessmentController,
                  icon: Icons.biotech_rounded,
                  maxLines: 3,
                  hint: 'Tulis diagnosis atau asesmen klinis...',
                ),
                const SizedBox(height: 14),
                _buildEditableField(
                  label: 'Ringkasan Konsultasi',
                  controller: _summaryController,
                  icon: Icons.notes_rounded,
                  maxLines: 3,
                  hint: 'Ringkasan kondisi anak dan tindakan yang diambil...',
                ),
                const SizedBox(height: 14),
                _buildEditableField(
                  label: 'Anjuran / Saran Perawatan Medis',
                  controller: _recommendationsController,
                  icon: Icons.check_circle_outline_rounded,
                  maxLines: 4,
                  hint: 'Tulis anjuran satu per baris.\nContoh:\n1. Beri ASI sesering mungkin\n2. Kontrol ulang 2 minggu',
                ),
                const SizedBox(height: 14),
                _buildEditableField(
                  label: 'Resep Obat / Terapi',
                  controller: _prescriptionController,
                  icon: Icons.medication_outlined,
                  maxLines: 2,
                  hint: 'Nama obat, dosis, aturan pakai (opsional)...',
                  isRequired: false,
                ),
                const SizedBox(height: 28),

                // Tombol Simpan
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _simpanResumeMedis,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _colorPrimaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.save_rounded, size: 20),
                              const SizedBox(width: 8),
                              Text('Simpan Resume Medis',
                                  style: GoogleFonts.lato(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildPatientSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _colorSoftBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: _isDark ? const Color(0xFF334155) : const Color(0xFFD6E4FF)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: _isDark ? const Color(0xFF2C363D) : Colors.white,
                shape: BoxShape.circle),
            child: const Icon(Icons.medical_information_rounded,
                color: _colorPrimaryBlue, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_childName,
                    style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _colorTextBlack)),
                const SizedBox(height: 3),
                Text('Orang Tua: $_parentName',
                    style: GoogleFonts.lato(
                        fontSize: 13, color: _colorLabelGrey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: _colorSoftBlue,
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: _colorPrimaryBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.lato(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: _colorTextBlack)),
              Text(subtitle,
                  style: GoogleFonts.lato(
                      fontSize: 12, color: _colorLabelGrey)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.lato(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _colorLabelGrey)),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: _colorReadOnlyBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _colorReadOnlyBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: const Color(0xFF60A5FA)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value.isEmpty ? '-' : value,
                  style: GoogleFonts.lato(
                      fontSize: 13.5,
                      color: _colorTextBlack,
                      fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.lock_outline_rounded,
                  size: 14, color: Color(0xFF93C5FD)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyComplaint() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Keluhan Anak (Anamnesa)',
            style: GoogleFonts.lato(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _colorLabelGrey)),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _colorReadOnlyBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _colorReadOnlyBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.5),
                child: Icon(Icons.chat_bubble_outline_rounded,
                    size: 17, color: const Color(0xFF60A5FA)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _complaint.isEmpty ? '-' : _complaint,
                  style: GoogleFonts.lato(
                      fontSize: 13.5, color: _colorTextBlack, height: 1.45),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.lock_outline_rounded,
                  size: 14, color: Color(0xFF93C5FD)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
    String? hint,
    bool isRequired = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(label,
              style: GoogleFonts.lato(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _colorTextBlack)),
          if (isRequired)
            Text(' *',
                style: GoogleFonts.lato(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFEF4444))),
          if (!isRequired)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text('(opsional)',
                  style: GoogleFonts.lato(fontSize: 11, color: _colorLabelGrey)),
            ),
        ]),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: GoogleFonts.lato(fontSize: 13.5, color: _colorTextBlack),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: GoogleFonts.lato(
                fontSize: 13,
                color: _isDark
                    ? const Color(0xFF667781)
                    : const Color(0xFFB0BEC5),
                height: 1.4),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Icon(icon, size: 20, color: _colorLabelGrey),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 44, minHeight: 44),
            filled: true,
            fillColor: _isDark
                ? const Color(0xFF1A2228)
                : const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _colorBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _colorBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: _colorPrimaryBlue, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFFEF4444), width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFFEF4444), width: 1.5),
            ),
            errorStyle: GoogleFonts.lato(
              fontSize: 12,
              color: const Color(0xFFEF4444),
            ),
          ),
          validator: isRequired
              ? (val) {
                  if (val == null || val.trim().isEmpty) {
                    return '$label wajib diisi';
                  }
                  return null;
                }
              : null,
        ),
      ],
    );
  }
}
