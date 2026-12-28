import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/display/avatar_format.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/display/error_http_format.dart';
import 'package:colportando/core/widgets/inputs/date_picker_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_format.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/campaigns/domain/entities/group_overview.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_di.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/campaigns/presentation/widgets/group_change_request_dialog.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla de detalle operativo de un grupo de campaña.
class DetailGroupsScreen extends ConsumerStatefulWidget {
  final String groupId;

  const DetailGroupsScreen({super.key, required this.groupId});

  @override
  ConsumerState<DetailGroupsScreen> createState() => _DetailGroupsScreenState();
}

class _DetailGroupsScreenState extends ConsumerState<DetailGroupsScreen> {
  final GlobalKey<FormState> _enrollFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _associateFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _fieldFormKey = GlobalKey<FormState>();

  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _fieldNameController = TextEditingController();
  final TextEditingController _fieldOrgController = TextEditingController();
  final TextEditingController _fieldDescController = TextEditingController();
  final TextEditingController _fieldStartsOnController =
      TextEditingController();
  final TextEditingController _fieldEndsOnController = TextEditingController();

  List<Map<String, dynamic>> _clubMemberships = const [];
  Set<String> _campaignEnrolledIds = const {};
  bool _isInitialLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _fieldNameController.dispose();
    _fieldOrgController.dispose();
    _fieldDescController.dispose();
    _fieldStartsOnController.dispose();
    _fieldEndsOnController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (widget.groupId.isEmpty) {
      setState(() => _isInitialLoading = false);
      return;
    }

