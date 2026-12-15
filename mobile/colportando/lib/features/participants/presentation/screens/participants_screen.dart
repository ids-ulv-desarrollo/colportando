import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/display/filter_chip_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla de miembros del club o de participantes inscritos en una campaña.
class ParticipantsScreen extends ConsumerStatefulWidget {
  final String? campaignId;

  const ParticipantsScreen({super.key, this.campaignId});

  @override
  ConsumerState<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends ConsumerState<ParticipantsScreen> {
  final GlobalKey<FormState> _inviteFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _roleFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _roleReasonController = TextEditingController();
  bool _isLoading = true;
  String _selectedFilter = 'Todos';
  String _searchQuery = '';
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _roles = const [];
  final List<Map<String, dynamic>> _sessionAssignments = [];

  bool get _isCampaignMode =>
      widget.campaignId != null && widget.campaignId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadParticipants());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _emailController.dispose();
    _roleReasonController.dispose();
    super.dispose();
  }

  Future<void> _loadParticipants() async {
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    if (club == null || club.clubId.isEmpty) {
      if (mounted) {
        setState(() => _isLoading = false);
        SnackBarFormat().show(
          context,
          'No se encontró un club asignado para esta cuenta.',
          isError: true,
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final loaded = _isCampaignMode
          ? await _loadCampaignParticipants(club.clubId, widget.campaignId!)
          : await _loadClubMembers(club.clubId);
      if (!mounted) return;
      setState(() => _items = loaded);
    } catch (e) {
      if (mounted) {
        SnackBarFormat().show(
          context,
          'Error al cargar participantes: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _loadCampaignParticipants(
    String clubId,
    String campaignId,
  ) async {
    final workspaceNotifier = ref.read(workspaceProvider.notifier);
    final results = await Future.wait([
      workspaceNotifier.listClubMemberships(clubId: clubId),
      workspaceNotifier.listCampaignGroups(campaignId: campaignId),
    ]);

    final memberships = results[0]?['items'] is List
        ? List<Map<String, dynamic>>.from(results[0]!['items'])
        : <Map<String, dynamic>>[];
    final groups = results[1]?['items'] is List
        ? List<Map<String, dynamic>>.from(results[1]!['items'])
        : <Map<String, dynamic>>[];

    final memberById = {
      for (final member in memberships)
        if (member['membershipId'] != null)
          member['membershipId'].toString(): member,
    };

    final campaignNotifier = ref.read(campaignProvider.notifier);
    final overviews = await Future.wait([
      for (final group in groups)
        if ((group['groupId']?.toString() ?? '').isNotEmpty)
          campaignNotifier.getGroupOverview(
            groupId: group['groupId'].toString(),
          ),
    ]);

    final participants = <Map<String, dynamic>>[];
    for (final overview in overviews) {
      if (overview == null) continue;
      for (final participant in overview.participants) {
        final member = memberById[participant.membershipId];
        final isAssociate =
            participant.participationId == overview.associateParticipationId;
        participants.add({
          'membershipId': participant.membershipId,
          'participationId': participant.participationId,
          'displayName':
              member?['displayName']?.toString() ?? participant.membershipId,
          'email': member?['email']?.toString() ?? 'Sin correo',
          'groupName': overview.name,
          'roleLabel': isAssociate ? 'Asociado' : 'Colportor',
          'isAssociate': isAssociate,
        });
      }
    }
    return participants;
  }

  Future<List<Map<String, dynamic>>> _loadClubMembers(String clubId) async {
    final notifier = ref.read(workspaceProvider.notifier);
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    final isAdmin = RoleNavigationConfig.resolveRole(club) == AppRole.clubAdmin;
    final response = await notifier.listClubMemberships(clubId: clubId);
    if (isAdmin && mounted) {
      final rolesResp = await notifier.listClubRoles(clubId: clubId);
      if (mounted && rolesResp is List) {
        _roles = rolesResp
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    if (response != null && response['items'] is List) {
      return List<Map<String, dynamic>>.from(response['items']);
    }
    return const [];
  }

  String _roleLabel(String code, [String? fallback]) {
    final translated = GlobalLabels.translate(code);
    if (translated != code) return translated;
    return (fallback != null && fallback.trim().isNotEmpty)
        ? fallback.trim()
        : code;
  }

  Future<void> _openAssignRoleSheet(
    String clubId,
    Map<String, dynamic> member,
  ) async {
    final accountId = member['accountId']?.toString() ?? '';
    if (accountId.isEmpty || _roles.isEmpty) {
      SnackBarFormat().show(
        context,
        'No hay roles disponibles para asignar.',
        isError: true,
      );
      return;
    }
    _roleReasonController.clear();
    String? selectedCode = _roles.first['code']?.toString();
    final memberName = member['displayName']?.toString() ?? 'Miembro';

    await BottomSheetFormat.content(
      StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Form(
          key: _roleFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormat.body('Miembro: $memberName'),
              AppSpacing.heightMedium,
              DropdownFormat<String>(
                value: selectedCode,
                labelText: 'Rol del club',
                items: [
                  for (final r in _roles)
                    if ((r['code']?.toString() ?? '').isNotEmpty)
                      DropdownMenuItem(
                        value: r['code'].toString(),
                        child: TextFormat.body(
                          _roleLabel(
                            r['code'].toString(),
                            r['name']?.toString(),
                          ),
                        ),
                      ),
                ],
                validator: GlobalValidator.validateRequired,
                onChanged: (v) => setSheetState(() => selectedCode = v),
              ),
              AppSpacing.heightSmall,
              InputTextFormart(
                controller: _roleReasonController,
                labelText: 'Motivo (opcional)',
                hintText: 'Ej. Designado por junta directiva',
                maxLength: 500,
                maxLines: 2,
              ),
              AppSpacing.heightMedium,
              ButtonFormat.primary(
                label: 'Asignar rol',
                formKey: _roleFormKey,
                onPressed: () async {
                  if (selectedCode == null) return;
                  Navigator.pop(sheetCtx);
                  final reason = _roleReasonController.text.trim();
                  final result = await ref
                      .read(workspaceProvider.notifier)
                      .assignClubRole(
                        clubId: clubId,
                        accountId: accountId,
                        roleCode: selectedCode!,
                        reason: reason.isEmpty ? null : reason,
                      );
                  if (!mounted || result == null) return;
                  final assignmentId =
                      result['accessAssignmentId']?.toString() ?? '';
                  final roleName = _roleLabel(selectedCode!);
                  if (assignmentId.isNotEmpty) {
                    setState(
                      () => _sessionAssignments.insert(0, {
                        'accessAssignmentId': assignmentId,
                        'accountId': accountId,
                        'memberName': memberName,
                        'roleName': roleName,
                      }),
                    );
                  }
                  SnackBarFormat().show(
                    context,
                    'Rol $roleName asignado a $memberName.',
                  );
                },
              ),
              AppSpacing.heightSmall,
              ButtonFormat.secondary(
                label: 'Cancelar',
                onPressed: () => Navigator.pop(sheetCtx),
              ),
            ],
          ),
        ),
      ),
      title: 'Asignar rol',
    ).show<void>(context);
  }

  Future<void> _openRevokeRoleSheet(Map<String, dynamic> assignment) async {
    final assignmentId = assignment['accessAssignmentId']?.toString() ?? '';
    if (assignmentId.isEmpty) return;
    _roleReasonController.clear();
    final memberName = assignment['memberName']?.toString() ?? 'Miembro';
    final roleName = assignment['roleName']?.toString() ?? '';

    await BottomSheetFormat.content(
      Form(
        key: _roleFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.body('Miembro: $memberName'),
            AppSpacing.heightSmall,
            TextFormat.bodySecondary('Rol asignado: $roleName'),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _roleReasonController,
              labelText: 'Motivo de revocación',
              hintText: 'Indica por qué se revoca el rol',
              maxLength: 500,
              maxLines: 3,
              validator: (v) =>
                  GlobalValidator.validateRequiredMaxLength(v, 500),
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: 'Revocar rol',
              formKey: _roleFormKey,
              onPressed: () async {
                Navigator.pop(context);
                final result = await ref
                    .read(workspaceProvider.notifier)
                    .revokeAccessAssignment(
                      accessAssignmentId: assignmentId,
                      reason: _roleReasonController.text.trim(),
                    );
                if (!mounted || result == null) return;
                setState(
                  () => _sessionAssignments.removeWhere(
                    (a) => a['accessAssignmentId'] == assignmentId,
                  ),
                );
                SnackBarFormat().show(
                  context,
                  'Rol $roleName revocado a $memberName.',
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
      title: 'Revocar rol',
    ).show<void>(context);
  }

  // Envía la invitación del club al correo ingresado.
  Future<void> _handleSendInvitation() async {
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    if (club == null || club.clubId.isEmpty) {
      if (mounted) {
        setState(() => _isLoading = false);
        SnackBarFormat().show(
          context,
          'No se encontró un club asignado para esta cuenta.',
          isError: true,
        );
      }
      return;
    }

    final isSent = await ref
        .read(authProvider.notifier)
        .createInvitation(
          clubId: club.clubId,
          email: _emailController.text.trim(),
        );
    if (!mounted) return;

    if (isSent != null) {
      SnackBarFormat().show(context, 'Invitación enviada con éxito');
      _emailController.clear();
      await _loadParticipants();
    }
  }

  List<String> get _filterOptions => _isCampaignMode
      ? const ['Todos', 'Asociados', 'Colportores']
      : const ['Todos', 'Colportores', 'Aspirantes'];

  List<Map<String, dynamic>> get _filteredItems {
    return _items.where((item) {
      final name = (item['displayName'] ?? '').toString().toLowerCase();
      final matchesSearch = _searchQuery.isEmpty || name.contains(_searchQuery);
      if (!matchesSearch) return false;

      if (_selectedFilter == 'Todos') return true;
      if (_isCampaignMode) {
        final isAssociate = item['isAssociate'] == true;
        return _selectedFilter == 'Asociados' ? isAssociate : !isAssociate;
      }

      final condition = (item['memberCondition'] ?? '')
          .toString()
          .toUpperCase();
      return _selectedFilter == 'Colportores'
          ? condition == 'COLPORTOR'
          : condition == 'ASPIRANT';
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredItems;
    final options = _filterOptions;
    final activeClub = ref
        .watch(workspaceProvider)
        .workspace
        ?.clubs
        .firstOrNull;
    final canManage = RoleNavigationConfig.isManagementRole(activeClub);

    return ScaffoldFormat(
      titleAppBar: _isCampaignMode
          ? 'Participantes de campaña'
          : 'Miembros del club',
      isLoading: _isLoading,
      floatingActionButton: (!_isCampaignMode && canManage)
          ? ButtonFormat.fab(
              icon: AppIcon.addParticipant,
              label: 'Invitar participante',
              onPressed: () {
                _emailController.clear();
                BottomSheetFormat.content(
                  Form(
                    key: _inviteFormKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormat.body(
                          'Ingresa el correo electrónico de la persona para enviarle la invitación.',
                        ),
                        AppSpacing.heightMedium,
                        InputTextFormart(
                          controller: _emailController,
                          prefixIcon: AppIcon.email,
                          labelText: 'Correo electrónico',
                          hintText: 'ejemplo@correo.com',
                          maxLength: 80,
                          validator: GlobalValidator.validateEmail,
                        ),
                        AppSpacing.heightMedium,
                        ButtonFormat.primary(
                          label: 'Enviar invitación',
                          formKey: _inviteFormKey,
                          onPressed: () {
                            Navigator.pop(context);
                            _handleSendInvitation();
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
                  title: 'Invitar participante',
                ).show(context);
              },
            )
          : null,
      children: [
        InputTextFormart(
          controller: _searchController,
          hintText: 'Buscar participante',
          maxLength: 50,
          prefixIcon: AppIcon.search,
          onChanged: (query) {
            setState(() => _searchQuery = query.trim().toLowerCase());
          },
        ),
        AppSpacing.heightMedium,
        ListViewFormat(
          scrollDirection: Axis.horizontal,
          height: 38,
          itemCount: options.length,
          itemBuilder: (context, index) {
            final option = options[index];
            final count = switch (option) {
              'Todos' => _items.length,
              'Asociados' =>
                _items.where((i) => i['isAssociate'] == true).length,
              'Colportores' =>
                _isCampaignMode
                    ? _items.where((i) => i['isAssociate'] != true).length
                    : _items
                          .where(
                            (i) =>
                                (i['memberCondition'] ?? '')
                                    .toString()
                                    .toUpperCase() ==
                                'COLPORTOR',
                          )
                          .length,
              'Aspirantes' =>
                _items
                    .where(
                      (i) =>
                          (i['memberCondition'] ?? '')
                              .toString()
                              .toUpperCase() ==
                          'ASPIRANT',
                    )
                    .length,
              _ => null,
            };
            return FilterChipFormat(
              label: option,
              count: count,
              isSelected: _selectedFilter == option,
              onSelected: (_) => setState(() => _selectedFilter = option),
            );
          },
        ),
        AppSpacing.heightMedium,
        ListViewFormat(
          isLoading: _isLoading,
          emptyMessage: _searchQuery.isEmpty
              ? 'No hay participantes registrados.'
              : "No se encontraron resultados para '$_searchQuery'",
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            final item = filteredList[index];
            final rawCondition = (item['memberCondition'] ?? 'ASPIRANT')
                .toString();
            final rawMembershipStatus = (item['membershipStatus'] ?? 'ACTIVE')
                .toString();
            final subtitle = _isCampaignMode
                ? (item['email']?.toString() ?? '')
                : (item['email']?.toString() ?? '');
            final groupName = item['groupName']?.toString().trim() ?? '';
            final roleLabel = item['roleLabel']?.toString().trim() ?? '';
            final campaignFooter = [
              if (groupName.isNotEmpty) groupName,
              if (roleLabel.isNotEmpty) roleLabel,
            ].join(' · ');
            final footerText = _isCampaignMode
                ? campaignFooter
                : GlobalLabels.translate(rawCondition);
            final statusWidget = _isCampaignMode
                ? null
                : StateFormat(
                    code: 'Membresía',
                    status: rawMembershipStatus,
                    label: GlobalLabels.translate(rawMembershipStatus),
                    primaryStatus: 'ACTIVE',
                    secondaryStatus: 'SUSPENDED',
                    tertiaryStatus: 'ENDED',
                    quaternaryStatus: 'PENDING',
                  );

            return ContainerListTile(
              onPressed: () => BottomSheetFormat(
                title: 'Detalles',
                children: [
                  TextFormat.subtitle(item['displayName'] ?? 'Sin nombre'),
                  AppSpacing.heightMedium,
                  if (_isCampaignMode) ...[
                    TextFormat.body('Rol: ${item['roleLabel']}'),
                    AppSpacing.heightSmall,
                    TextFormat.body('Grupo: ${item['groupName']}'),
                  ] else ...[
                    TextFormat.subtitle(GlobalLabels.translate(rawCondition)),
                    AppSpacing.heightSmall,
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormat.body('Membresía: '),
                        StateFormat(
                          status: rawMembershipStatus,
                          label: GlobalLabels.translate(rawMembershipStatus),
                          primaryStatus: 'ACTIVE',
                          secondaryStatus: 'SUSPENDED',
                          tertiaryStatus: 'ENDED',
                          quaternaryStatus: 'PENDING',
                        ),
                      ],
                    ),
                  ],
                  AppSpacing.heightMedium,
                  Divider(height: 1, color: AppColor.glassStroke(context)),
                  AppSpacing.heightMedium,
                  TextFormat.body("Email: ${item['email'] ?? 'Sin correo'}"),
                  AppSpacing.heightSmall,
                  TextFormat.bodySecondary(
                    "ID Membresía: ${item['membershipId'] ?? ''}",
                  ),
                  if (!_isCampaignMode &&
                      RoleNavigationConfig.resolveRole(
                            ref
                                .read(workspaceProvider)
                                .workspace
                                ?.clubs
                                .firstOrNull,
                          ) ==
                          AppRole.clubAdmin) ...[
                    AppSpacing.heightMedium,
                    ButtonFormat.secondary(
                      icon: AppIcon.lockOutline,
                      label: 'Asignar rol',
                      onPressed: () {
                        final clubId =
                            ref
                                .read(workspaceProvider)
                                .workspace
                                ?.clubs
                                .firstOrNull
                                ?.clubId ??
                            '';
                        Navigator.pop(context);
                        if (clubId.isNotEmpty)
                          _openAssignRoleSheet(clubId, item);
                      },
                    ),
                    for (final assigned in _sessionAssignments.where(
                      (a) => a['accountId'] == item['accountId'],
                    )) ...[
                      AppSpacing.heightSmall,
                      ButtonFormat.secondary(
                        label: 'Revocar ${assigned['roleName']}',
                        onPressed: () {
                          Navigator.pop(context);
                          _openRevokeRoleSheet(assigned);
                        },
                      ),
                    ],
                  ],
                ],
              ).show(context),
              title: item['displayName'] ?? '',
              subtitle: subtitle.isNotEmpty ? subtitle : null,
              footerText: footerText,
              status: statusWidget,
              avatarName: (item['displayName'] ?? '').toString(),
            );
          },
        ),
      ],
    );
  }
}
