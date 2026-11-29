import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Header seksi pada halaman profil staf dengan badge ikon berwarna
/// sesuai standar visual halaman Profil Dokter PediaGrow.
class StaffProfileSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const StaffProfileSectionHeader({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2C363D) : const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: const Color(0xFF3985E7),
            size: 16,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.lato(
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFE9EDEF) : const Color(0xFF0B1014),
            ),
          ),
        ),
      ],
    );
  }
}
