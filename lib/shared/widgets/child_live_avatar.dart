import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/services/child_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/child_model.dart';
import 'child_avatar.dart';

/// Widget Avatar Anak Real-Time yang otomatis terhubung ke Firebase Firestore.
///
/// Fitur:
/// - Mengambil foto profil anak terkini dari Firebase Firestore secara otomatis.
/// - Prioritas foto:
///   1. `photoUrl` langsung yang dioper
///   2. Real-time dari [ChildService.childrenNotifier]
///   3. Query Firestore ke collection `children` (by `childId` atau `childName`)
/// - Mendukung URL Cloud Storage, Base64 Data URI, file lokal, maupun asset.
/// - Caching pintar dalam memori agar tidak membebani kuota Firestore.
/// - Fallback estetik ke [ChildAvatar] kartun resmi PediaGrow (sesuai gender).
class ChildLiveAvatar extends StatefulWidget {
  final ChildModel? child;
  final String? childId;
  final String? childName;
  final String? photoUrl;
  final String? gender;
  final bool? isGirl;
  final double size;
  final BoxShape shape;
  final BorderRadius? borderRadius;
  final Border? border;

  const ChildLiveAvatar({
    super.key,
    this.child,
    this.childId,
    this.childName,
    this.photoUrl,
    this.gender,
    this.isGirl,
    this.size = 44.0,
    this.shape = BoxShape.circle,
    this.borderRadius,
    this.border,
  });

  /// Cache memori foto anak (Key: childId atau lowerName -> Value: photoUrl)
  static final Map<String, String> _photoCache = {};
  static final Set<String> _inFlightFetches = {};

  /// Mengambil foto profil yang tersimpan di cache memori
  static String? getCachedPhoto(String key) => _photoCache[key];

  /// Helper untuk membersihkan prefix seperti "Ananda " atau "Anak " dari nama anak
  static String cleanChildName(String? name) {
    if (name == null || name.trim().isEmpty) return '';
    return name.trim().replaceAll(RegExp(r'^(ananda|anak)\s+', caseSensitive: false), '').trim();
  }

  /// Update cache secara instan saat data anak diperbarui di mana pun
  static void updateCache(String? childId, String? childName, String? photoUrl) {
    if (photoUrl != null && photoUrl.trim().isNotEmpty) {
      final p = photoUrl.trim();
      if (childId != null && childId.trim().isNotEmpty) {
        _photoCache['id:${childId.trim()}'] = p;
      }
      if (childName != null && childName.trim().isNotEmpty) {
        final raw = childName.trim().toLowerCase();
        final clean = cleanChildName(raw).toLowerCase();
        _photoCache['name:$raw'] = p;
        if (clean.isNotEmpty) {
          _photoCache['name:$clean'] = p;
        }
      }
    }
  }

  @override
  State<ChildLiveAvatar> createState() => _ChildLiveAvatarState();
}

class _ChildLiveAvatarState extends State<ChildLiveAvatar> {
  String? _fetchedPhotoUrl;

  @override
  void initState() {
    super.initState();
    _resolvePhoto();
  }

