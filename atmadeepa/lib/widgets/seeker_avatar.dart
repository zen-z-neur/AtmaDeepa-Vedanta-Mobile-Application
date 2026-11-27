import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../ui_components.dart';

/// Renders a sacred symbol, custom user photo, or initial badge for a seeker.
class SeekerAvatar extends StatelessWidget {
  const SeekerAvatar({
    super.key,
    this.avatarUrl,
    required this.displayName,
    this.gender,
    this.size = 64,
    this.onTap,
    this.showEditBadge = false,
    this.isOffline = false,
    this.showOfflineBadge = false,
    this.fallbackToEmblem = true,
  });

  final String? avatarUrl;
  final String displayName;
  final String? gender;
  final double size;
  final VoidCallback? onTap;
  final bool showEditBadge;
  final bool isOffline;
  final bool showOfflineBadge;
  final bool fallbackToEmblem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget avatarContent = _buildContent(context, isDark);

    final showOffline = showOfflineBadge || (isOffline && !showEditBadge);

    if (showEditBadge || showOffline) {
      avatarContent = Stack(
        clipBehavior: Clip.none,
        children: [
          avatarContent,
          if (showOffline)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(size * 0.05),
                decoration: BoxDecoration(
                  color: AtmaColors.gold,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E1B18) : Colors.white,
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.cloud_off_rounded,
                  size: size * 0.20,
                  color: Colors.white,
                ),
              ),
            ),
          if (showEditBadge)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(size * 0.06),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E1B18) : Colors.white,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: size * 0.22,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      );
    }

    if (onTap != null) {
      return Semantics(
        button: true,
        label: context.tr('Change profile picture'),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(size),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: avatarContent,
          ),
        ),
      );
    }

    return avatarContent;
  }

  Widget _buildContent(BuildContext context, bool isDark) {
    final url = avatarUrl?.trim();
    final targetPixels = (size * MediaQuery.devicePixelRatioOf(context)).ceil();

    // 1. Check for Base64 Data URI Photo (persisted & synced to cloud)
    if (url != null && url.startsWith('data:image')) {
      final commaIndex = url.indexOf(',');
      if (commaIndex != -1) {
        try {
          final bytes = base64Decode(url.substring(commaIndex + 1));
          return _buildImageCircle(
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              cacheWidth: targetPixels,
              cacheHeight: targetPixels,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => fallbackToEmblem
                  ? _buildMeditationFallback(context, isDark)
                  : _buildCleanProfileAvatar(context, isDark),
            ),
          );
        } catch (_) {}
      }
    }

    // 2. Check for Local File Photo
    if (url != null &&
        !url.startsWith('http') &&
        !url.startsWith('data:image') &&
        !url.startsWith('preset:')) {
      return _buildImageCircle(
        child: Image.file(
          File(url),
          fit: BoxFit.cover,
          cacheWidth: targetPixels,
          cacheHeight: targetPixels,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallbackToEmblem
              ? _buildMeditationFallback(context, isDark)
              : _buildCleanProfileAvatar(context, isDark),
        ),
      );
    }

    // 3. Check for Network Photo (e.g. Google Photo or Cloud Storage)
    if (url != null && url.startsWith('http')) {
      return _buildImageCircle(
        child: Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: targetPixels,
          cacheHeight: targetPixels,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallbackToEmblem
              ? _buildMeditationFallback(context, isDark)
              : _buildCleanProfileAvatar(context, isDark),
        ),
      );
    }

    // 4. Preset Sacred Symbol ONLY if explicitly configured with fallbackToEmblem
    if (fallbackToEmblem && url != null && url.startsWith('preset:')) {
      final preset = SacredAvatar.presets.firstWhere(
        (p) => p.id == url,
        orElse: () => SacredAvatar.presets.first,
      );
      return _buildContainer(
        child: Center(
          child: Text(
            preset.symbol,
            style: TextStyle(
              fontSize: size * 0.44,
              color: Colors.white,
              fontWeight: FontWeight.bold,
              height: 1.0,
            ),
          ),
        ),
      );
    }

    // 5. Clean Profile Avatar (Standard Seeker Initials / Profile Icon)
    // Never show sacred emblems or emojis when no picture data is available on profile pics.
    if (!fallbackToEmblem) {
      return _buildCleanProfileAvatar(context, isDark);
    }

    // 6. Generic Emblem Fallback
    return _buildMeditationFallback(context, isDark);
  }

  Widget _buildCleanProfileAvatar(BuildContext context, bool isDark) {
    final initials = _extractInitials(displayName);
    final bgColor = isDark ? const Color(0xFF26211E) : const Color(0xFFF3ECE1);
    final fgColor = isDark ? const Color(0xFFE8D7B8) : const Color(0xFF4A3828);
    final borderColor = AtmaColors.gold.withValues(alpha: 0.5);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AtmaColors.primaryCta.withValues(alpha: isDark ? 0.2 : 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: initials.isNotEmpty
            ? Text(
                initials,
                style: TextStyle(
                  fontSize: size * 0.38,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                  letterSpacing: 0.5,
                ),
              )
            : Icon(
                Icons.person_rounded,
                size: size * 0.52,
                color: fgColor.withValues(alpha: 0.8),
              ),
      ),
    );
  }

  String _extractInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'seeker' ||
        trimmed.toLowerCase() == 'guest seeker') {
      return '';
    }
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      final codeUnits = parts[0].runes.toList();
      if (codeUnits.isEmpty) return '';
      return String.fromCharCode(codeUnits.first).toUpperCase();
    }
    final firstChar = String.fromCharCode(parts[0].runes.first).toUpperCase();
    final secondChar = String.fromCharCode(parts[1].runes.first).toUpperCase();
    return '$firstChar$secondChar';
  }

  Widget _buildImageCircle({required Widget child}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AtmaColors.gold.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AtmaColors.primaryCta.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(child: child),
    );
  }

  Widget _buildMeditationFallback(BuildContext context, bool isDark) {
    final g = gender?.trim().toLowerCase();
    final String symbol;
    final List<Color> gradientColors;

    if (g == 'female') {
      symbol = '🧘‍♀️';
      gradientColors = [const Color(0xFF8C3A48), const Color(0xFFD47A60)];
    } else if (g == 'male') {
      symbol = '🧘‍♂️';
      gradientColors = [const Color(0xFF8B3A1C), const Color(0xFFD97724)];
    } else {
      symbol = '🧘';
      gradientColors = [
        AtmaColors.gold.withValues(alpha: 0.85),
        AtmaColors.primaryCta,
      ];
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AtmaColors.gold.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AtmaColors.primaryCta.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          symbol,
          style: TextStyle(fontSize: size * 0.48, height: 1.0),
        ),
      ),
    );
  }

  Widget _buildContainer({required Widget child}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            AtmaColors.gold.withValues(alpha: 0.75),
            AtmaColors.primaryCta,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AtmaColors.gold.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AtmaColors.primaryCta.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}

