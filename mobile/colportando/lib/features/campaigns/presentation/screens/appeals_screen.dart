import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/container_list_tile_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/list_view_format.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/campaigns/presentation/widgets/group_change_request_dialog.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla unificada de solicitudes de cambio de grupo y apelaciones.
class AppealsScreen extends ConsumerStatefulWidget {
  const AppealsScreen({super.key});

  @override
  ConsumerState<AppealsScreen> createState() => _AppealsScreenState();
}

class _AppealsScreenState extends ConsumerState<AppealsScreen> {
  final GlobalKey<FormState> _actionFormKey = GlobalKey<FormState>();
  final TextEditingController _requestIdController = TextEditingController();
  final TextEditingController _actionTextController = TextEditingController();

  // TEMPORAL: El backend aún no expone un GET para listar solicitudes/apelaciones;
  // se almacenan temporalmente las respuestas reales creadas durante la sesión.
  final List<Map<String, dynamic>> _sessionRequests = [];

  @override
  void dispose() {
    _requestIdController.dispose();
    _actionTextController.dispose();
    super.dispose();
  }

  void _openCreateRequestDialog() {
    BottomSheetFormat.content(
      GroupChangeRequestDialog(
        onCreated: (created) {
          setState(() => _sessionRequests.insert(0, created));
        },
      ),
      title: 'Solicitar cambio de grupo',
    ).show(context);
  }