  @override
  void didUpdateWidget(covariant ChildLiveAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photoUrl != oldWidget.photoUrl ||
        widget.childId != oldWidget.childId ||
        widget.childName != oldWidget.childName) {
      _resolvePhoto();
    }
  }

  void _resolvePhoto() {
    // 1. Jika photoUrl langsung sudah valid, tidak perlu fetch
    if (widget.photoUrl != null && widget.photoUrl!.trim().isNotEmpty) {
      return;
    }

    // 2. Cek cache memori
    final cacheKey = _getCacheKey();
    if (cacheKey != null && ChildLiveAvatar._photoCache.containsKey(cacheKey)) {
      _fetchedPhotoUrl = ChildLiveAvatar._photoCache[cacheKey];
      return;
    }

    // 3. Fetch asinkron dari Firestore
    _fetchFromFirestore();
  }

  String? _getCacheKey() {
    final effectiveId = widget.childId ?? widget.child?.id;
    if (effectiveId != null && effectiveId.trim().isNotEmpty) {
      return 'id:${effectiveId.trim()}';
    }
    final rawName = widget.childName ?? widget.child?.name;
    if (rawName != null && rawName.trim().isNotEmpty) {
      final clean = ChildLiveAvatar.cleanChildName(rawName).toLowerCase();
      if (clean.isNotEmpty && ChildLiveAvatar._photoCache.containsKey('name:$clean')) {
        return 'name:$clean';
      }
      return 'name:${rawName.trim().toLowerCase()}';
    }
    return null;
  }

  Future<void> _fetchFromFirestore() async {
    final cacheKey = _getCacheKey();
    if (cacheKey == null) return;
    if (ChildLiveAvatar._inFlightFetches.contains(cacheKey)) return;

    ChildLiveAvatar._inFlightFetches.add(cacheKey);

    try {
      final db = FirebaseFirestore.instance;
      String? resolved;

      // A. Coba cari by childId
      if (widget.childId != null && widget.childId!.trim().isNotEmpty) {
        final doc = await db.collection('children').doc(widget.childId!.trim()).get();
        if (doc.exists && doc.data() != null) {
          resolved = _extractPhoto(doc.data()!);
        }
      }

      // B. Coba cari by childName jika belum ketemu
      if ((resolved == null || resolved.isEmpty) &&
          widget.childName != null &&
          widget.childName!.trim().isNotEmpty) {
        final cleanName = widget.childName!.trim();
        var query = await db
            .collection('children')
            .where('name', isEqualTo: cleanName)
            .limit(1)
            .get();
        if (query.docs.isEmpty) {
          query = await db
              .collection('children')
              .where('name', isEqualTo: cleanName.toLowerCase())
              .limit(1)
              .get();
        }
        if (query.docs.isEmpty && cleanName.isNotEmpty) {
          final titleCase = cleanName[0].toUpperCase() +
              (cleanName.length > 1 ? cleanName.substring(1).toLowerCase() : '');
          query = await db
              .collection('children')
              .where('name', isEqualTo: titleCase)
              .limit(1)
              .get();
        }
        if (query.docs.isNotEmpty) {
          resolved = _extractPhoto(query.docs.first.data());
        }
      }

      if (resolved != null && resolved.isNotEmpty) {
        ChildLiveAvatar._photoCache[cacheKey] = resolved;
        if (widget.childId != null && widget.childId!.trim().isNotEmpty) {
          ChildLiveAvatar._photoCache['id:${widget.childId!.trim()}'] = resolved;
        }
        if (widget.childName != null && widget.childName!.trim().isNotEmpty) {
          ChildLiveAvatar._photoCache['name:${widget.childName!.trim().toLowerCase()}'] = resolved;
        }

        if (mounted) {
          setState(() {
            _fetchedPhotoUrl = resolved;
          });
        }
      }
    } catch (_) {
      // Abaikan error fetch background
    } finally {
      ChildLiveAvatar._inFlightFetches.remove(cacheKey);
    }
  }

  static String? _extractPhoto(Map<String, dynamic> data) {
    final raw = data['photo_url'] ??
        data['photoUrl'] ??
        data['avatar'] ??
        data['avatarPath'] ??
        data['foto'] ??
        data['foto_url'] ??
        data['avatar_url'] ??
        data['fotoUrl'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cacheKey = _getCacheKey();
    final cachedUrl = cacheKey != null ? ChildLiveAvatar._photoCache[cacheKey] : null;

    return ValueListenableBuilder<List<ChildModel>>(
      valueListenable: ChildService().childrenNotifier,
      builder: (context, children, _) {
        // Cari dari notifier lokal jika ada
        final effectiveId = widget.childId ?? widget.child?.id;
        final rawName = widget.childName ?? widget.child?.name;
        final cleanName = ChildLiveAvatar.cleanChildName(rawName).toLowerCase();
        ChildModel? matchedChild;
        if (effectiveId != null && effectiveId.trim().isNotEmpty) {
          matchedChild = children
              .where((c) => c.id == effectiveId.trim())
              .firstOrNull;
        }
        if (matchedChild == null && cleanName.isNotEmpty) {
          matchedChild = children
              .where((c) {
                final cn = c.name.trim().toLowerCase();
                return cn == cleanName || (rawName != null && cn == rawName.trim().toLowerCase());
              })
              .firstOrNull;
        }
        if (matchedChild == null && widget.child != null) {
          matchedChild = widget.child;
        }

        if (matchedChild?.photoUrl != null && matchedChild!.photoUrl!.trim().isNotEmpty) {
          final p = matchedChild.photoUrl!.trim();
          ChildLiveAvatar.updateCache(
            effectiveId ?? matchedChild.id,
            rawName ?? matchedChild.name,
            p,
          );
        }

        final livePhoto = (matchedChild?.photoUrl != null &&
                matchedChild!.photoUrl!.trim().isNotEmpty)
            ? matchedChild.photoUrl!.trim()
            : (_fetchedPhotoUrl != null && _fetchedPhotoUrl!.trim().isNotEmpty)
                ? _fetchedPhotoUrl!.trim()
                : (cachedUrl != null && cachedUrl.trim().isNotEmpty)
                    ? cachedUrl.trim()
                    : (widget.photoUrl != null &&
                            widget.photoUrl!.trim().isNotEmpty)
                        ? widget.photoUrl!.trim()
                        : (widget.child?.photoUrl != null &&
                                widget.child!.photoUrl!.trim().isNotEmpty)
                            ? widget.child!.photoUrl!.trim()
                            : null;

        final effectiveGender =
            matchedChild?.gender ?? widget.gender ?? 'Laki-laki';
        final isFemale = ChildAvatar.isFemaleGender(
          gender: effectiveGender,
          isGirl: widget.isGirl,
        );

        final fallback = ChildAvatar(
          gender: effectiveGender,
          isGirl: isFemale,
          size: widget.size,
          shape: widget.shape,
          borderRadius: widget.borderRadius,
          border: widget.border,
        );

        if (livePhoto != null && livePhoto.isNotEmpty) {
          return Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: widget.shape,
              borderRadius: widget.shape == BoxShape.circle
                  ? null
                  : (widget.borderRadius ?? BorderRadius.circular(widget.size * 0.25)),
              border: widget.border,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: StorageService.buildImageWidget(
              livePhoto,
              fit: BoxFit.cover,
              width: widget.size,
              height: widget.size,
              placeholder: fallback,
              errorWidget: fallback,
            ),
          );
        }

        return fallback;
      },
    );
  }
}
