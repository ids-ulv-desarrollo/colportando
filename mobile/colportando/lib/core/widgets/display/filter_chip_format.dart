import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/theme/app_text.dart';
import 'package:flutter/material.dart';

// Chip de filtro reutilizable con soporte opcional de ícono, punto de color y contador.
class FilterChipFormat extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Function(bool)? onSelected;
  final Widget? icon;
  final int? count;
  final Color? dotColor;

  const FilterChipFormat({
    super.key,
    required this.label,
    required this.isSelected,
    this.onSelected,
    this.icon,
    this.count,
    this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    final textColor = isSelected
        ? context.colorScheme.surface
        : context.colorScheme.onSurface;
    final badgeBg = isSelected
        ? context.colorScheme.surface.withValues(alpha: isDark ? 0.14 : 0.22)
        : context.colorScheme.onSurface.withValues(alpha: 0.10);

    final chip = Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: isSelected
            ? context.colorScheme.onSurface
            : AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderMedium,
        border: isSelected
            ? null
            : Border.all(color: AppColor.tonalBorder(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Icon(
              Icons.circle,
              size: 7,
              color: isSelected ? context.colorScheme.surface : dotColor,
            ),
            if (label.isNotEmpty) const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            icon!,
            if (label.isNotEmpty) AppSpacing.widthSmall,
          ],
          if (label.isNotEmpty)
            Text(label, style: AppText.body.copyWith(color: textColor)),
          if (count != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: AppText.label.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (onSelected == null) return chip;
    return InkWell(
      borderRadius: AppSpacing.borderMedium,
      onTap: () => onSelected!(!isSelected),
      child: chip,
    );
  }
}
