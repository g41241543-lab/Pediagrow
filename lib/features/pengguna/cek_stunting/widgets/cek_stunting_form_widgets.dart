import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../models/child_model.dart';
import '../../../../shared/widgets/child_avatar.dart';
import '../../../../shared/widgets/child_live_avatar.dart';

/// Palet warna terpadu untuk seluruh alur Cek Stunting PediaGrow.
///
/// Selaras dengan tema aplikasi ([ThemeService], [TambahAnakPage],
/// [UbahAnakPage], [ProfilIbuPage], dan [BerandaPage]).
class CekStuntingPalette {
  CekStuntingPalette._();

  static const Color primaryBlue = Color(0xFF3985E7);
  static const Color brandBlue = Color(0xFF4B83D6);
  static const Color deepBlue = Color(0xFF3985E7);
  static const Color tealGreen = Color(0xFF3CC3A6);
  static const Color mintBg = Color(0xFFE6FAF4);
  static const Color mintBorder = Color(0xFF38D5B1);
  static const Color mintText = Color(0xFF0F766E);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color dangerDarkRed = Color(0xFFDC2626);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color warningText = Color(0xFFD97706);

  static Color scaffoldBg(bool isDark) =>
      isDark ? const Color(0xFF0B1014) : Colors.white;

  static Color cardBg(bool isDark) =>
      isDark ? const Color(0xFF1A2228) : Colors.white;

  static Color border(bool isDark) =>
      isDark ? const Color(0xFF2C363D) : const Color(0xFFD1D7DB);

  static Color cardBorder(bool isDark) =>
      isDark ? const Color(0xFF2C363D) : const Color(0xFFE9EDEF);

  static Color readOnlyBg(bool isDark) =>
      isDark ? const Color(0xFF141C22) : const Color(0xFFF1F5F9);

  static Color readOnlyBorder(bool isDark) =>
      isDark ? const Color(0xFF2C363D) : const Color(0xFFE2E8F0);

  static Color inputBg(bool isDark) =>
      isDark ? const Color(0xFF0B1014) : Colors.white;

  static Color textPrimary(bool isDark) =>
      isDark ? const Color(0xFFE9EDEF) : const Color(0xFF0B1014);

  static Color labelColor(bool isDark) =>
      isDark ? const Color(0xFFE9EDEF) : const Color(0xFF2C363D);

  static Color textMuted(bool isDark) =>
      isDark ? const Color(0xFF8696A0) : const Color(0xFF64748B);

  static Color hintColor(bool isDark) =>
      isDark ? const Color(0xFF667781) : const Color(0xFF8696A0);

  static Color headerTopColor(bool isDark) =>
      isDark ? const Color(0xFF15222E) : const Color(0xFF4592F0);
}

/// Label field standar PediaGrow (`Lato 14 w600`) dengan tanda bintang merah `*`
/// opsional untuk field wajib isi (konsisten dengan TambahAnakPage & ProfilIbuPage).
class CekStuntingFieldLabel extends StatelessWidget {
  final String label;
  final bool isRequired;
  final bool isDark;

  const CekStuntingFieldLabel({
    super.key,
    required this.label,
    required this.isDark,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: label,
        style: GoogleFonts.lato(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: CekStuntingPalette.labelColor(isDark),
        ),
        children: isRequired
            ? [
                TextSpan(
                  text: ' *',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: CekStuntingPalette.dangerRed,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ]
            : const [],
      ),
    );
  }
}

