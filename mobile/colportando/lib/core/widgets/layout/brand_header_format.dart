import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

// Encabezado reutilizable con el logotipo y nombre de la marca.
class BrandHeaderFormat extends StatelessWidget {
  const BrandHeaderFormat({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Image.asset(
              'assets/images/logo_t.png',
              height: 48,
              excludeFromSemantics: true,
            ),
            AppSpacing.widthSmall,
            Flexible(child: TextFormat.subtitle('Colportando')),
          ],
        ),
        AppSpacing.heightMedium,
      ],
    );
  }
}
