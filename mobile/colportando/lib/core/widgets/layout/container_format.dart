import 'package:colportando/core/theme/app_color.dart';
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
    return Container(
      width: width ?? double.infinity,
      decoration: AppColor.glassDecoration(
        context,
        borderRadius: AppSpacing.borderMedium,
        color: color,
        isCard: true,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppSpacing.borderMedium,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: AppSpacing.borderMedium,
          onTap: onPressed,
          child: Padding(
            padding: padding ?? AppSpacing.paddingSmall,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
