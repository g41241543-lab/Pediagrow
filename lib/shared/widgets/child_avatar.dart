import 'package:flutter/material.dart';

import '../../core/services/child_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/child_model.dart';
import 'child_live_avatar.dart';

/// Reusable Widget Avatar Anak Resmi PediaGrow
///
/// Menampilkan ikon wajah anak yang seragam sesuai panduan:
/// - Jika Perempuan:
///   * Menggunakan ikon anak perempuan (rambut poni kemerahan, rona merah muda di pipi)
///   * Latar belakang Soft Pink / Merah Muda (#FFEEF0)
/// - Jika Laki-laki / Default:
///   * Menggunakan ikon anak laki-laki (rambut hitam rapi, tanpa rona merah di pipi)
///   * Latar belakang Soft Blue / Biru Muda (#EBF5FF)
/// - Jika anak memiliki foto profil khusus (photoUrl):
///   * Menampilkan foto profil tersebut
///   * Otomatis fallback ke ikon resmi di atas jika foto kosong atau gagal dimuat
class ChildAvatar extends StatelessWidget {
  final String? gender;
  final bool? isGirl;
  final ChildModel? child;
  final String? childId;
  final String? childName;
  final String? photoUrl;
  final double size;
  final BoxShape shape;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Border? border;
  final EdgeInsetsGeometry? padding;

  const ChildAvatar({
    super.key,
    this.gender,
    this.isGirl,
    this.child,
    this.childId,
    this.childName,
    this.photoUrl,
    this.size = 40.0,
    this.shape = BoxShape.circle,
    this.borderRadius,
    this.backgroundColor,
    this.border,
    this.padding,
  });

  /// Helper untuk mengecek apakah anak berjenis kelamin perempuan
  static bool isFemaleGender({String? gender, ChildModel? child, bool? isGirl}) {
    if (isGirl != null) return isGirl;
    final g = (gender ?? child?.gender ?? '').toLowerCase().trim();
    return g.contains('perempuan') ||
        g.contains('wanita') ||
        g.contains('female') ||
        g == 'p' ||
        g == 'pr';
  }

  /// Asset path sesuai gender anak
  static String assetPathFor({String? gender, ChildModel? child, bool? isGirl}) {
    final female = isFemaleGender(gender: gender, child: child, isGirl: isGirl);
    return female
        ? 'assets/images/baby_avatar_girl.png'
        : 'assets/images/baby_avatar_boy.png';
  }

  /// Warna background default sesuai gender anak
  static Color bgColorFor({String? gender, ChildModel? child, bool? isGirl}) {
    final female = isFemaleGender(gender: gender, child: child, isGirl: isGirl);
    return female ? const Color(0xFFFFEEF0) : const Color(0xFFEBF5FF);
  }

  /// Warna border halus default sesuai gender anak
  static Color borderColorFor({String? gender, ChildModel? child, bool? isGirl}) {
    final female = isFemaleGender(gender: gender, child: child, isGirl: isGirl);
    return female ? const Color(0xFFFBCFE8) : const Color(0xFFBFDBFE);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final female = isFemaleGender(gender: gender, child: child, isGirl: isGirl);
    final assetPath = female
        ? 'assets/images/baby_avatar_girl.png'
        : 'assets/images/baby_avatar_boy.png';

    final effectiveBgColor = backgroundColor ??
        (isDark
            ? (female
                ? const Color(0xFF831843).withValues(alpha: 0.35)
                : const Color(0xFF1E3A8A).withValues(alpha: 0.35))
            : (female ? const Color(0xFFFFEEF0) : const Color(0xFFEBF5FF)));

    final effectivePadding = padding ?? EdgeInsets.all(size * 0.12);

    final defaultAvatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveBgColor,
        shape: shape,
        borderRadius: shape == BoxShape.circle
            ? null
            : (borderRadius ?? BorderRadius.circular(size * 0.25)),
        border: border,
      ),
      padding: effectivePadding,
      child: Center(
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            // Fallback ke default baby avatar jika aset gagal dimuat
            return Image.asset(
              'assets/images/default_baby_avatar.png',
              width: size,
              height: size,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                female ? Icons.face_3_rounded : Icons.face_rounded,
                size: size * 0.65,
                color: female
                    ? const Color(0xFFEC4899)
                    : const Color(0xFF2A85FF),
              ),
            );
          },
        ),
      ),
    );

    return ValueListenableBuilder<List<ChildModel>>(
      valueListenable: ChildService().childrenNotifier,
      builder: (context, liveChildren, _) {
        String? effectivePhotoUrl = (photoUrl ?? child?.photoUrl)?.trim();
        if (effectivePhotoUrl == null || effectivePhotoUrl.isEmpty) {
          effectivePhotoUrl = _resolveFromChildService(childId, childName, child, liveChildren);
        }

        if (effectivePhotoUrl != null && effectivePhotoUrl.isNotEmpty) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: effectiveBgColor,
              shape: shape,
              borderRadius: shape == BoxShape.circle
                  ? null
                  : (borderRadius ?? BorderRadius.circular(size * 0.25)),
              border: border,
            ),
            clipBehavior: Clip.antiAlias,
            child: StorageService.buildImageWidget(
              effectivePhotoUrl,
              fit: BoxFit.cover,
              width: size,
              height: size,
              placeholder: defaultAvatar,
              errorWidget: defaultAvatar,
            ),
          );
        }

        return defaultAvatar;
      },
    );
  }

  /// Helper untuk mencari foto profil anak dari ChildService / cache secara cerdas
  static String? _resolveFromChildService(
    String? cid,
    String? cname,
    ChildModel? c, [
    List<ChildModel>? childrenList,
  ]) {
    try {
      final targetId = (cid ?? c?.id)?.trim();
      final rawName = (cname ?? c?.name)?.trim();
      final cleanName = ChildLiveAvatar.cleanChildName(rawName).toLowerCase();

      // Cek cache memori terlebih dahulu
      if (targetId != null && targetId.isNotEmpty) {
        final cached = ChildLiveAvatar.getCachedPhoto('id:$targetId');
        if (cached != null && cached.isNotEmpty) return cached;
      }
      if (cleanName.isNotEmpty) {
        final cached = ChildLiveAvatar.getCachedPhoto('name:$cleanName');
        if (cached != null && cached.isNotEmpty) return cached;
      }
      if (rawName != null && rawName.isNotEmpty) {
        final cached = ChildLiveAvatar.getCachedPhoto('name:${rawName.toLowerCase()}');
        if (cached != null && cached.isNotEmpty) return cached;
      }

      final all = childrenList ?? ChildService().children;
      ChildModel? found;
      if (targetId != null && targetId.isNotEmpty) {
        found = all.where((item) => item.id == targetId).firstOrNull;
      }
      if (found == null && cleanName.isNotEmpty) {
        found = all.where((item) {
          final itemName = item.name.trim().toLowerCase();
          return itemName == cleanName || (rawName != null && itemName == rawName.toLowerCase());
        }).firstOrNull;
      }
      if (found?.photoUrl != null && found!.photoUrl!.trim().isNotEmpty) {
        return found.photoUrl!.trim();
      }
    } catch (_) {}
    return null;
  }
}
