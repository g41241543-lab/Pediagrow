import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../models/jadwal_praktik_model.dart';

/// Bagian "Jadwal Konsultasi Standar" yang digunakan bersama pada halaman
/// Tambah Dokter dan Ubah Dokter oleh Superadmin.
class JadwalKonsultasiStandarSection extends StatelessWidget {
  final List<JadwalPraktikModel> jadwalList;
  final VoidCallback onManagePressed;

  const JadwalKonsultasiStandarSection({
    super.key,
    required this.jadwalList,
    required this.onManagePressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A2228) : Colors.white;
    final cardBorder =
        isDark ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF);
    final textTitle =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF000000);
    final textItemTitle =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF1A2228);
    const textMuted = Color(0xFF8696A0);

    final activeDayNumbers = jadwalList
        .where((j) => j.aktif)
        .map((j) => j.hari)
        .toSet()
        .toList()
      ..sort();
    final activeDayNames =
        activeDayNumbers.map(JadwalPraktikModel.getNamaHari).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Jadwal Konsultasi Standar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lato(
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold,
                  color: textTitle,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            GestureDetector(
              onTap: onManagePressed,
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_calendar_rounded,
                    color: Color(0xFF0284C7),
                    size: 18.0,
                  ),
                  const SizedBox(width: 4.0),
                  Text(
                    'Kelola',
                    style: GoogleFonts.lato(
                      fontSize: 13.0,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8.0),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : const Color(0x0A000000),
                blurRadius: 10.0,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0284C7).withValues(alpha: 0.2)
                          : const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      color: Color(0xFF0284C7),
                      size: 20.0,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jadwal Rutin Mingguan',
                          style: GoogleFonts.lato(
                            fontSize: 14.0,
                            fontWeight: FontWeight.bold,
                            color: textItemTitle,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          activeDayNames.isEmpty
                              ? 'Belum ada hari praktik aktif yang diatur.'
                              : '${activeDayNames.length} hari aktif per minggu (${activeDayNames.join(', ')})',
                          style: GoogleFonts.lato(
                            fontSize: 12.0,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14.0),
              InkWell(
                onTap: onManagePressed,
                borderRadius: BorderRadius.circular(10.0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0284C7).withValues(alpha: 0.15)
                        : const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF0284C7).withValues(alpha: 0.3)
                          : const Color(0xFFBAE6FD),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.settings_suggest_rounded,
                        color: Color(0xFF0284C7),
                        size: 18.0,
                      ),
                      const SizedBox(width: 8.0),
                      Flexible(
                        child: Text(
                          'Buka Pengaturan Jadwal & Cuti',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.lato(
                            fontSize: 13.0,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
