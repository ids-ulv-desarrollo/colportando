import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/icon_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

// Tarjeta compacta de acceso rápido para secciones del módulo de materiales.
class CatalogNavigationCard extends StatelessWidget {
  final Widget icon;
  final String title;
  final VoidCallback onPressed;

  const CatalogNavigationCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ContainerFormat(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      onPressed: onPressed,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconFormat(icon: icon),
            AppSpacing.heightSmall,
            TextFormat.subtitle(title, textAlign: TextAlign.center),
          ],
        ),
      ],
    );
  }
}
