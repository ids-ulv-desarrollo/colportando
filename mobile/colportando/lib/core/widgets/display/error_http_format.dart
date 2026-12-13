import 'dart:math' as math;
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

// Widget reutilizable y animado para mostrar errores HTTP/de red con íconos nativos y reintento.
class ErrorHttpFormat extends StatefulWidget {
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  const ErrorHttpFormat({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Reintentar',
  });

  @override
  State<ErrorHttpFormat> createState() => _ErrorHttpFormatState();
}

class _ErrorHttpFormatState extends State<ErrorHttpFormat> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ({String title, Widget icon, Color accent}) _resolveErrorInfo() {
    final normalized = widget.message.toLowerCase();

    if (normalized.contains('permiso') || normalized.contains('403') || normalized.contains('permission')) {
      return (title: 'Sin permisos suficientes', icon: AppIcon.lockOutline, accent: AppColor.warning);
    }
    if (normalized.contains('encontr') || normalized.contains('404') || normalized.contains('not found')) {
      return (title: 'Contenido no encontrado', icon: AppIcon.search, accent: AppColor.info);
    }
    if (normalized.contains('sesión') || normalized.contains('credenciales') || normalized.contains('401')) {
      return (title: 'Sesión no autorizada', icon: AppIcon.noAccounts, accent: AppColor.error);
    }
    if (normalized.contains('conflicto') || normalized.contains('409')) {
      return (title: 'Conflicto de estado', icon: AppIcon.cancel, accent: AppColor.warning);
    }
    if (normalized.contains('conexión') || normalized.contains('internet') || normalized.contains('socket') || normalized.contains('timeout')) {
      return (title: 'Sin conexión a internet', icon: AppIcon.cancel, accent: AppColor.info);
    }
    return (title: 'No se pudo completar la solicitud', icon: AppIcon.cancel, accent: AppColor.error);
  }

  @override
  Widget build(BuildContext context) {
    final info = _resolveErrorInfo();

    return ContainerFormat(
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (_, child) {
                final t = Curves.easeInOut.transform(_controller.value);
                final pulseScale = 0.94 + (t * 0.14);
                final floatY = math.sin(t * math.pi) * -4.0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.scale(
                      scale: pulseScale,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: info.accent.withValues(alpha: 0.12 - (t * 0.05)),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, floatY),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: info.accent.withValues(alpha: 0.16),
                        ),
                        child: Center(
                          child: IconTheme.merge(
                            data: IconThemeData(color: info.accent, size: 22),
                            child: info.icon,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            AppSpacing.heightMedium,
            TextFormat.subtitle(info.title, textAlign: TextAlign.center),
            AppSpacing.heightSmall,
            TextFormat.bodySecondary(widget.message, textAlign: TextAlign.center),
            if (widget.onRetry != null) ...[
              AppSpacing.heightMedium,
              ButtonFormat.secondary(label: widget.retryLabel, onPressed: widget.onRetry!),
            ],
          ],
        ),
      ],
    );
  }
}
