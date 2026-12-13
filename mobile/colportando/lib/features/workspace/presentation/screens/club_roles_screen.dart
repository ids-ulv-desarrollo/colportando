import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/display/error_http_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla para asignar y revocar roles del sistema dentro del club (CLUB_ADMIN).
class ClubRolesScreen extends ConsumerStatefulWidget {
  const ClubRolesScreen({super.key});

  @override
  ConsumerState<ClubRolesScreen> createState() => _ClubRolesScreenState();
}

class _ClubRolesScreenState extends ConsumerState<ClubRolesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String _search = '';
  bool _isLoadingData = false;
  List<Map<String, dynamic>> _members = const [];
  List<Map<String, dynamic>> _roles = const [];

  // TEMPORAL: El backend no expone un GET de asignaciones activas;
  // se conservan en memoria las asignaciones creadas en esta sesión para poder revocarlas.
  final List<Map<String, dynamic>> _sessionAssignments = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadData);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  String? get _clubId =>
      ref.read(workspaceProvider).workspace?.clubs.firstOrNull?.clubId;

  Future<void> _loadData() async {
    final clubId = _clubId;
    if (clubId == null || clubId.isEmpty) return;

    setState(() => _isLoadingData = true);
    final notifier = ref.read(workspaceProvider.notifier);
    final membersResp = await notifier.listClubMemberships(clubId: clubId);
    final rolesResp = await notifier.listClubRoles(clubId: clubId);
    if (!mounted) return;

    final rawMembers = membersResp?['items'];
    final members = rawMembers is List
        ? rawMembers
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];

    final roles = rolesResp is List
        ? rolesResp
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];

    setState(() {
      _members = members;
      _roles = roles;
      _isLoadingData = false;
    });
  }

  String _memberDisplayName(Map<String, dynamic> member) {
    final displayName = member['displayName']?.toString().trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final email = member['email']?.toString().trim();
    if (email != null && email.isNotEmpty) return email;
    return member['accountId']?.toString() ?? 'Miembro';
  }

  String _roleLabel(String code, [String? fallbackName]) {
    final translated = GlobalLabels.translate(code);
    if (translated != code) return translated;
    if (fallbackName != null && fallbackName.trim().isNotEmpty) {
      return fallbackName.trim();
    }
    return code;
  }

  Future<void> _openAssignRoleSheet(Map<String, dynamic> member) async {
    final clubId = _clubId;
    final accountId = member['accountId']?.toString() ?? '';
    if (clubId == null || accountId.isEmpty) return;

    if (_roles.isEmpty) {
      SnackBarFormat().show(
        context,
        'No se pudieron cargar los roles disponibles del club.',
        isError: true,
      );
      return;
    }

    _reasonController.clear();
    String? selectedRoleCode = _roles.first['code']?.toString();
    final memberName = _memberDisplayName(member);

    await BottomSheetFormat.content(
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormat.body('Miembro: $memberName'),
                AppSpacing.heightMedium,
                DropdownFormat<String>(
                  value: selectedRoleCode,
                  labelText: 'Rol del club',
                  items: [
                    for (final role in _roles)
                      if ((role['code']?.toString() ?? '').isNotEmpty)
                        DropdownMenuItem(
                          value: role['code'].toString(),
                          child: TextFormat.body(
                            _roleLabel(
                              role['code'].toString(),
                              role['name']?.toString(),
                            ),
                          ),
                        ),
                  ],
                  validator: GlobalValidator.validateRequired,
                  onChanged: (value) =>
                      setSheetState(() => selectedRoleCode = value),
                ),
                AppSpacing.heightSmall,
                InputTextFormart(
                  controller: _reasonController,
                  labelText: 'Motivo (opcional)',
                  hintText: 'Ej. Designado por junta directiva',
                  maxLength: 500,
                  maxLines: 2,
                ),
                AppSpacing.heightMedium,
                ButtonFormat.primary(
                  label: 'Asignar rol',
                  formKey: _formKey,
                  onPressed: () async {
                    if (selectedRoleCode == null) return;
                    Navigator.pop(sheetContext);

                    final reason = _reasonController.text.trim();
                    final result = await ref
                        .read(workspaceProvider.notifier)
                        .assignClubRole(
                          clubId: clubId,
                          accountId: accountId,
                          roleCode: selectedRoleCode!,
                          reason: reason.isEmpty ? null : reason,
                        );
                    if (!mounted || result == null) return;

                    final assignmentId =
                        result['accessAssignmentId']?.toString() ?? '';
                    final roleName = _roleLabel(selectedRoleCode!);
                    if (assignmentId.isNotEmpty) {
                      setState(() {
                        _sessionAssignments.insert(0, {
                          'accessAssignmentId': assignmentId,
                          'memberName': memberName,
                          'accountId': accountId,
                          'roleCode': selectedRoleCode!,
                          'roleName': roleName,
                          'status': result['status']?.toString() ?? 'ACTIVE',
                        });
                      });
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
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          );
        },
      ),
      title: 'Asignar rol',
    ).show<void>(context);
  }

  Future<void> _openRevokeSheet(int index) async {
    final item = _sessionAssignments[index];
    final assignmentId = item['accessAssignmentId']?.toString() ?? '';
    if (assignmentId.isEmpty) return;

    _reasonController.clear();
    final memberName = item['memberName']?.toString() ?? 'Miembro';
    final roleName = item['roleName']?.toString() ?? '';

    await BottomSheetFormat.content(
      Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.body('Miembro: $memberName'),
            AppSpacing.heightSmall,
            TextFormat.bodySecondary('Rol asignado: $roleName'),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _reasonController,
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
              formKey: _formKey,
              onPressed: () async {
                Navigator.pop(context);
                final reason = _reasonController.text.trim();
                final result = await ref
                    .read(workspaceProvider.notifier)
                    .revokeAccessAssignment(
                      accessAssignmentId: assignmentId,
                      reason: reason,
                    );
                if (!mounted || result == null) return;

                setState(() => _sessionAssignments.removeAt(index));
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

  @override
  Widget build(BuildContext context) {
    ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      if (_members.isNotEmpty && next.errorMessage != null && next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final workspaceState = ref.watch(workspaceProvider);
    final isLoading = _isLoadingData || workspaceState.isLoading;
    final filteredMembers = _members.where((member) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      final name = _memberDisplayName(member).toLowerCase();
      final email = (member['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();

    return ScaffoldFormat(
      titleAppBar: 'Roles y accesos',
      onRefresh: _loadData,
      isLoading: isLoading && _members.isEmpty,
      children: [
        InputTextFormart(
          controller: _searchController,
          hintText: 'Buscar miembro del club',
          prefixIcon: AppIcon.search,
          maxLength: 60,
          onChanged: (value) => setState(() => _search = value.trim()),
        ),
        AppSpacing.heightMedium,
        if (_sessionAssignments.isNotEmpty) ...[
          TextFormat.subtitle('Asignaciones de esta sesión'),
          AppSpacing.heightSmall,
          for (var i = 0; i < _sessionAssignments.length; i++) ...[
            ContainerListTile(
              title: _sessionAssignments[i]['memberName'].toString(),
              subtitle: _sessionAssignments[i]['roleName'].toString(),
              icon: AppIcon.lockOutline,
              onPressed: () => _openRevokeSheet(i),
              subsubtitle: TextFormat.label(
                'Toca para revocar',
                color: AppColor.error,
              ),
            ),
            AppSpacing.heightSmall,
          ],
          AppSpacing.heightMedium,
        ],
        TextFormat.subtitle('Miembros del club'),
        AppSpacing.heightSmall,
        if (_isLoadingData && _members.isEmpty)
          const Center(child: CircularLoading())
        else if (workspaceState.errorMessage != null && _members.isEmpty)
          ErrorHttpFormat(message: workspaceState.errorMessage!, onRetry: _loadData)
        else
          ListViewFormat(
            itemCount: filteredMembers.length,
            emptyWidget: AppIcon.noAccounts,
            emptyMessage: 'No hay miembros que coincidan.',
            itemBuilder: (context, index) {
              final member = filteredMembers[index];
              final condition = (member['condition'] ?? '').toString();
              final displayName = _memberDisplayName(member);
              return ContainerListTile(
                title: displayName,
                subtitle: (member['email'] ?? '').toString(),
                avatarName: displayName,
                onPressed: () => _openAssignRoleSheet(member),
                subsubtitle: condition.isEmpty
                    ? null
                    : StateFormat(
                        code: 'Condición',
                        status: condition,
                        label: GlobalLabels.translate(condition),
                        primaryStatus: 'COLPORTOR',
                        secondaryStatus: 'ENDED',
                        tertiaryStatus: 'ASPIRANT',
                      ),
              );
            },
          ),
      ],
    );
  }
}
