import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Reusable Standard Confirmation Dialog for PediaGrow.
///
/// Seragam dan terstandarisasi dengan alert konfirmasi keluar akun (logout):
/// - Bentuk: Dialog card dengan border radius 16
/// - Latar belakang: Putih (Light Mode) / #1A2228 (Dark Mode)
/// - Elevation: 8
/// - Padding: horizontal 24, vertical 22
/// - Tanpa ikon warning (bersih, minimalis, dan elegan)
/// - Judul: Lato 18 Bold (#000000 / White), posisi tengah
/// - Pesan: Lato 14 (#667781 / #8696A0), posisi tengah, ringkas & to the point
/// - Tombol Batal (Kiri): OutlinedButton tinggi 44, radius 10, border #D1D7DB / #2C363D
/// - Tombol Konfirmasi (Kanan): ElevatedButton tinggi 44, radius 10, merah #DC2626
class PediaConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? cancelText;
  final String confirmText;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final Color confirmColor;
  final bool isLoading;

  const PediaConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.cancelText = 'Batal',
    required this.confirmText,
    required this.onConfirm,
    this.onCancel,
    this.confirmColor = const Color(0xFFDC2626),
    this.isLoading = false,
  });

  /// Helper statis untuk menampilkan dialog konfirmasi standar
  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    String? cancelText = 'Batal',
    required String confirmText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    Color confirmColor = const Color(0xFFDC2626),
    bool barrierDismissible = false,
  }) {
    var isHandled = false;
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogCtx) => PediaConfirmDialog(
        title: title,
        message: message,
        cancelText: cancelText,
        confirmText: confirmText,
        confirmColor: confirmColor,
        onConfirm: () {
          if (isHandled) return;
          isHandled = true;
          Navigator.of(dialogCtx).pop(true);
          onConfirm?.call();
        },
        onCancel: () {
          if (isHandled) return;
          isHandled = true;
          Navigator.of(dialogCtx).pop(false);
          onCancel?.call();
        },
      ),
    );
  }

  /// Helper statis untuk menampilkan alert dialog informasi sederhana (1 tombol)
  static Future<void> showInfo(
    BuildContext context, {
    required String title,
    required String message,
    String buttonText = 'Mengerti',
    Color buttonColor = const Color(0xFF3985E7),
    bool barrierDismissible = true,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogCtx) => PediaConfirmDialog(
        title: title,
        message: message,
        cancelText: null,
        confirmText: buttonText,
        confirmColor: buttonColor,
        onConfirm: () => Navigator.of(dialogCtx).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: isDark ? const Color(0xFF1A2228) : Colors.white,
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),

            // Judul Dialog
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF000000),
              ),
            ),
            const SizedBox(height: 8),

            // Pesan / Pertanyaan Konfirmasi (Simple & To The Point)
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 14,
                color: isDark
                    ? const Color(0xFF8696A0)
                    : const Color(0xFF667781),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

            // Baris Tombol Aksi
            if (cancelText != null)
              Row(
                children: [
                  // Tombol Batal / Secondary
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: isLoading
                            ? null
                            : (onCancel ?? () => Navigator.of(context).pop(false)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF2C363D)
                                : const Color(0xFFD1D7DB),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          cancelText!,
                          style: GoogleFonts.lato(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFF8696A0)
                                : const Color(0xFF2C363D),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Tombol Konfirmasi
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : onConfirm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: confirmColor,
                          disabledBackgroundColor:
                              confirmColor.withValues(alpha: 0.6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                confirmText,
                                style: GoogleFonts.lato(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: isLoading ? null : onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor,
                    disabledBackgroundColor:
                        confirmColor.withValues(alpha: 0.6),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          confirmText,
                          style: GoogleFonts.lato(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