    try {
      final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
      final canListMembers = RoleNavigationConfig.isManagementRole(club);
      final overviewFuture = ref
          .read(campaignProvider.notifier)
          .getGroupOverview(groupId: widget.groupId);
      final membershipsFuture =
          (canListMembers && club != null && club.clubId.isNotEmpty)
          ? ref
                .read(workspaceProvider.notifier)
                .listClubMemberships(clubId: club.clubId)
          : Future<Map<String, dynamic>?>.value(null);

      final results = await Future.wait([overviewFuture, membershipsFuture]);
      if (!mounted) return;

      final response = results[1] as Map<String, dynamic>?;
      if (response != null && response['items'] is List) {
        _clubMemberships = List<Map<String, dynamic>>.from(response['items']);
      }

      // Recolecta participantes ya inscritos en cualquier grupo de la campaña.
      final currentOverview = ref.read(campaignProvider).groupOverview;
      if (currentOverview != null && currentOverview.campaignId.isNotEmpty) {
        final enrolled = <String>{
          for (final p in currentOverview.participants) p.membershipId,
        };
        final groupsResp = await ref
            .read(workspaceProvider.notifier)
            .listCampaignGroups(campaignId: currentOverview.campaignId);
        final rawGroups = groupsResp?['items'];
        if (rawGroups is List && mounted) {
          final getOverview = ref.read(getGroupOverviewUsecaseProvider);
          final otherOverviews = await Future.wait([
            for (final g in rawGroups.whereType<Map>())
              if ((g['groupId']?.toString() ?? '').isNotEmpty &&
                  g['groupId']?.toString() != currentOverview.groupId)
                getOverview(groupId: g['groupId'].toString()),
          ]);
          for (final result in otherOverviews) {
            final data = result.data;
            if (data == null) continue;
            for (final p in data.participants) {
              enrolled.add(p.membershipId);
            }
          }
        }
        _campaignEnrolledIds = enrolled;
      }
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Map<String, dynamic>? _memberById(String membershipId) {
    for (final member in _clubMemberships) {
      if (member['membershipId']?.toString() == membershipId) return member;
    }
    return null;
  }

  String _memberDisplayName(String membershipId) {
    final member = _memberById(membershipId);
    final name = member?['displayName']?.toString();
    return (name != null && name.isNotEmpty) ? name : membershipId;
  }

  Future<void> _openEnrollDialog(GroupOverview overview) async {
    final enrolledIds = {
      ..._campaignEnrolledIds,
      for (final p in overview.participants) p.membershipId,
    };
    final availableMembers = _clubMemberships.where((member) {
      final id = member['membershipId']?.toString() ?? '';
      final condition = (member['memberCondition'] ?? '')
          .toString()
          .toUpperCase();
      return id.isNotEmpty &&
          !enrolledIds.contains(id) &&
          condition == 'COLPORTOR';
    }).toList();

    if (availableMembers.isEmpty) {
      SnackBarFormat().show(
        context,
        'No hay colportores disponibles para inscribir en este grupo.',
        isError: true,
      );
      return;
    }

    String? selectedMembershipId;

    BottomSheetFormat.content(
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Form(
            key: _enrollFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownFormat<String>(
                  labelText: 'Colportor',
                  hintText: 'Selecciona un colportor',
                  value: selectedMembershipId,
                  validator: GlobalValidator.validateRequired,
                  items: [
                    for (final member in availableMembers)
                      DropdownMenuItem(
                        value: member['membershipId']?.toString(),
                        child: Text(
                          member['displayName']?.toString() ?? 'Sin nombre',
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    setSheetState(() => selectedMembershipId = value);
                  },
                ),
                AppSpacing.heightMedium,
                ButtonFormat.primary(
                  label: 'Agregar colportor',
                  formKey: _enrollFormKey,
                  onPressed: () async {
                    if (selectedMembershipId == null) return;
                    Navigator.pop(sheetContext);
                    final result = await ref
                        .read(campaignProvider.notifier)
                        .enrollParticipation(
                          campaignId: overview.campaignId,
                          membershipId: selectedMembershipId!,
                          groupId: overview.groupId,
                        );
                    if (!mounted || result == null) return;
                    SnackBarFormat().show(
                      context,
                      'Colportor inscrito en el grupo.',
                    );
                    await _loadData();
                  },
                ),
                AppSpacing.heightSmall,
                ButtonFormat.secondary(
                  label: 'Cancelar',
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          );
        },
      ),
      title: 'Agregar colportor',
    ).show(context);
  }

  Future<void> _openAssignAssociateDialog(GroupOverview overview) async {
    if (overview.participants.isEmpty) {
      SnackBarFormat().show(
        context,
        'Primero inscribe al menos un participante en el grupo.',
        isError: true,
      );
      return;
    }

    String? selectedParticipationId = overview.associateParticipationId;
    _reasonController.clear();

    BottomSheetFormat.content(
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Form(
            key: _associateFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownFormat<String>(
                  labelText: 'Participante',
                  hintText: 'Selecciona al asociado líder',
                  value: selectedParticipationId,
                  validator: GlobalValidator.validateRequired,
                  items: [
                    for (final participant in overview.participants)
                      DropdownMenuItem(
                        value: participant.participationId,
                        child: Text(
                          _memberDisplayName(participant.membershipId),
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    setSheetState(() => selectedParticipationId = value);
                  },
                ),
                AppSpacing.heightMedium,
                InputTextFormart(
                  controller: _reasonController,
                  labelText: 'Motivo de designación',
                  hintText: 'Ej. Líder asignado para la campaña',
                  maxLength: 200,
                  validator: GlobalValidator.validateRequired,
                ),
                AppSpacing.heightMedium,
                ButtonFormat.primary(
                  label: 'Designar asociado',
                  formKey: _associateFormKey,
                  onPressed: () async {
                    if (selectedParticipationId == null) return;
                    Navigator.pop(sheetContext);
                    final result = await ref
                        .read(campaignProvider.notifier)
                        .assignGroupAssociate(
                          groupId: overview.groupId,
                          participationId: selectedParticipationId!,
                          reason: _reasonController.text.trim(),
                        );
                    if (!mounted || result == null) return;
                    SnackBarFormat().show(
                      context,
                      'Asociado designado correctamente.',
                    );
                    await ref
                        .read(campaignProvider.notifier)
                        .getGroupOverview(groupId: overview.groupId);
                  },
                ),
                AppSpacing.heightSmall,
                ButtonFormat.secondary(
                  label: 'Cancelar',
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          );
        },
      ),
      title: 'Designar asociado',
    ).show(context);
  }

  Future<void> _openCreateFieldDialog(GroupOverview overview) async {
    _fieldNameController.clear();
    _fieldOrgController.clear();
    _fieldDescController.clear();

    BottomSheetFormat.content(
      Form(
        key: _fieldFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputTextFormart(
              controller: _fieldNameController,
              labelText: 'Nombre del campo',
              hintText: 'Ej. Zona Centro',
              maxLength: 100,
              prefixIcon: AppIcon.fields,
              validator: GlobalValidator.validateRequired,
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _fieldOrgController,
              labelText: 'Organización',
              hintText: 'Ej. Asociación Norte',
              maxLength: 100,
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _fieldDescController,
              labelText: 'Descripción',
              maxLines: 3,
              hintText: 'Ej. Sector comercial',
              maxLength: 500,
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _fieldStartsOnController,
              labelText: 'Fecha de inicio',
              hintText: 'YYYY-MM-DD',
              maxLength: 10,
              validator: (v) => GlobalValidator.parseIsoDate(v ?? '') == null
                  ? 'Selecciona una fecha válida (AAAA-MM-DD)'
                  : null,
              suffixIcon: ButtonFormat.icon(
                icon: AppIcon.calendar,
                onPressed: () async {
                  final picked = await const DatePickerFormat().show(context);
                  if (picked != null) {
                    _fieldStartsOnController.text = GlobalFormatDate.toApi(
                      picked,
                    );
                  }
                },
              ),
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _fieldEndsOnController,
              labelText: 'Fecha de fin',
              hintText: 'YYYY-MM-DD',
              maxLength: 10,
              isRequired: false,
              validator: (v) => GlobalValidator.validateEndDate(
                v,
                _fieldStartsOnController.text,
              ),
              suffixIcon: ButtonFormat.icon(
                icon: AppIcon.calendar,
                onPressed: () async {
                  final picked = await const DatePickerFormat().show(context);
                  if (picked != null) {
                    _fieldEndsOnController.text = GlobalFormatDate.toApi(
                      picked,
                    );
                  }
                },
              ),
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: 'Agregar campo',
              formKey: _fieldFormKey,
              onPressed: () async {
                Navigator.pop(context);
                final org = _fieldOrgController.text.trim();
                final desc = _fieldDescController.text.trim();
                final endsOn = _fieldEndsOnController.text.trim();
                final result = await ref
                    .read(campaignProvider.notifier)
                    .createOperationalField(
                      campaignId: overview.campaignId,
                      groupId: overview.groupId,
                      name: _fieldNameController.text.trim(),
                      organization: org.isNotEmpty ? org : null,
                      description: desc.isNotEmpty ? desc : null,
                      startsOn: _fieldStartsOnController.text.trim(),
                      endsOn: endsOn.isNotEmpty ? endsOn : null,
                    );
                if (!mounted || result == null) return;
                SnackBarFormat().show(context, 'Campo agregado al grupo.');
                await ref
                    .read(campaignProvider.notifier)
                    .getGroupOverview(groupId: overview.groupId);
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
      title: 'Agregar campo',
    ).show(context);
  }

  static const GroupOverview _skeletonOverview = GroupOverview(
    groupId: '',
    campaignId: '',
    name: 'Cargando grupo',
    associateParticipationId: 'associate',
    participants: [
      GroupParticipant(
        participationId: 'associate',
        membershipId: 'Asociado del grupo',
      ),
      GroupParticipant(
        participationId: 'colporter',
        membershipId: 'Colportor del grupo',
      ),
    ],
    fields: [GroupField(fieldId: 'field', name: 'Campo asignado')],
  );

  @override
  Widget build(BuildContext context) {
    ref.listen<CampaignState>(campaignProvider, (previous, next) {
      final hasData =
          next.groupOverview != null &&
          next.groupOverview!.groupId == widget.groupId;
      if (hasData &&
          next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final campaignState = ref.watch(campaignProvider);
    final overview = campaignState.groupOverview;
    final hasValidOverview =
        overview != null && overview.groupId == widget.groupId;
    final effectiveOverview = hasValidOverview
        ? overview
        : (_isInitialLoading ? _skeletonOverview : null);

    GroupParticipant? associate;
    if (effectiveOverview != null &&
        effectiveOverview.associateParticipationId != null) {
      for (final participant in effectiveOverview.participants) {
        if (participant.participationId ==
            effectiveOverview.associateParticipationId) {
          associate = participant;
          break;
        }
      }
    }

    final colporters = effectiveOverview != null
        ? effectiveOverview.participants
              .where(
                (participant) =>
                    participant.participationId !=
                    effectiveOverview.associateParticipationId,
              )
              .toList()
        : const <GroupParticipant>[];
    final activeClub = ref
        .watch(workspaceProvider)
        .workspace
        ?.clubs
        .firstOrNull;
    final canManage = RoleNavigationConfig.isManagementRole(activeClub);

    return ScaffoldFormat(
      titleAppBar: 'Detalle del grupo',
      onRefresh: _loadData,
      isLoading: _isInitialLoading,
      children: [
        if (effectiveOverview == null)
          ErrorHttpFormat(
            message:
                campaignState.errorMessage ??
                'No se pudo cargar el detalle del grupo.',
            onRetry: _loadData,
          )
        else ...[
          TextFormat.title(effectiveOverview.name),
          if (!canManage) ...[
            AppSpacing.heightMedium,
            ButtonFormat.secondary(
              icon: AppIcon.appeals,
              label: 'Solicitar cambio de grupo',
              onPressed: () {
                BottomSheetFormat.content(
                  GroupChangeRequestDialog(
                    onCreated: (_) => Navigator.pop(context),
                  ),
                  title: 'Solicitar cambio de grupo',
                ).show(context);
              },
            ),
          ],
          if (canManage) ...[
            AppSpacing.heightMedium,
            Row(
              children: [
                Expanded(
                  child: ButtonFormat.primary(
                    icon: AppIcon.person,
                    label: 'Agregar',
                    onPressed: () => _openEnrollDialog(effectiveOverview),
                  ),
                ),
                AppSpacing.widthSmall,
                Expanded(
                  child: ButtonFormat.secondary(
                    icon: AppIcon.associates,
                    label: 'Designar',
                    onPressed: () =>
                        _openAssignAssociateDialog(effectiveOverview),
                  ),
                ),
              ],
            ),
          ],
          AppSpacing.heightMedium,
          TextFormat.subtitle('Asociado'),
          AppSpacing.heightSmall,
          if (associate == null)
            ListViewFormat(
              itemCount: 0,
              emptyWidget: AppIcon.associates,
              emptyMessage: 'Sin asociado designado.',
              itemBuilder: (_, _) => const SizedBox.shrink(),
            )
          else
            ContainerListTile(
              title: _memberDisplayName(associate.membershipId),
              subtitle:
                  _memberById(associate.membershipId)?['email']?.toString() ??
                  '',
              avatarName: _memberDisplayName(associate.membershipId),
            ),
          AppSpacing.heightMedium,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextFormat.subtitle(
                'Campos (${effectiveOverview.fields.length})',
              ),
              if (canManage)
                ButtonFormat.icon(
                  icon: AppIcon.add,
                  onPressed: () => _openCreateFieldDialog(effectiveOverview),
                ),
            ],
          ),
          AppSpacing.heightSmall,
          if (effectiveOverview.fields.isEmpty)
            ListViewFormat(
              itemCount: 0,
              emptyWidget: AppIcon.fields,
              emptyMessage: 'Este grupo aún no tiene campos.',
              itemBuilder: (_, _) => const SizedBox.shrink(),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final field in effectiveOverview.fields)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: context.colorScheme.onSurface.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon.fields,
                        AppSpacing.widthSmall,
                        Flexible(child: TextFormat.body(field.name)),
                      ],
                    ),
                  ),
              ],
            ),
          AppSpacing.heightMedium,
          TextFormat.subtitle('Colportores (${colporters.length})'),
          AppSpacing.heightSmall,
          if (colporters.isEmpty)
            ListViewFormat(
              itemCount: 0,
              emptyWidget: AppIcon.person,
              emptyMessage: 'Sin colportores inscritos en este grupo.',
              itemBuilder: (_, _) => const SizedBox.shrink(),
            )
          else
            ContainerFormat(
              padding: EdgeInsets.zero,
              children: [
                for (var i = 0; i < colporters.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 68,
                      color: context.colorScheme.onSurface.withValues(
                        alpha: 0.08,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        AvatarFormat(
                          name: _memberDisplayName(colporters[i].membershipId),
                        ),
                        AppSpacing.widthMedium,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormat.subtitle(
                                _memberDisplayName(colporters[i].membershipId),
                              ),
                              TextFormat.bodySecondary(
                                _memberById(
                                      colporters[i].membershipId,
                                    )?['email']?.toString() ??
                                    'Colportor',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ],
    );
  }
}
