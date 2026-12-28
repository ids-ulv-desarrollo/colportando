import 'dart:ui';
import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:flutter/material.dart';

class DialogFormat extends StatelessWidget {
  final String title;
  final Widget content;
  final VoidCallback onPressed;
  final GlobalKey<FormState>? formKey;
  final bool isLoading;
  final bool isDanger;
  final bool popOnConfirm;

  const DialogFormat({
    super.key,
    required this.title,
    required this.content,
    required this.onPressed,
    this.formKey,
    this.isLoading = false,
    this.isDanger = false,
    this.popOnConfirm = true,
  });

  // Muestra el diálogo bloqueando el cierre al tocar fuera de él.
  Future<T?> show<T>(BuildContext context) {
    return showDialog<T>(
      context: context,
      barrierColor: AppColor.glassBarrierColor(context),
      builder: (_) => this,
    );
  }

  // Envoltorio glassmorphism reutilizable para cualquier diálogo personalizado.
  static Widget glassBox({
    required BuildContext context,
    required Widget child,
  }) {
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppColor.glassBlur,
            sigmaY: AppColor.glassBlur,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
            decoration: AppColor.glassDecoration(context),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return glassBox(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          AppSpacing.heightMedium,
          Flexible(child: SingleChildScrollView(child: content)),
          AppSpacing.heightMedium,
          ButtonFormat.dialog(
            onConfirm: () {
              onPressed();
              if (popOnConfirm) Navigator.pop(context);
            },
            formKey: formKey,
            isLoading: isLoading,
            isDanger: isDanger,
          ),
        ],
      ),
    );
  }
}
