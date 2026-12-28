import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

// Pantalla informativa para usuarios a la espera de asignación de rol.
class WaitingRoleScreen extends StatelessWidget {
  const WaitingRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScaffoldFormat(
      mainAxisAlignment: .center,
      children: [
        TextFormat.title("Bienvenido a Colportando", textAlign: .center),
        AppSpacing.heightSmall,
        TextFormat.body(
          "Espera a que el administrador te asigne tu rol.",
          textAlign: .center,
        ),
        AppSpacing.heightMedium,
        ButtonFormat.secondary(
          label: "Ver perfil",
          icon: AppIcon.person,
          onPressed: () => Navigator.pushNamed(context, GlobalRoute.profile),
        ),
      ],
    );
  }
}
