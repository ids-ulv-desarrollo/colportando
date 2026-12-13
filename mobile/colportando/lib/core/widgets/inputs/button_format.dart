import 'dart:async';
import 'dart:math' as math;
import 'package:colportando/core/constants/strings_constants.dart';
import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

class ButtonFormat {
  // Botón principal.
  static Widget primary({
    Widget? icon,
    required String label,
    required VoidCallback onPressed,
    GlobalKey<FormState>? formKey,
    bool isLoading = false,
    bool isError = false,
  }) {
    return _AnimatedFeedbackButton(
      isPrimary: true,
      icon: icon,
      label: label,
      onPressed: onPressed,
      formKey: formKey,
      isLoading: isLoading,
      isError: isError,
    );
  }

  // Botón secundario.
  static Widget secondary({
    Widget? icon,
    required String label,
    required VoidCallback onPressed,
    GlobalKey<FormState>? formKey,
    bool isLoading = false,
    bool isError = false,
  }) {
    return _AnimatedFeedbackButton(
      isPrimary: false,
      icon: icon,
      label: label,
      onPressed: onPressed,
      formKey: formKey,
      isLoading: isLoading,
      isError: isError,
    );
  }

  // Botón de acción destacado para crear o agregar registros en una pantalla.
  static Widget add({
    Widget? icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return ContainerFormat(
      onPressed: onPressed,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon ?? AppIcon.add,
            AppSpacing.widthSmall,
            TextFormat.body(label),
          ],
        ),
      ],
    );
  }

  // Botón flotante compacto para crear o agregar registros.
  static Widget fab({
    Widget? icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return FloatingActionButton(
      onPressed: onPressed,
      tooltip: label,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: icon ?? AppIcon.add,
    );
  }

  // Botón de texto plano (TextButton).
  static Widget text({
    required String label,
    required VoidCallback onPressed,
    GlobalKey<FormState>? formKey,
    bool isLoading = false,
  }) {
    return Builder(
      builder: (context) {
        return TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(0, 45)),
          onPressed: isLoading ? null : () => _formValidate(formKey, onPressed),
          child: isLoading
              ? const CircularLoading()
              : TextFormat.subtitle(label),
        );
      },
    );
  }

  // Botón circular con icono (IconButton).
  static Widget icon({
    required Widget icon,
    required VoidCallback onPressed,
    bool? isSelected,
  }) {
    return Builder(
      builder: (context) => IconButton(
        onPressed: onPressed,
        icon: icon,
        style: isSelected == true
            ? IconButton.styleFrom(
                backgroundColor: context.colorScheme.primary,
                foregroundColor: context.colorScheme.onPrimary,
              )
            : null,
      ),
    );
  }

  // Botones de acción para diálogos (Cancelar y Confirmar).
  static Widget dialog({
    required VoidCallback onConfirm,
    VoidCallback? onCancel,
    GlobalKey<FormState>? formKey,
    bool isLoading = false,
    bool isError = false,
    bool isDanger = false,
    String? confirmLabel,
    String? cancelLabel,
  }) {
    return Builder(
      builder: (context) => Row(
        mainAxisAlignment: .center,
        children: [
          Expanded(
            child: SizedBox(
              height: 35,
              child: OutlinedButton(
                onPressed: onCancel ?? () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 35),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: context.colorScheme.onSurface,
                  side: BorderSide(
                    color: context.colorScheme.onSurface.withValues(alpha: 0.26),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    cancelLabel ?? StringsConstants.cancel,
                    style: TextStyle(
                      color: context.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          AppSpacing.widthMedium,
          Expanded(
            child: SizedBox(
              height: 35,
              child: _AnimatedFeedbackButton(
                isPrimary: true,
                compact: true,
                isDanger: isDanger,
                label: confirmLabel ?? StringsConstants.confirm,
                onPressed: onConfirm,
                formKey: formKey,
                isLoading: isLoading,
                isError: isError,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Valida el formulario si se proporciona un formKey antes de ejecutar la acción.
  static void _formValidate(
    GlobalKey<FormState>? formKey,
    VoidCallback onPressed,
  ) {
    if (formKey == null || (formKey.currentState?.validate() ?? false)) {
      onPressed();
    }
  }
}

class _AnimatedFeedbackButton extends StatefulWidget {
  final bool isPrimary;
  final bool compact;
  final bool isDanger;
  final Widget? icon;
  final String label;
  final VoidCallback onPressed;
  final GlobalKey<FormState>? formKey;
  final bool isLoading;
  final bool isError;

  const _AnimatedFeedbackButton({
    required this.isPrimary,
    this.compact = false,
    this.isDanger = false,
    this.icon,
    required this.label,
    required this.onPressed,
    this.formKey,
    required this.isLoading,
    required this.isError,
  });

  @override
  State<_AnimatedFeedbackButton> createState() =>
      _AnimatedFeedbackButtonState();
}

class _AnimatedFeedbackButtonState extends State<_AnimatedFeedbackButton> {
  String _feedback = 'idle';
  Timer? _timer;

  @override
  void didUpdateWidget(covariant _AnimatedFeedbackButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading && !widget.isLoading) {
      _timer?.cancel();
      setState(() => _feedback = widget.isError ? 'error' : 'success');
      _timer = Timer(Duration(milliseconds: widget.isError ? 380 : 750), () {
        if (mounted) setState(() => _feedback = 'idle');
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSuccess = _feedback == 'success' && !widget.isLoading;
    final labelText = Text(widget.label, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w600));
    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutBack,
      child: widget.isLoading
          ? const CircularLoading(key: ValueKey('loading'))
          : isSuccess
          ? const Icon(
              Icons.check_rounded,
              key: ValueKey('success'),
              color: AppColor.white,
            )
          : KeyedSubtree(
              key: const ValueKey('idle'),
              child: widget.compact
                  ? FittedBox(fit: BoxFit.scaleDown, child: labelText)
                  : labelText,
            ),
    );

    final onTap = widget.isLoading
        ? null
        : () => ButtonFormat._formValidate(widget.formKey, widget.onPressed);
    final button = widget.compact
        ? ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 35),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              elevation: 0,
              backgroundColor: isSuccess
                  ? AppColor.primary
                  : (widget.isDanger ? AppColor.error : null),
              foregroundColor: (isSuccess || widget.isDanger)
                  ? AppColor.white
                  : null,
            ),
            child: content,
          )
        : widget.isPrimary
        ? ElevatedButton.icon(
            style: isSuccess
                ? ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: AppColor.white,
                  )
                : null,
            icon: (widget.isLoading || isSuccess)
                ? const SizedBox.shrink()
                : widget.icon,
            onPressed: onTap,
            label: content,
          )
        : OutlinedButton.icon(
            style: isSuccess
                ? OutlinedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: AppColor.white,
                  )
                : null,
            icon: (widget.isLoading || isSuccess)
                ? const SizedBox.shrink()
                : widget.icon,
            onPressed: onTap,
            label: content,
          );

    if (_feedback == 'error') {
      return TweenAnimationBuilder<double>(
        key: const ValueKey('btn_error'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 340),
        builder: (_, t, child) => Transform.translate(
          offset: Offset(math.sin(t * math.pi * 4) * 6, 0),
          child: child,
        ),
        child: button,
      );
    }
    if (isSuccess) {
      return TweenAnimationBuilder<double>(
        key: const ValueKey('btn_success'),
        tween: Tween(begin: 0.96, end: 1.0),
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: button,
      );
    }
    return button;
  }
}