/// Field read-only standar PediaGrow (`borderRadius: 12`, `minHeight: 48`,
/// latar abu lembut `#F1F5F9` / `#141C22`, ikon gembok / kalender / satuan).
///
/// Nilai [value] dan [unit] dipisahkan ke dua [Text] widget tersendiri
/// sehingga teks angka tetap terdeteksi persis oleh unit/widget test.
class CekStuntingReadOnlyField extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final IconData? prefixIcon;
  final Color? prefixIconColor;
  final IconData? suffixIcon;
  final bool isDark;
  final VoidCallback? onTap;

  const CekStuntingReadOnlyField({
    super.key,
    required this.label,
    required this.value,
    required this.isDark,
    this.unit,
    this.prefixIcon,
    this.prefixIconColor,
    this.suffixIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = CekStuntingPalette.textMuted(isDark);
    final effectiveSuffixIcon =
        suffixIcon ?? (unit == null ? Icons.lock_outline_rounded : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CekStuntingFieldLabel(label: label, isDark: isDark),
        const SizedBox(height: 6),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: CekStuntingPalette.readOnlyBg(isDark),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CekStuntingPalette.readOnlyBorder(isDark),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  if (prefixIcon != null) ...[
                    Icon(
                      prefixIcon,
                      size: 18,
                      color: prefixIconColor ?? muted,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value.isNotEmpty ? value : '-',
                        maxLines: 1,
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? const Color(0xFFD1D7DB)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                  if (unit != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      unit!,
                      style: GoogleFonts.lato(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ],
                  if (effectiveSuffixIcon != null) ...[
                    const SizedBox(width: 6),
                    Icon(
                      effectiveSuffixIcon,
                      size: 18,
                      color: muted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dekorasi `InputDecoration` standar PediaGrow (`borderRadius: 12`,
/// border fokus biru `#3985E7`, border error merah `#EF4444`, warning amber `#F59E0B`),
/// seragam dengan [TambahAnakPage], [ProfilIbuPage], dan [FormulirKonsultasiPage].
InputDecoration buildCekStuntingInputDecoration({
  required bool isDark,
  required String hint,
  required IconData prefixIcon,
  required String unit,
  bool isFocused = false,
  String? errorText,
  String? warningText,
}) {
  final hasError = errorText != null;
  final hasWarning = warningText != null && !hasError;

  Color borderColor = CekStuntingPalette.border(isDark);
  if (hasError) {
    borderColor = CekStuntingPalette.dangerRed;
  } else if (hasWarning) {
    borderColor = CekStuntingPalette.warningAmber;
  }

  final activeIconColor = hasError
      ? CekStuntingPalette.dangerRed
      : (isFocused
          ? CekStuntingPalette.primaryBlue
          : CekStuntingPalette.textMuted(isDark));

  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.lato(
      fontSize: 14,
      color: CekStuntingPalette.hintColor(isDark),
    ),
    filled: true,
    fillColor: CekStuntingPalette.inputBg(isDark),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    prefixIcon: Icon(prefixIcon, size: 20, color: activeIconColor),
    suffixIcon: Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1A2228)
                  : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              unit,
              style: GoogleFonts.lato(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? const Color(0xFF60A5FA)
                    : CekStuntingPalette.primaryBlue,
              ),
            ),
          ),
        ],
      ),
    ),
    suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
    errorText: errorText,
    errorMaxLines: 2,
    errorStyle: GoogleFonts.lato(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: CekStuntingPalette.dangerRed,
    ),
    helperText: hasWarning ? warningText : null,
    helperMaxLines: 2,
    helperStyle: GoogleFonts.lato(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: CekStuntingPalette.warningText,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: borderColor, width: 1.2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: borderColor, width: 1.2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: hasError
            ? CekStuntingPalette.dangerRed
            : (hasWarning
                ? CekStuntingPalette.warningAmber
                : CekStuntingPalette.primaryBlue),
        width: 1.5,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: CekStuntingPalette.dangerRed,
        width: 1.2,
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: CekStuntingPalette.dangerRed,
        width: 1.5,
      ),
    ),
  );
}

/// Pilihan radio-card Ya / Tidak untuk pertanyaan ASI Eksklusif.
///
/// Mengikuti geometri radio-card pada [TambahAnakPage] dan [UbahAnakPage]
/// (`height: 48`, `borderRadius: 12`, ikon radio + highlight semantik).
class CekStuntingAsiSelector extends StatelessWidget {
  final bool? value;
  final bool isDark;
  final bool readOnly;
  final String? errorText;
  final ValueChanged<bool>? onChanged;

  const CekStuntingAsiSelector({
    super.key,
    required this.value,
    required this.isDark,
    this.readOnly = false,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isYaSelected = value == true;
    final isTidakSelected = value == false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _AsiOptionTile(
                label: 'Ya',
                isSelected: isYaSelected,
                isDark: isDark,
                readOnly: readOnly,
                activeFillColor: isDark
                    ? const Color(0xFF064E3B)
                    : CekStuntingPalette.mintBg,
                activeBorderColor: isDark
                    ? const Color(0xFF10B981)
                    : CekStuntingPalette.mintBorder,
                activeTextColor: isDark
                    ? const Color(0xFF6EE7B7)
                    : CekStuntingPalette.mintText,
                onTap: onChanged != null ? () => onChanged!(true) : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AsiOptionTile(
                label: 'Tidak',
                isSelected: isTidakSelected,
                isDark: isDark,
                readOnly: readOnly,
                activeFillColor: isDark
                    ? const Color(0xFF7F1D1D).withValues(alpha: 0.35)
                    : const Color(0xFFFEF2F2),
                activeBorderColor: CekStuntingPalette.dangerRed,
                activeTextColor: isDark
                    ? const Color(0xFFFCA5A5)
                    : CekStuntingPalette.dangerDarkRed,
                onTap: onChanged != null ? () => onChanged!(false) : null,
              ),
            ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 2.0),
            child: Text(
              errorText!,
              style: GoogleFonts.lato(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: CekStuntingPalette.dangerRed,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AsiOptionTile extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final bool readOnly;
  final Color activeFillColor;
  final Color activeBorderColor;
  final Color activeTextColor;
  final VoidCallback? onTap;

  const _AsiOptionTile({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.readOnly,
    required this.activeFillColor,
    required this.activeBorderColor,
    required this.activeTextColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final defaultBg = readOnly
        ? CekStuntingPalette.readOnlyBg(isDark)
        : CekStuntingPalette.inputBg(isDark);
    final defaultBorder = readOnly
        ? CekStuntingPalette.readOnlyBorder(isDark)
        : CekStuntingPalette.border(isDark);

    return GestureDetector(
      onTap: readOnly ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        height: 48,
        decoration: BoxDecoration(
          color: isSelected ? activeFillColor : defaultBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? activeBorderColor : defaultBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20,
              color: isSelected
                  ? activeTextColor
                  : CekStuntingPalette.hintColor(isDark),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? activeTextColor
                    : (isDark
                        ? const Color(0xFFD1D7DB)
                        : const Color(0xFF2C363D)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Header tetap 56dp berwarna putih bersih (mengikuti pola header aplikasi
/// sebelumnya dan adaptif Dark Mode).
class CekStuntingTopAppBar extends StatelessWidget {
  final String title;
  final bool isDark;
  final VoidCallback onBack;
  final Widget? trailing;

  const CekStuntingTopAppBar({
    super.key,
    required this.title,
    required this.isDark,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final Color foregroundColor =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF0B1014);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: topPad),
      color: CekStuntingPalette.scaffoldBg(isDark),
      child: SizedBox(
        height: 56,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(width: 12),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onBack,
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Center(
                    child: Icon(
                      Icons.arrow_back,
                      color: foregroundColor,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lato(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: foregroundColor,
                ),
              ),
            ),
            if (trailing != null) ...[
              trailing!,
              const SizedBox(width: 16),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hero banner ringkasan identitas si Kecil pada latar putih bersih
/// dengan kartu aksen biru-mint khas PediaGrow.
class CekStuntingHeroSection extends StatelessWidget {
  final ChildModel? child;
  final String childName;
  final String gender;
  final String ageText;
  final String headline;
  final String subtitle;
  final String badgeLabel;
  final bool isDark;
  final bool showGenderChip;

  const CekStuntingHeroSection({
    super.key,
    this.child,
    required this.childName,
    required this.gender,
    required this.ageText,
    required this.headline,
    required this.subtitle,
    required this.badgeLabel,
    required this.isDark,
    this.showGenderChip = true,
  });

  @override
  Widget build(BuildContext context) {
    final isGirl = gender.toLowerCase().contains('perempuan');

    final Color genderAccent = isGirl
        ? (isDark ? const Color(0xFFFB7185) : const Color(0xFFEC4899))
        : (isDark ? const Color(0xFF38BDF8) : const Color(0xFF3985E7));
    final Color genderChipBg = isGirl
        ? (isDark
            ? const Color(0xFF831843).withValues(alpha: 0.45)
            : const Color(0xFFFDF2F8))
        : (isDark
            ? const Color(0xFF1E3A8A).withValues(alpha: 0.45)
            : const Color(0xFFEFF6FF));

    // Kartu Hero Utama di atas latar putih/gelap bersih
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: CekStuntingPalette.cardBg(isDark),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? const Color(0xFF2C363D)
                : const Color(0xFFCCE4FB),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : const Color(0xFF3985E7))
                  .withValues(alpha: isDark ? 0.35 : 0.10),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bagian Atas: Profil Anak
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ChildLiveAvatar(
                          child: child,
                          childId: child?.id,
                          childName: childName,
                          photoUrl: child?.photoUrl,
                          gender: gender,
                          size: 52,
                          border: Border.all(
                            color: ChildAvatar.borderColorFor(gender: gender),
                            width: 1.8,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                childName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: CekStuntingPalette.textPrimary(
                                    isDark,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (showGenderChip)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: genderChipBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        gender,
                                        style: GoogleFonts.lato(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: genderAccent,
                                        ),
                                      ),
                                    ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.cake_outlined,
                                        size: 13,
                                        color: CekStuntingPalette.textMuted(
                                          isDark,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          ageText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.lato(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: CekStuntingPalette.textMuted(
                                              isDark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bagian Bawah: Banner Slogan & Ajak Pengisian (PediaGrow Blue-Mint)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: isDark
                            ? const [Color(0xFF1D2832), Color(0xFF15292A)]
                            : const [
                                Color(0xFFEAF4FF),
                                Color(0xFFD8EEFE),
                                Color(0xFFE2FAF4),
                              ],
                      ),
                      border: Border(
                        top: BorderSide(
                          color: isDark
                              ? const Color(0xFF2C363D)
                              : const Color(0xFFCCE4FB),
                          width: 1.0,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF064E3B)
                                      : Colors.white.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: CekStuntingPalette.tealGreen
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 12,
                                      color: CekStuntingPalette.tealGreen,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        badgeLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.lato(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: isDark
                                              ? const Color(0xFF6EE7B7)
                                              : CekStuntingPalette.mintText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          headline,
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: CekStuntingPalette.textPrimary(isDark),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: GoogleFonts.lato(
                            fontSize: 12.5,
                            color: CekStuntingPalette.textMuted(isDark),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }
}

/// Header section di dalam kartu form dengan kotak ikon lembut & badge kanan.
class CekStuntingSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String badgeText;
  final Color accentColor;
  final Color badgeBgColor;
  final Color badgeTextColor;
  final bool isDark;

  const CekStuntingSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.badgeText,
    required this.accentColor,
    required this.badgeBgColor,
    required this.badgeTextColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: accentColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.lato(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: CekStuntingPalette.textPrimary(isDark),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: badgeBgColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            badgeText,
            style: GoogleFonts.lato(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: badgeTextColor,
            ),
          ),
        ),
      ],
    );
  }
}
