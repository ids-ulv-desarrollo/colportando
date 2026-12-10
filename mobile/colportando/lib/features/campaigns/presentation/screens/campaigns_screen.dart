import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/container_format.dart';
import 'package:colportando/core/widgets/container_list_tile_format.dart';
import 'package:colportando/core/widgets/date_picker_format.dart';
import 'package:colportando/core/widgets/dropdown_format.dart';
import 'package:colportando/core/widgets/filter_chip_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/list_view_format.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/state_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla principal de campañas de colportaje.
class CampaignsScreen extends ConsumerStatefulWidget {
  const CampaignsScreen({super.key});

  @override
  ConsumerState<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends ConsumerState<CampaignsScreen> {
  final GlobalKey<FormState> _createFormKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _startsOnController = TextEditingController();
  final TextEditingController _endsOnController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String _selectedStateFilter = "Todas";
  String _searchQuery = "";

  bool _isLoading = true;

  List<Map<String, dynamic>> _allCampaigns = [];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getCampaigns();
    });
  }

  Future<void> _getCampaigns() async {
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    if (club == null || club.clubId.isEmpty) {
      if (mounted) {
        setState(() => _isLoading = false);
        SnackBarFormat().show(
          context,
          "No se encontró un club asignado para esta cuenta.",
          isError: true,
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await ref
          .read(workspaceProvider.notifier)
          .listClubCampaigns(clubId: club.clubId);

      if (response != null && response['items'] is List) {
        setState(() {
          _allCampaigns = List<Map<String, dynamic>>.from(response['items']);
        });
      }
    } catch (e) {
      if (mounted) {
        SnackBarFormat().show(
          context,
          "Error al cargar la campañas.",
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _changeCampaignStatus(
    String campaignId,
    String newStatus,
  ) async {
    setState(() => _isLoading = true);

    final result = await ref
        .read(campaignProvider.notifier)
        .changeCampaignStatus(campaignId: campaignId, status: newStatus);

    if (!mounted) return;

    final error = ref.read(campaignProvider).errorMessage;
    if (error != null) {
      setState(() => _isLoading = false);
      SnackBarFormat().show(context, error, isError: true);
    } else if (result != null) {
      SnackBarFormat().show(context, "Estado actualizado a $newStatus");
      await _getCampaigns();
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _showChangeStatusDialog(Map<String, dynamic> campaign) {
    final campaignId = campaign['campaignId']?.toString() ?? '';
    final currentStatus = (campaign['status'] ?? 'ACTIVE')
        .toString()
        .trim()
        .toUpperCase();

    // Valores permitidos por el endpoint PUT /operations/campaigns/{id}/status
    const allowedStatuses = ['ACTIVE', 'CLOSED', 'CANCELLED'];

    String selectedStatus = allowedStatuses.contains(currentStatus)
        ? currentStatus
        : 'ACTIVE';

    BottomSheetFormat.content(
      StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownFormat<String>(
                labelText: 'Estado',
                value: selectedStatus,
                items: const [
                  DropdownMenuItem(value: 'ACTIVE', child: Text('Activa')),
                  DropdownMenuItem(value: 'CLOSED', child: Text('Cerrada')),
                  DropdownMenuItem(
                    value: 'CANCELLED',
                    child: Text('Cancelada'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setSheetState(() => selectedStatus = value);
                  }
                },
              ),
              AppSpacing.heightMedium,
              ButtonFormat.primary(
                label: 'Guardar',
                onPressed: () {
                  Navigator.pop(context);
                  if (campaignId.isNotEmpty) {
                    _changeCampaignStatus(campaignId, selectedStatus);
                  }
                },
              ),
              AppSpacing.heightSmall,
              ButtonFormat.secondary(
                label: 'Cancelar',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          );
        },
      ),
      title: 'Editar estado',
    ).show(context);
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final pickedDate = await const DatePickerFormat().show(context);

    if (pickedDate != null) {
      controller.text = GlobalFormatDate.toView(pickedDate);
    }
  }

  Future<void> _handleCreateCampaign() async {
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    if (club == null || club.clubId.isEmpty) {
      SnackBarFormat().show(
        context,
        "No se encontró un club asignado para esta cuenta.",
        isError: true,
      );
      return;
    }

    final startsOn = GlobalFormatDate.toApiFromString(_startsOnController.text);
    final endsOn = GlobalFormatDate.toApiFromString(_endsOnController.text);
    if (!GlobalFormatDate.isValidRange(start: startsOn, end: endsOn)) {
      SnackBarFormat().show(
        context,
        "La fecha de fin debe ser posterior a la fecha de inicio.",
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    final desc = _descController.text.trim();
    final data = await ref
        .read(campaignProvider.notifier)
        .createCampaign(
          clubId: club.clubId,
          name: _nameController.text.trim(),
          startsOn: startsOn,
          endsOn: endsOn,
          description: desc.isNotEmpty ? desc : null,
        );
    if (!mounted) return;

    final error = ref.read(campaignProvider).errorMessage;
    if (error != null) {
      setState(() => _isLoading = false);
      SnackBarFormat().show(context, error, isError: true);
    } else if (data != null) {
      SnackBarFormat().show(context, "Campaña creada exitosamente");
      await _getCampaigns();
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _showCreateCampaignDialog() {
    _nameController.clear();
    _startsOnController.clear();
    _endsOnController.clear();
    _descController.clear();

    BottomSheetFormat.content(
      Form(
        key: _createFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputTextFormart(
              controller: _nameController,
              prefixIcon: AppIcon.campaign,
              labelText: 'Nombre de la campaña',
              hintText: 'Ej. Campaña Verano 2026',
              maxLength: 180,
              validator: GlobalValidator.validateRequired,
            ),
            AppSpacing.heightMedium,
            Row(
              children: [
                Expanded(
                  child: InputTextFormart(
                    controller: _startsOnController,
                    labelText: 'Inicio',
                    hintText: 'Ej. 01/06/2026',
                    maxLength: 15,
                    validator: GlobalValidator.validateRequired,
                    suffixIcon: ButtonFormat.icon(
                      icon: AppIcon.calendar,
                      onPressed: () => _selectDate(_startsOnController),
                    ),
                  ),
                ),
                AppSpacing.widthSmall,
                Expanded(
                  child: InputTextFormart(
                    controller: _endsOnController,
                    labelText: 'Fin',
                    hintText: 'Ej. 01/08/2026',
                    maxLength: 15,
                    validator: GlobalValidator.validateRequired,
                    suffixIcon: ButtonFormat.icon(
                      icon: AppIcon.calendar,
                      onPressed: () => _selectDate(_endsOnController),
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.heightMedium,
            InputTextFormart(
              controller: _descController,
              prefixIcon: AppIcon.edit,
              labelText: 'Descripción (opcional)',
              hintText: 'Descripción de la campaña',
              maxLines: 3,
              maxLength: 200,
            ),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: 'Crear campaña',
              formKey: _createFormKey,
              onPressed: () {
                Navigator.pop(context);
                _handleCreateCampaign();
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
      title: 'Crear campaña',
    ).show(context);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _startsOnController.dispose();
    _endsOnController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? get _activeCampaign {
    return _allCampaigns.where((campaign) {
      final status = (campaign['status'] ?? '').toString().toUpperCase();
      final name = (campaign['name'] ?? '').toString().toLowerCase();

      final matchesSearch = _searchQuery.isEmpty || name.contains(_searchQuery);
      return status == 'ACTIVE' && matchesSearch;
    }).firstOrNull;
  }

  List<Map<String, dynamic>> get _filteredCampaigns {
    final activeCampaignId = _activeCampaign?['campaignId']?.toString();

    return _allCampaigns.where((campaign) {
      final status = (campaign['status'] ?? '').toString().toUpperCase();
      final name = (campaign['name'] ?? '').toString().toLowerCase();

      final matchesState =
          _selectedStateFilter == "Todas" ||
          (_selectedStateFilter == "Activa" && status == "ACTIVE") ||
          (_selectedStateFilter == "Proxima" && status == "PLANNED") ||
          (_selectedStateFilter == "Cerrada" && status == "CLOSED") ||
          (_selectedStateFilter == "Cancelada" && status == "CANCELLED");
      final matchesSearch = _searchQuery.isEmpty || name.contains(_searchQuery);

      final isShownInActiveContainer =
          _selectedStateFilter == 'Todas' &&
          activeCampaignId != null &&
          activeCampaignId.isNotEmpty &&
          campaign['campaignId']?.toString() == activeCampaignId;

      return matchesState && matchesSearch && !isShownInActiveContainer;
    }).toList();
  }

  void _openCampaignDetails(
    BuildContext context,
    Map<String, dynamic> campaign,
    bool canManage,
  ) {
    BottomSheetFormat(
      title: "Detalles",
      children: [
        Row(
          children: [
            Expanded(child: TextFormat.subtitle(campaign['name'])),
            if (canManage)
              ButtonFormat.icon(
                icon: AppIcon.edit,
                onPressed: () {
                  Navigator.pop(context);
                  _showChangeStatusDialog(campaign);
                },
              ),
          ],
        ),
        AppSpacing.heightMedium,
        ContainerFormat(
          children: [
            StateFormat(
              primaryStatus: 'ACTIVE',
              secondaryStatus: 'CLOSED',
              tertiaryStatus: 'CANCELLED',
              quaternaryStatus: 'PLANNED',
              status: campaign['status'],
              label: GlobalLabels.translate(campaign['status']),
            ),

            AppSpacing.heightMedium,
            TextFormat.subtitle('Periodo'),
            AppSpacing.heightSmall,
            Row(
              children: [
                Expanded(
                  child: TextFormat.body('Inicio:  ${campaign['startsOn']}'),
                ),
                Expanded(child: TextFormat.body('Fin:  ${campaign['endsOn']}')),
              ],
            ),
            AppSpacing.heightMedium,
            TextFormat.body('Participantes:  ${campaign['participantCount']}'),
            AppSpacing.heightMedium,
            TextFormat.body('Grupos:  ${campaign['groupCount']}'),
            AppSpacing.heightMedium,
            ButtonFormat.primary(
              label: "Ver grupos",
              icon: AppIcon.groups,
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(
                  context,
                  GlobalRoute.groups,
                  arguments: {
                    'campaignId': campaign['campaignId']?.toString() ?? '',
                  },
                );
              },
            ),
            if (canManage) ...[
              AppSpacing.heightMedium,
              ButtonFormat.secondary(
                label: "Ver participantes",
                icon: AppIcon.participations,
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(
                    context,
                    GlobalRoute.participants,
                    arguments: {
                      'campaignId': campaign['campaignId']?.toString() ?? '',
                    },
                  );
                },
              ),
            ],
          ],
        ),
      ],
    ).show(context);
  }

  Widget _buildCampaignTile(
    BuildContext context,
    Map<String, dynamic> campaign,
    bool canManage,
  ) {
    return ContainerListTile(
      onPressed: () => _openCampaignDetails(context, campaign, canManage),
      title: campaign["name"],
      footerText: _formatCampaignDates(campaign),
      status: StateFormat(
        status: (campaign["status"] ?? "").toString(),
        label: GlobalLabels.translate(campaign["status"]),
        primaryStatus: 'ACTIVE',
        secondaryStatus: 'CLOSED',
        tertiaryStatus: 'CANCELLED',
        quaternaryStatus: 'PLANNED',
      ),
      icon: AppIcon.campaign,
    );
  }

  String? _formatCampaignDates(Map<String, dynamic> campaign) {
    final start = campaign['startsOn']?.toString().trim() ?? '';
    final end = campaign['endsOn']?.toString().trim() ?? '';
    if (start.isEmpty && end.isEmpty) return null;
    if (start.isNotEmpty && end.isNotEmpty) return '$start - $end';
    return start.isNotEmpty ? start : end;
  }

  @override
  Widget build(BuildContext context) {
    final showActiveCampaign = _selectedStateFilter == "Todas";
    final activeCampaign = showActiveCampaign ? _activeCampaign : null;
    final filteredList = _filteredCampaigns;
    final activeClub = ref
        .watch(workspaceProvider)
        .workspace
        ?.clubs
        .firstOrNull;
    final canManage = RoleNavigationConfig.isManagementRole(activeClub);

    return ScaffoldFormat(
      titleAppBar: "Campañas",
      isLoading: _isLoading,
      floatingActionButton: canManage
          ? ButtonFormat.fab(
              icon: AppIcon.addCampaign,
              label: 'Crear campaña',
              onPressed: _showCreateCampaignDialog,
            )
          : null,
      children: [
        // Buscador por nombre
        InputTextFormart(
          controller: _searchController,
          hintText: 'Buscar campaña',
          maxLength: 50,
          prefixIcon: AppIcon.search,
          onChanged: (query) {
            setState(() {
              _searchQuery = query.trim().toLowerCase();
            });
          },
        ),
        AppSpacing.heightMedium,

        // Chips de filtro por estado con conteo real
        ListViewFormat(
          scrollDirection: Axis.horizontal,
          height: 38,
          itemCount: 5,
          itemBuilder: (context, index) {
            const options = [
              ("Todas", null, null),
              ("Activa", "ACTIVE", AppColor.primary),
              ("Proxima", "PLANNED", AppColor.warning),
              ("Cerrada", "CLOSED", AppColor.error),
              ("Cancelada", "CANCELLED", AppColor.gray),
            ];
            final (option, statusKey, dotColor) = options[index];
            final count = statusKey == null
                ? _allCampaigns.length
                : _allCampaigns
                      .where(
                        (c) =>
                            c['status']?.toString().toUpperCase() == statusKey,
                      )
                      .length;
            return FilterChipFormat(
              label: option,
              count: count,
              dotColor: dotColor,
              isSelected: _selectedStateFilter == option,
              onSelected: (_) {
                setState(() => _selectedStateFilter = option);
              },
            );
          },
        ),
        AppSpacing.heightMedium,
        if (showActiveCampaign) ...[
          if (activeCampaign != null) ...[
            TextFormat.subtitle('Campaña activa'),
            AppSpacing.heightSmall,
            Container(
              decoration: BoxDecoration(
                borderRadius: AppSpacing.borderMedium,
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: _buildCampaignTile(context, activeCampaign, canManage),
            ),
          ] else
            TextFormat.body('No hay una campaña activa.'),
          AppSpacing.heightMedium,
          if (filteredList.isNotEmpty) ...[
            TextFormat.subtitle('Historial de campañas'),
            AppSpacing.heightSmall,
          ],
        ],

        // Lista de campañas filtradas
        ListViewFormat(
          isLoading: _isLoading,
          emptyMessage: _searchQuery.isEmpty
              ? "No hay campañas en esta categoría"
              : "No se encontraron resultados para '$_searchQuery'",
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            final campaign = filteredList[index];
            return _buildCampaignTile(context, campaign, canManage);
          },
        ),
      ],
    );
  }
}
