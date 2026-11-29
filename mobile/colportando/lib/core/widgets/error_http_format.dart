import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/container_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:flutter/material.dart';

// Widget reutilizable para mostrar errores HTTP/de red con formato estándar y opción de reintento.
class ErrorHttpFormat extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  const ErrorHttpFormat({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Reintentar',
  });

  // Determina el título y detalle amigable según el mensaje recibido del servidor.
  ({String title, Widget icon}) _resolveErrorInfo() {
    final normalized = message.toLowerCase();

    if (normalized.contains('403') ||
        normalized.contains('permission') ||
        normalized.contains('scope') ||
        normalized.contains('permiso')) {
      return (title: 'Sin permisos suficientes (403)', icon: AppIcon.lockOutline);
    }
    if (normalized.contains('404') ||
        normalized.contains('not found') ||
        normalized.contains('no encontrado')) {
      return (title: 'Recurso no encontrado (404)', icon: AppIcon.search);
    }
    if (normalized.contains('401') ||
        normalized.contains('unauthorized') ||
        normalized.contains('sesión')) {
      return (title: 'Sesión no autorizada (401)', icon: AppIcon.noAccounts);
    }
    if (normalized.contains('409') || normalized.contains('conflict')) {
      return (title: 'Conflicto de estado (409)', icon: AppIcon.cancel);
    }
    if (normalized.contains('socket') ||
        normalized.contains('conexión') ||
        normalized.contains('internet') ||
        normalized.contains('timeout')) {
      return (title: 'Error de conexión', icon: AppIcon.cancel);
    }
    return (title: 'No se pudo completar la solicitud', icon: AppIcon.cancel);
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
            info.icon,
            AppSpacing.heightSmall,
            TextFormat.subtitle(info.title),
            AppSpacing.heightSmall,
            TextFormat.bodySecondary(
              message,
              color: AppColor.error,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              AppSpacing.heightMedium,
              ButtonFormat.secondary(
                label: retryLabel,
                onPressed: onRetry!,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
