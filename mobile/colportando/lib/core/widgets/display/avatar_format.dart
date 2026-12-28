import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:flutter/material.dart';

// Avatar circular unificado preparado para foto remota o iniciales.
class AvatarFormat extends StatelessWidget {
  final String? name;
  final String? initials;
  final String? avatarUrl;
  final double size;
  final VoidCallback? onEditTap;

  const AvatarFormat({
    super.key,
    this.name,
    this.initials,
    this.avatarUrl,
    this.size = 40,
    this.onEditTap,
  });

  static String extractInitials(String rawName) {
    final clean = rawName.trim();
    if (clean.isEmpty) return 'U';
    final base = clean.contains('@') ? clean.split('@').first : clean;
    final parts = base.split(RegExp(r'[._\s-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return (parts.first.characters.first + parts[1].characters.first).toUpperCase();
    }
    return base.length >= 2 ? base.substring(0, 2).toUpperCase() : base.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = avatarUrl?.trim();
    final hasImage = trimmedUrl != null && trimmedUrl.isNotEmpty;
    final resolvedInitials = (initials != null && initials!.trim().isNotEmpty)
        ? initials!.trim().toUpperCase()
        : extractInitials(name ?? '');
    final isLarge = size >= 72;
    final textStyle = (isLarge
            ? context.textTheme.titleLarge
            : context.textTheme.labelLarge)
        ?.copyWith(
          color: AppColor.primary,
          fontWeight: FontWeight.w700,
        );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColor.primary.withValues(alpha: 0.14),
            border: Border.all(
              color: AppColor.primary.withValues(alpha: 0.4),
              width: isLarge ? 2 : 1.5,
            ),
            image: hasImage
                ? DecorationImage(
                    image: NetworkImage(trimmedUrl),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: hasImage
              ? null
              : Center(child: Text(resolvedInitials, style: textStyle)),
        ),
        if (onEditTap != null)
          Positioned(
            right: -2,
            bottom: -2,
            child: Material(
              color: AppColor.primary,
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onEditTap,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: IconTheme(
                    data: IconThemeData(color: AppColor.white, size: 18),
                    child: AppIcon.camera,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
