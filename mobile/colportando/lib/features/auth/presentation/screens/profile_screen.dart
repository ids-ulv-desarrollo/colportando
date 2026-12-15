import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/widgets/display/avatar_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/overlays/dialog_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Perfil de la cuenta autenticada a partir del contexto de Workspace y Auth.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _resolveDisplayName(Workspace workspace) {
    for (final club in workspace.clubs) {
      final name = club.membership?['displayName']?.toString().trim();
      if (name != null && name.isNotEmpty) return name;
    }
    final localPart = workspace.email.split('@').first.trim();
    return localPart.isNotEmpty ? localPart : 'Usuario';
  }

  String _buildInitials(String displayName, String email) {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts.first.length >= 2) {
      return parts.first.substring(0, 2).toUpperCase();
    }
    final fallback = email.trim();
    return fallback.isNotEmpty ? fallback[0].toUpperCase() : 'U';
  }

  // Abre confirmación con estado de carga para cerrar sesión de forma segura.
  Future<void> _confirmSignOut(BuildContext context) async {
    final signedOut = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColor.glassBarrierColor(context),
      builder: (_) => const _SignOutConfirmDialog(),
    );
    if (signedOut != true || !context.mounted) return;

    SnackBarFormat().show(context, 'Sesión cerrada correctamente');
    Navigator.pushNamedAndRemoveUntil(
      context,
      GlobalRoute.initial,
      (route) => false,
    );
  }

  // Espacio reservado para conectar la subida de avatar con Cloudflare R2.
  void _handleAvatarTap(BuildContext context) {
    SnackBarFormat().show(
      context,
      'Próximamente podrás actualizar tu foto de perfil.',
    );
  }

  // Sección de un club con su institución, membresía y roles asignados.
  Widget _buildClubSection(WorkspaceClub club) {
    final membership = club.membership;
    final rawStatus = membership?['status']?.toString() ?? '';
    final rawCondition = membership?['condition']?.toString() ?? '';
    final statusLabel = rawStatus.isEmpty
        ? 'No especificado'
        : GlobalLabels.translate(rawStatus);
    final conditionLabel = rawCondition.isEmpty
        ? 'No especificado'
        : GlobalLabels.translate(rawCondition);

    return ContainerFormat(
      children: [
        TextFormat.subtitle(club.clubName),
        AppSpacing.heightSmall,
        TextFormat.bodySecondary(club.institutionName),
        AppSpacing.heightMedium,
        if (membership == null)
          TextFormat.body('Membresía: Sin membresía')
        else ...[
          StateFormat(
            code: 'Membresía',
            status: rawStatus,
            label: statusLabel,
            primaryStatus: 'ACTIVE',
            secondaryStatus: 'ENDED',
            tertiaryStatus: 'PENDING',
          ),
          AppSpacing.heightSmall,
          TextFormat.label('Condición: $conditionLabel'),
        ],
        AppSpacing.heightMedium,
        TextFormat.label('Roles en el club:'),
        AppSpacing.heightSmall,
        if (club.roles.isEmpty)
          TextFormat.bodySecondary('Sin roles asignados')
        else
          for (final role in club.roles)
            TextFormat.bodySecondary(
              GlobalLabels.translate(
                role['code']?.toString() ??
                    role['name']?.toString() ??
                    'No especificado',
              ),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final workspace = ref.watch(workspaceProvider).workspace;
    final user = ref.watch(authProvider).user;

    if (workspace == null) {
      return const ScaffoldFormat(
        titleAppBar: 'Perfil',
        children: [Center(child: CircularLoading())],
      );
    }

    final displayName = _resolveDisplayName(workspace);
    final initials = _buildInitials(displayName, workspace.email);
    // Campo preparado para cuando el backend/Cloudflare devuelva avatarUrl.
    final String? avatarUrl = null;

    return ScaffoldFormat(
      titleAppBar: 'Perfil',
      children: [
        ContainerFormat(
          children: [
            Center(
              child: AvatarFormat(
                name: displayName,
                initials: initials,
                avatarUrl: avatarUrl,
                size: 96,
                onEditTap: () => _handleAvatarTap(context),
              ),
            ),
            AppSpacing.heightMedium,
            Center(
              child: TextFormat.title(displayName, textAlign: TextAlign.center),
            ),
            AppSpacing.heightSmall,
            Center(
              child: TextFormat.bodySecondary(
                workspace.email,
                textAlign: TextAlign.center,
              ),
            ),
            if (user != null) ...[
              AppSpacing.heightSmall,
              Center(
                child: StateFormat(
                  code: 'Cuenta',
                  status: user.status,
                  label: GlobalLabels.translate(user.status),
                  primaryStatus: 'ACTIVE',
                  secondaryStatus: 'SUSPENDED',
                  tertiaryStatus: 'PENDING',
                ),
              ),
            ],
          ],
        ),
        AppSpacing.heightMedium,
        TextFormat.subtitle('Clubes y membresías'),
        AppSpacing.heightSmall,
        if (workspace.clubs.isEmpty)
          TextFormat.bodySecondary('Sin clubes disponibles')
        else
          for (final club in workspace.clubs) ...[
            _buildClubSection(club),
            AppSpacing.heightSmall,
          ],
        AppSpacing.heightMedium,
        TextFormat.subtitle('Configuración de cuenta'),
        AppSpacing.heightSmall,
        ContainerListTile(
          title: 'Cambiar contraseña',
          subtitle: 'Solicita un código para actualizar tu clave',
          icon: AppIcon.lockOutline,
          onPressed: () =>
              Navigator.pushNamed(context, GlobalRoute.forgotPassword),
        ),
        AppSpacing.heightSmall,
        ContainerListTile(
          title: 'Cerrar sesión',
          subtitle: 'Finaliza la sesión actual en este dispositivo',
          icon: AppIcon.logoutOutlined,
          onPressed: () => _confirmSignOut(context),
        ),
      ],
    );
  }
}

// Diálogo reactivo que muestra estado de carga mientras revoca la sesión.
class _SignOutConfirmDialog extends ConsumerWidget {
  const _SignOutConfirmDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(authProvider.select((s) => s.isLoading));

    return DialogFormat.glassBox(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cerrar sesión',
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          AppSpacing.heightMedium,
          TextFormat.body(
            '¿Seguro que deseas cerrar tu sesión en este dispositivo?',
          ),
          AppSpacing.heightMedium,
          ButtonFormat.dialog(
            isLoading: isLoading,
            isDanger: true,
            onCancel: isLoading ? () {} : () => Navigator.pop(context, false),
            onConfirm: () async {
              await ref.read(authProvider.notifier).signOut();
              if (context.mounted) {
                Navigator.pop(context, true);
              }
            },
          ),
        ],
      ),
    );
  }
}
