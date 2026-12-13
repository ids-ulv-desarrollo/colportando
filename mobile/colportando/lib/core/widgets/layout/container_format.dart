import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

class ContainerFormat extends StatelessWidget {
  final List<Widget> children;
  final VoidCallback? onPressed;
  final Color? color;
  final double? width;
  final EdgeInsetsGeometry? padding;

  const ContainerFormat({
    super.key,
    required this.children,
    this.onPressed,
    this.color,
    this.width,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Ink(
      width: width ?? double.infinity,
      decoration: BoxDecoration(
        color: color ?? context.colorScheme.surface,
        borderRadius: AppSpacing.borderMedium,
        boxShadow: [
          BoxShadow(
            color: context.colorScheme.onSurface.withOpacity(0.2),
            blurRadius: 0.5,
            offset: const Offset(0, 0.1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppSpacing.borderMedium,
        child: InkWell(
          borderRadius: AppSpacing.borderMedium,
          onTap: onPressed,
          child: Padding(
            padding: padding ?? AppSpacing.paddingSmall,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: .stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