  void _openResolveDialog({
    required int index,
    required String outcome,
    required bool isAppeal,
  }) {
    _actionTextController.clear();
    final item = _sessionRequests[index];
    final actionLabel = outcome == 'APPROVED' ? 'Aprobar' : 'Rechazar';

    BottomSheetFormat.content(
      Form(
        key: _actionFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputTextFormart(
              controller: _actionTextController,
              labelText: 'Resolución',
              hintText: 'Indica el motivo de la decisión',
              maxLength: 500,
              maxLines: 3,
              validator: GlobalValidator.validateRequired,
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: actionLabel,
              formKey: _actionFormKey,
              onPressed: () async {
                Navigator.pop(context);
                final resolution = _actionTextController.text.trim();
                final notifier = ref.read(campaignProvider.notifier);
                final result = isAppeal
                    ? await notifier.resolveGroupChangeAppeal(
                        appealId: item['appealId'].toString(),
                        outcome: outcome,
                        resolution: resolution,
                      )
                    : await notifier.resolveGroupChange(
                        requestId: item['requestId'].toString(),
                        outcome: outcome,
                        resolution: resolution,
                      );
                if (!mounted || result == null) return;

                // TEMPORAL: Actualiza el estado local con la respuesta real del backend.
                setState(() {
                  _sessionRequests[index] = {
                    ...item,
                    'status': result['status']?.toString() ?? outcome,
                    'resolution': resolution,
                  };
                });
                SnackBarFormat().show(
                  context,
                  'Decisión registrada: ${result['status'] ?? outcome}',
                );
              },
            ),
            AppSpacing.heightSmall,
            ButtonFormat.secondary(
              label: 'Cancelar',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
      title: '$actionLabel ${isAppeal ? 'apelación' : 'solicitud'}',
    ).show(context);
  }

  void _openDirectAppealDialog() {
    _requestIdController.clear();
    _actionTextController.clear();

    BottomSheetFormat.content(
      Form(
        key: _actionFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputTextFormart(
              controller: _requestIdController,
              labelText: 'ID de solicitud',
              hintText: 'UUID de la solicitud rechazada',
              maxLength: 60,
              validator: GlobalValidator.validateUuid,
            ),
            AppSpacing.heightSmall,
            InputTextFormart(
              controller: _actionTextController,
              labelText: 'Motivo de apelación',
              hintText: 'Explica por qué apelas la decisión',
              maxLength: 500,
              maxLines: 3,
              validator: GlobalValidator.validateRequired,
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: 'Enviar apelación',
              formKey: _actionFormKey,
              onPressed: () async {
                Navigator.pop(context);
                final requestId = _requestIdController.text.trim();
                final reason = _actionTextController.text.trim();
                final result = await ref
                    .read(campaignProvider.notifier)
                    .createGroupChangeAppeal(
                      requestId: requestId,
                      reason: reason,
                    );
                if (!mounted || result == null) return;

                final currentEmail =
                    ref.read(workspaceProvider).workspace?.email ?? '';
                // TEMPORAL: Registra la apelación directa sin depender de conocer el grupo.
                setState(() {
                  _sessionRequests.insert(0, {
                    'requestId': requestId,
                    'appealId': result['groupChangeAppealId']?.toString(),
                    'currentGroupName': 'Solicitud',
                    'requestedGroupName': requestId.substring(0, 8),
                    'reason': reason,
                    'appealReason': reason,
                    'resolution': null,
                    'status': 'APPEALED',
                    'userEmail': currentEmail,
                  });
                });
                SnackBarFormat().show(context, 'Apelación enviada.');
              },
            ),
            AppSpacing.heightSmall,
            ButtonFormat.secondary(
              label: 'Cancelar',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
      title: 'Apelar solicitud',
    ).show(context);
  }

  void _openAppealDialog(int index) {
    _actionTextController.clear();
    final item = _sessionRequests[index];

    BottomSheetFormat.content(
      Form(
        key: _actionFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputTextFormart(
              controller: _actionTextController,
              labelText: 'Motivo de apelación',
              hintText: 'Explica por qué apelas la decisión',
              maxLength: 500,
              maxLines: 3,
              validator: GlobalValidator.validateRequired,
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: 'Enviar apelación',
              formKey: _actionFormKey,
              onPressed: () async {
                Navigator.pop(context);
                final reason = _actionTextController.text.trim();
                final result = await ref
                    .read(campaignProvider.notifier)
                    .createGroupChangeAppeal(
                      requestId: item['requestId'].toString(),
                      reason: reason,
                    );
                if (!mounted || result == null) return;

                // TEMPORAL: Guarda el groupChangeAppealId devuelto por el POST para permitir su resolución.
                setState(() {
                  _sessionRequests[index] = {
                    ...item,
                    'appealId': result['groupChangeAppealId']?.toString(),
                    'appealReason': reason,
                    'status': 'APPEALED',
                  };
                });
                SnackBarFormat().show(context, 'Apelación enviada.');
              },
            ),
            AppSpacing.heightSmall,
            ButtonFormat.secondary(
              label: 'Cancelar',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
      title: 'Apelar resolución',
    ).show(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CampaignState>(campaignProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final workspace = ref.watch(workspaceProvider).workspace;
    final activeClub = workspace?.clubs.firstOrNull;
    final role = RoleNavigationConfig.resolveRole(activeClub);
    final isCampaignAdmin =
        role == AppRole.clubAdmin || role == AppRole.campaignManager;
    final currentEmail = workspace?.email ?? '';

    // TEMPORAL: El admin ve todas las de la sesión; el colportor solo las propias.
    final visibleItems = isCampaignAdmin
        ? _sessionRequests
        : _sessionRequests
              .where((item) => item['userEmail'] == currentEmail)
              .toList();

    return ScaffoldFormat(
      titleAppBar: 'Apelaciones',
      isLoading: ref.watch(campaignProvider).isLoading,
      children: [
        if (!isCampaignAdmin) ...[
          ButtonFormat.primary(
            label: 'Solicitar cambio de grupo',
            onPressed: _openCreateRequestDialog,
          ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Apelar solicitud',
            onPressed: _openDirectAppealDialog,
          ),
          AppSpacing.heightMedium,
        ],
        TextFormat.subtitle(
          isCampaignAdmin
              ? 'Solicitudes y apelaciones'
              : 'Mis solicitudes de cambio',
        ),
        AppSpacing.heightSmall,
        ListViewFormat(
          itemCount: visibleItems.length,
          emptyWidget: AppIcon.noAccounts,
          emptyMessage: isCampaignAdmin
              ? 'No hay solicitudes registradas en esta sesión.'
              : 'Aún no has realizado solicitudes.',
          itemBuilder: (context, index) {
            final item = visibleItems[index];
            final realIndex = _sessionRequests.indexOf(item);
            final status = (item['status'] ?? 'SUBMITTED').toString();
            final isAppeal = item['appealId'] != null;

            return ContainerListTile(
              title: '${item['currentGroupName']} → ${item['requestedGroupName']}',
              subtitle: item['userEmail'] ?? '',
              subsubtitle: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextFormat.label(isAppeal ? 'Apelación' : 'Solicitud'),
                  _StatusBadge(status: status),
                ],
              ),
              icon: AppIcon.apelaciones,
              onPressed: () => BottomSheetFormat(
                title: 'Detalle',
                children: [
                  TextFormat.subtitle(
                    '${item['currentGroupName']} → ${item['requestedGroupName']}',
                  ),
                  AppSpacing.heightSmall,
                  _StatusBadge(status: status),
                  AppSpacing.heightMedium,
                  TextFormat.body('Motivo: ${item['reason']}'),
                  if (item['appealReason'] != null) ...[
                    AppSpacing.heightSmall,
                    TextFormat.body('Apelación: ${item['appealReason']}'),
                  ],
                  if (item['resolution'] != null) ...[
                    AppSpacing.heightSmall,
                    TextFormat.body('Resolución: ${item['resolution']}'),
                  ],
                  if (!isCampaignAdmin &&
                      status == 'REJECTED' &&
                      !isAppeal) ...[
                    AppSpacing.heightMedium,
                    ButtonFormat.primary(
                      label: 'Apelar decisión',
                      onPressed: () {
                        Navigator.pop(context);
                        _openAppealDialog(realIndex);
                      },
                    ),
                  ],
                  if (isCampaignAdmin &&
                      (status == 'SUBMITTED' || status == 'APPEALED')) ...[
                    AppSpacing.heightMedium,
                    Row(
                      children: [
                        Expanded(
                          child: ButtonFormat.secondary(
                            label: 'Rechazar',
                            onPressed: () {
                              Navigator.pop(context);
                              _openResolveDialog(
                                index: realIndex,
                                outcome: 'REJECTED',
                                isAppeal: isAppeal,
                              );
                            },
                          ),
                        ),
                        AppSpacing.widthSmall,
                        Expanded(
                          child: ButtonFormat.primary(
                            label: 'Aprobar',
                            onPressed: () {
                              Navigator.pop(context);
                              _openResolveDialog(
                                index: realIndex,
                                outcome: 'APPROVED',
                                isAppeal: isAppeal,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ).show(context),
            );
          },
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status.toUpperCase()) {
      'APPROVED' => AppColor.primary,
      'REJECTED' => AppColor.error,
      'APPEALED' => AppColor.info,
      _ => AppColor.warning,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: AppSpacing.borderMedium,
      ),
      child: TextFormat.label(
        status,
        color: color,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}