/// Bottom Sheet modal allowing the user to select either a sacred symbol preset
/// or pick a custom photo from their device camera or gallery.
Future<void> showAvatarPickerSheet(
  BuildContext context, {
  required String? currentAvatar,
  required ValueChanged<String> onSelected,
  String? googlePhotoUrl,
  String? facebookPhotoUrl,
}) async {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  await showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF1E1A17) : const Color(0xFFFBF8F4),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: AtmaText(
                    'Choose Profile Picture',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: .3,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: AtmaText(
                    'Select a sacred seeker emblem or choose a personal photo.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                if (googlePhotoUrl != null && googlePhotoUrl.isNotEmpty) ...[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    leading: SeekerAvatar(
                      avatarUrl: googlePhotoUrl,
                      displayName: 'Google',
                      size: 40,
                      fallbackToEmblem: false,
                    ),
                    title: const AtmaText(
                      'Use Google Account Photo',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const AtmaText(
                      'Sync & save your Gmail profile picture offline',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: AtmaColors.primaryCta.withValues(alpha: 0.35),
                      ),
                    ),
                    onTap: () {
                      onSelected(googlePhotoUrl);
                      Navigator.of(ctx).pop();
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                if (facebookPhotoUrl != null &&
                    facebookPhotoUrl.isNotEmpty) ...[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    leading: SeekerAvatar(
                      avatarUrl: facebookPhotoUrl,
                      displayName: 'Facebook',
                      size: 40,
                      fallbackToEmblem: false,
                    ),
                    title: const AtmaText(
                      'Use Facebook Account Photo',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const AtmaText(
                      'Sync & save your Facebook profile picture offline',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: const Color(0xFF1877F2).withValues(alpha: 0.35),
                      ),
                    ),
                    onTap: () {
                      onSelected(facebookPhotoUrl);
                      Navigator.of(ctx).pop();
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // 1. SACRED SYMBOLS GRID
                AtmaText(
                  'SACRED EMBLEMS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AtmaColors.gold,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: SacredAvatar.presets.length,
                  itemBuilder: (context, index) {
                    final preset = SacredAvatar.presets[index];
                    final isSelected = currentAvatar == preset.id;
                    return InkWell(
                      onTap: () {
                        onSelected(preset.id);
                        Navigator.of(ctx).pop();
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AtmaColors.primaryCta.withValues(
                                  alpha: isDark ? 0.35 : 0.15,
                                )
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.black.withValues(alpha: 0.03)),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AtmaColors.primaryCta
                                : (isDark ? Colors.white12 : Colors.black12),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              preset.symbol,
                              style: const TextStyle(fontSize: 26),
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Text(
                                preset.name.split(' ').first,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? (isDark
                                            ? Colors.amber[200]
                                            : AtmaColors.primaryCta)
                                      : AtmaColors.muted(context),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // 2. DEVICE PHOTO ACTIONS
                AtmaText(
                  'DEVICE PHOTO',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AtmaColors.gold,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white10
                          : Colors.black.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.photo_library_outlined, size: 20),
                  ),
                  title: const AtmaText('Choose from Gallery'),
                  subtitle: const AtmaText(
                    'Pick an image from your photos',
                    style: TextStyle(fontSize: 12),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await _pickFromSource(
                      context,
                      ImageSource.gallery,
                      onSelected,
                    );
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white10
                          : Colors.black.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_outlined, size: 20),
                  ),
                  title: const AtmaText('Take Photo with Camera'),
                  subtitle: const AtmaText(
                    'Capture a new profile picture',
                    style: TextStyle(fontSize: 12),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await _pickFromSource(
                      context,
                      ImageSource.camera,
                      onSelected,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _pickFromSource(
  BuildContext context,
  ImageSource source,
  ValueChanged<String> onSelected,
) async {
  try {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 72,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      final ext = p.extension(pickedFile.path).isNotEmpty
          ? p.extension(pickedFile.path).toLowerCase()
          : '.jpg';
      final mime = (ext == '.png') ? 'image/png' : 'image/jpeg';
      final base64String = base64Encode(bytes);
      final dataUri = 'data:$mime;base64,$base64String';

      // Also persist to local file for offline access
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}$ext';
        final persistentFile = File('${appDir.path}/$fileName');
        await persistentFile.writeAsBytes(bytes);
      } catch (_) {}

      onSelected(dataUri);
    }
  } catch (e) {
    debugPrint('Profile photo pick error: $e');
    if (context.mounted) {
      showMessage(
        context,
        'Could not access device photos: $e',
        translate: false,
        icon: Icons.info_outline_rounded,
        duration: const Duration(milliseconds: 3000),
      );
    }
  }
}
