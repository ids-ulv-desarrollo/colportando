import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/container_format.dart';
import 'package:colportando/core/widgets/container_list_tile_format.dart';
import 'package:colportando/core/widgets/dropdown_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/campaigns/domain/entities/group_overview.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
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

  List<Map<String, dynamic>> _clubMemberships = const [];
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
    final enrolledIds = overview.participants
        .map((p) => p.membershipId)
        .toSet();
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
              prefixIcon: AppIcon.campos,
              validator: GlobalValidator.validateRequired,
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _fieldOrgController,
              labelText: 'Organización (opcional)',
              hintText: 'Ej. Asociación Norte',
              maxLength: 100,
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _fieldDescController,
              labelText: 'Descripción (opcional)',
              maxLines: 3,
              hintText: 'Ej. Sector comercial',
              maxLength: 200,
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: 'Agregar campo',
              formKey: _fieldFormKey,
              onPressed: () async {
                Navigator.pop(context);
                final org = _fieldOrgController.text.trim();
                final desc = _fieldDescController.text.trim();
                final result = await ref
                    .read(campaignProvider.notifier)
                    .createOperationalField(
                      campaignId: overview.campaignId,
                      groupId: overview.groupId,
                      name: _fieldNameController.text.trim(),
                      organization: org.isNotEmpty ? org : null,
                      description: desc.isNotEmpty ? desc : null,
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

  @override
  Widget build(BuildContext context) {
    ref.listen<CampaignState>(campaignProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final campaignState = ref.watch(campaignProvider);
    final overview = campaignState.groupOverview;
    final hasValidOverview =
        overview != null && overview.groupId == widget.groupId;

    GroupParticipant? associate;
    if (hasValidOverview && overview.associateParticipationId != null) {
      for (final participant in overview.participants) {
        if (participant.participationId == overview.associateParticipationId) {
          associate = participant;
          break;
        }
      }
    }

    final colporters = hasValidOverview
        ? overview.participants
              .where(
                (participant) =>
                    participant.participationId !=
                    overview.associateParticipationId,
              )
              .toList()
        : const <GroupParticipant>[];
    final activeClub = ref.watch(workspaceProvider).workspace?.clubs.firstOrNull;
    final canManage = RoleNavigationConfig.isManagementRole(activeClub);

    return ScaffoldFormat(
      titleAppBar: 'Detalle del grupo',
      isLoading: _isInitialLoading || campaignState.isLoading,
      children: [
        if (_isInitialLoading)
          const SizedBox.shrink()
        else if (!hasValidOverview)
          TextFormat.bodySecondary('No se pudo cargar el detalle del grupo.')
        else ...[
          TextFormat.title(overview.name),
          if (canManage) ...[
            AppSpacing.heightMedium,
            Row(
              children: [
                Expanded(
                  child: ButtonFormat.primary(
                    icon: AppIcon.person,
                    label: 'Agregar colportor',
                    onPressed: () => _openEnrollDialog(overview),
                  ),
                ),
                AppSpacing.widthSmall,
                Expanded(
                  child: ButtonFormat.secondary(
                    icon: AppIcon.asociados,
                    label: 'Designar asociado',
                    onPressed: () => _openAssignAssociateDialog(overview),
                  ),
                ),
              ],
            ),
          ],
          AppSpacing.heightMedium,
          TextFormat.subtitle('Asociado'),
          AppSpacing.heightSmall,
          if (associate == null)
            TextFormat.bodySecondary('Sin asociado designado.')
          else
            ContainerListTile(
              title: _memberDisplayName(associate.membershipId),
              subtitle:
                  _memberById(associate.membershipId)?['email']?.toString() ??
                  '',
              icon: AppIcon.asociados,
            ),
          AppSpacing.heightMedium,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextFormat.subtitle('Campos (${overview.fields.length})'),
              if (canManage)
                ButtonFormat.icon(
                  icon: AppIcon.add,
                  onPressed: () => _openCreateFieldDialog(overview),
                ),
            ],
          ),
          AppSpacing.heightSmall,
          if (overview.fields.isEmpty)
            TextFormat.bodySecondary('Sin campos asignados.')
          else
            ContainerFormat(
              children: [
                for (final field in overview.fields)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        AppIcon.campos,
                        AppSpacing.widthSmall,
                        Expanded(child: TextFormat.body(field.name)),
                      ],
                    ),
                  ),
              ],
            ),
          AppSpacing.heightMedium,
          TextFormat.subtitle('Colportores (${colporters.length})'),
          AppSpacing.heightSmall,
          if (colporters.isEmpty)
            TextFormat.bodySecondary('Sin colportores inscritos en este grupo.')
          else
            for (final participant in colporters)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ContainerListTile(
                  title: _memberDisplayName(participant.membershipId),
                  subtitle:
                      _memberById(
                        participant.membershipId,
                      )?['email']?.toString() ??
                      'Colportor',
                  icon: AppIcon.person,
                ),
              ),
        ],
      ],
    );
  }
}
