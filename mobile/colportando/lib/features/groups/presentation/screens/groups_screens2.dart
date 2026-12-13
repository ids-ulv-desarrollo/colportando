import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla de grupos operativos de la campaña.
class GroupsScreens extends ConsumerStatefulWidget {
  final String campaignId;
  const GroupsScreens({super.key, required this.campaignId});

  @override
  ConsumerState<GroupsScreens> createState() => _GroupsScreensState();
}

class _GroupsScreensState extends ConsumerState<GroupsScreens> {
  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _groupDescController = TextEditingController();
  final GlobalKey<FormState> _dialogFormKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String _searchQuery = '';
  String _resolvedCampaignId = '';
  List<Map<String, dynamic>> _allGroups = [];

  @override
  void dispose() {
    _searchController.dispose();
    _groupNameController.dispose();
    _groupDescController.dispose();
    super.dispose();
  }

  Future<void> _getGroups() async {
    setState(() => _isLoading = true);
    try {
      final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
      if (club == null || club.clubId.isEmpty) {
        if (mounted) {
          SnackBarFormat().show(
            context,
            "No se encontró un club asignado.",
            isError: true,
          );
        }
        return;
      }

      String campaignId = _resolvedCampaignId.isNotEmpty
          ? _resolvedCampaignId
          : widget.campaignId;
      if (campaignId.isEmpty) {
        final campaignData = await ref
            .read(workspaceProvider.notifier)
            .listClubCampaigns(clubId: club.clubId);

        final campaigns = campaignData?['items'] as List<dynamic>?;
        if (campaigns != null && campaigns.isNotEmpty) {
          campaignId = campaigns.first['campaignId']?.toString() ?? '';
        }
      }
      if (campaignId.isEmpty) {
        if (mounted) {
          SnackBarFormat().show(
            context,
            "No hay campañas registradas para listar grupos.",
            isError: true,
          );
        }
        return;
      }
      _resolvedCampaignId = campaignId;

      final groupsData = await ref
          .read(workspaceProvider.notifier)
          .listCampaignGroups(campaignId: campaignId);
      if (groupsData != null && groupsData['items'] is List && mounted) {
        setState(() {
          _allGroups = List<Map<String, dynamic>>.from(groupsData['items']);
        });
      }
    } catch (e) {
      if (mounted) {
        SnackBarFormat().show(
          context,
          "Error al cargar grupos: $e",
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleCreateGroup() async {
    final campaignId = _resolvedCampaignId.isNotEmpty
        ? _resolvedCampaignId
        : widget.campaignId;
    if (campaignId.isEmpty) {
      if (mounted) {
        SnackBarFormat().show(
          context,
          "No hay campaña activa seleccionada.",
          isError: true,
        );
      }
      return;
    }

    final result = await ref
        .read(campaignProvider.notifier)
        .createCampaignGroup(
          campaignId: campaignId,
          name: _groupNameController.text.trim(),
          description: _groupDescController.text.trim().isNotEmpty
              ? _groupDescController.text.trim()
              : null,
        );
    if (!mounted) return;

    final error = ref.read(campaignProvider).errorMessage;
    if (error != null) {
      SnackBarFormat().show(context, error, isError: true);
    } else if (result != null) {
      SnackBarFormat().show(context, 'Grupo creado exitosamente.');
      _groupNameController.clear();
      _groupDescController.clear();
      await _getGroups();
    }
  }

  @override
  void initState() {
    super.initState();
    _resolvedCampaignId = widget.campaignId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getGroups();
    });
  }

  // Filtra grupos por nombre.
  List<Map<String, dynamic>> get _filteredGroups {
    if (_searchQuery.isEmpty) return _allGroups;
    return _allGroups.where((group) {
      final name = (group['name'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredGroups;
    final activeClub = ref
        .watch(workspaceProvider)
        .workspace
        ?.clubs
        .firstOrNull;
    final canManage = RoleNavigationConfig.isManagementRole(activeClub);

    return ScaffoldFormat(
      titleAppBar: "Grupos",
      isLoading: _isLoading,
      floatingActionButton: canManage
          ? ButtonFormat.fab(
              label: 'Crear grupo',
              onPressed: () {
                _groupNameController.clear();
                _groupDescController.clear();

                BottomSheetFormat.content(
                  Form(
                    key: _dialogFormKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InputTextFormart(
                          controller: _groupNameController,
                          labelText: 'Nombre del grupo',
                          hintText: 'Ej. Grupo Alpha',
                          maxLength: 30,
                          prefixIcon: AppIcon.groups,
                          validator: GlobalValidator.validateRequired,
                        ),
                        AppSpacing.heightMedium,
                        InputTextFormart(
                          controller: _groupDescController,
                          labelText: 'Descripción (opcional)',
                          maxLines: 3,
                          hintText: 'Ej. Descripción del grupo',
                          maxLength: 100,
                        ),
                        AppSpacing.heightMedium,
                        ButtonFormat.primary(
                          label: 'Crear grupo',
                          formKey: _dialogFormKey,
                          onPressed: () {
                            Navigator.pop(context);
                            _handleCreateGroup();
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
                  title: 'Crear grupo',
                ).show(context);
              },
            )
          : null,
      children: [
        InputTextFormart(
          controller: _searchController,
          hintText: 'Buscar grupo',
          maxLength: 50,
          prefixIcon: AppIcon.search,
          onChanged: (query) {
            setState(() {
              _searchQuery = query.trim().toLowerCase();
            });
          },
        ),
        AppSpacing.heightMedium,
        ListViewFormat(
          isLoading: _isLoading,
          emptyMessage: _searchQuery.isEmpty
              ? "No hay grupos en esta campaña"
              : "No se encontraron resultados para '$_searchQuery'",
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            final group = filteredList[index];
            return ContainerListTile(
              icon: AppIcon.groups,
              title: group['name'] ?? 'Sin nombre',
              subtitle:
                  "Participantes: ${group['participantCount'] ?? 0} · Campos: ${group['fieldCount'] ?? 0}",
              onPressed: () {
                final groupId = group['groupId']?.toString() ?? '';
                if (groupId.isEmpty) return;
                Navigator.pushNamed(
                  context,
                  GlobalRoute.detailGroup,
                  arguments: {'groupId': groupId},
                ).then((_) => _getGroups());
              },
            );
          },
        ),
      ],
    );
  }
}
