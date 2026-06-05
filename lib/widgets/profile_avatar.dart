import 'dart:io';

import 'package:flutter/material.dart';

import '../core/constants/colors.dart';

/// Circular avatar that shows an image when [imagePath] points to an existing
/// file, otherwise the user's initials on a coloured background.
class ProfileAvatar extends StatelessWidget {
  /// Name used to derive initials and a stable background colour.
  final String name;

  /// Optional local image path.
  final String? imagePath;

  /// Diameter in logical pixels.
  final double size;

  const ProfileAvatar({
    super.key,
    required this.name,
    this.imagePath,
    this.size = 48,
  });

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasImage =
        imagePath != null && imagePath!.isNotEmpty && File(imagePath!).existsSync();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: hasImage
            ? null
            : const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        image: hasImage
            ? DecorationImage(
                image: FileImage(File(imagePath!)), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: hasImage
          ? null
          : Text(
              _initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.38,
              ),
            ),
    );
  }
}
