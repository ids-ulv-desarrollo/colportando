import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/display/icon_format.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/inputs/date_picker_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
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
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _startsOnController = TextEditingController();
  final TextEditingController _endsOnController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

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
    _nameController.dispose();
    _startsOnController.dispose();
    _endsOnController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? get _activeCampaign => _allCampaigns
      .where((c) => (c['status'] ?? '').toString().toUpperCase() == 'ACTIVE')
      .firstOrNull;

  List<Map<String, dynamic>> get _historyCampaigns {
    final activeId = _activeCampaign?['campaignId']?.toString();
    return _allCampaigns
        .where(
          (c) => activeId == null || c['campaignId']?.toString() != activeId,
        )
        .toList();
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
        AppSpacing.heightSmall,
        StateFormat(
          primaryStatus: 'ACTIVE',
          secondaryStatus: 'CLOSED',
          tertiaryStatus: 'CANCELLED',
          quaternaryStatus: 'PLANNED',
          status: campaign['status'],
          label: GlobalLabels.translate(campaign['status']),
        ),
        AppSpacing.heightMedium,
        Divider(height: 1, color: AppColor.glassStroke(context)),
        AppSpacing.heightMedium,
        TextFormat.subtitle('Periodo'),
        AppSpacing.heightSmall,
        Row(
          children: [
            Expanded(child: TextFormat.body('Inicio: ${campaign['startsOn']}')),
            Expanded(child: TextFormat.body('Fin: ${campaign['endsOn']}')),
          ],
        ),
        AppSpacing.heightMedium,
        Row(
          children: [
            Expanded(
              child: TextFormat.body(
                'Participantes: ${campaign['participantCount']}',
              ),
            ),
            Expanded(
              child: TextFormat.body('Grupos: ${campaign['groupCount']}'),
            ),
          ],
        ),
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
          AppSpacing.heightSmall,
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
    ).show(context);
  }

  Widget _metricBox(BuildContext context, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [TextFormat.label(label), TextFormat.subtitle(value)],
      ),
    );
  }

  Widget _buildHistoryRow(
    BuildContext context,
    Map<String, dynamic> campaign,
    bool canManage,
  ) {
    final dates = _formatCampaignDates(campaign);
    final status = (campaign["status"] ?? "").toString();
    return InkWell(
      onTap: () => _openCampaignDetails(context, campaign, canManage),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const IconFormat(icon: AppIcon.campaign),
            AppSpacing.widthMedium,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormat.subtitle(campaign["name"] ?? ''),
                  AppSpacing.heightSmall,
                  Row(
                    children: [
                      if (dates != null)
                        Expanded(child: TextFormat.label(dates))
                      else
                        const Spacer(),
                      AppSpacing.widthSmall,
                      StateFormat(
                        status: status,
                        label: GlobalLabels.translate(status),
                        primaryStatus: 'ACTIVE',
                        secondaryStatus: 'CLOSED',
                        tertiaryStatus: 'CANCELLED',
                        quaternaryStatus: 'PLANNED',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AppSpacing.widthSmall,
            AppIcon.arrowRight,
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignTile(
    BuildContext context,
    Map<String, dynamic> campaign,
    bool canManage,
  ) {
    final participants = campaign['participantCount'];
    final groups = campaign['groupCount'];
    final hasMetrics = participants != null || groups != null;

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
      body: hasMetrics
          ? Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _metricBox(
                      context,
                      'Participantes',
                      '${participants ?? 0}',
                    ),
                  ),
                  AppSpacing.widthSmall,
                  Expanded(
                    child: _metricBox(context, 'Grupos', '${groups ?? 0}'),
                  ),
                ],
              ),
            )
          : null,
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
    final activeCampaign = _activeCampaign;
    final historyList = _historyCampaigns;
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
        if (activeCampaign != null) ...[
          TextFormat.subtitle('Campaña activa'),
          AppSpacing.heightSmall,
          _buildCampaignTile(context, activeCampaign, canManage),
          if (historyList.isNotEmpty) AppSpacing.heightMedium,
        ] else if (historyList.isNotEmpty) ...[
          TextFormat.bodySecondary('No hay una campaña activa.'),
          AppSpacing.heightMedium,
        ],
        if (historyList.isNotEmpty) ...[
          TextFormat.subtitle('Historial de campañas'),
          AppSpacing.heightSmall,
        ],

        // Lista de campañas en un solo contenedor con divisores.
        if (_isLoading || (historyList.isEmpty && activeCampaign == null))
          ListViewFormat(
            isLoading: _isLoading,
            emptyMessage: 'No hay campañas registradas.',
            itemCount: 0,
            itemBuilder: (_, _) => const SizedBox.shrink(),
          )
        else if (historyList.isNotEmpty)
          ContainerFormat(
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < historyList.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 68,
                    color: context.colorScheme.onSurface.withValues(
                      alpha: 0.08,
                    ),
                  ),
                _buildHistoryRow(context, historyList[i], canManage),
              ],
            ],
          ),
      ],
    );
  }
}
