import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/display/error_http_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/inputs/quantity_selector_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Formulario modal para registrar una adquisición de materiales de campaña.
class CreateAcquisitionForm extends ConsumerStatefulWidget {
  final WorkspaceClub club;

  const CreateAcquisitionForm({super.key, required this.club});

  @override
  ConsumerState<CreateAcquisitionForm> createState() =>
      _CreateAcquisitionFormState();
}

class _CreateAcquisitionFormState extends ConsumerState<CreateAcquisitionForm> {
  final _referenceController = TextEditingController();
  final _quantities = <String, int>{};
  List<Map<String, dynamic>> _campaigns = [];
  List<CampaignCatalog> _catalogs = [];
  String? _campaignId;
  String? _participationId;
  CampaignCatalog? _catalog;
  String? _errorMessage;
  bool _isLoadingData = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCampaigns();
    });
  }

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _loadCampaigns() async {
    setState(() {
      _isLoadingData = true;
      _errorMessage = null;
    });

    final response = await ref
        .read(workspaceProvider.notifier)
        .listClubCampaigns(clubId: widget.club.clubId);
    if (!mounted) return;

    final rawItems = response?['items'];
    setState(() {
      _isLoadingData = false;
      _campaigns = (rawItems is List ? rawItems : const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => (item['campaignId']?.toString() ?? '').isNotEmpty)
          .toList();
      if (response == null) {
        _errorMessage =
            ref.read(workspaceProvider).errorMessage ??
            'No se pudieron cargar las campañas.';
      }
    });
  }

  Future<void> _selectCampaign(String campaignId) async {
    setState(() {
      _campaignId = campaignId;
      _participationId = null;
      _catalog = null;
      _quantities.clear();
      _catalogs = [];
      _errorMessage = null;
      _isLoadingData = true;
    });

    final catalogs = await ref
        .read(catalogProvider.notifier)
        .listCampaignCatalogs(campaignId: campaignId);
    if (!mounted) return;

    final activeCatalogs = catalogs
        ?.where((catalog) => catalog.status == 'ACTIVE')
        .toList();
    final participation = activeCatalogs?.isNotEmpty == true
        ? await _loadOwnParticipation(campaignId)
        : null;
    if (!mounted) return;

    final selectError = catalogs == null
        ? (ref.read(catalogProvider).errorMessage ?? 'No se pudieron cargar los catálogos.')
        : (activeCatalogs == null || activeCatalogs.isEmpty)
        ? 'La campaña no tiene catálogos activos.'
        : participation?.error ?? (participation?.id == null ? 'No se encontró tu participación de colportor en esta campaña.' : null);

    setState(() {
      _isLoadingData = false;
      _catalogs = activeCatalogs ?? [];
      _participationId = participation?.id;
      _catalog = _catalogs.length == 1 ? _catalogs.first : null;
    });
    if (selectError != null) {
      SnackBarFormat().show(context, selectError, isError: true);
    }
  }

  Future<({String? id, String? error})> _loadOwnParticipation(
    String campaignId,
  ) async {
    final membership = widget.club.membership;
    final ownMembershipId = membership?['membershipId']?.toString();
    if (ownMembershipId == null || ownMembershipId.isEmpty) {
      return (id: null, error: null);
    }

    final workspaceParticipationId = membership?['participationId']?.toString();
    if (membership?['campaignId']?.toString() == campaignId &&
        workspaceParticipationId != null &&
        workspaceParticipationId.isNotEmpty) {
      return (id: workspaceParticipationId, error: null);
    }

    const fallbackError =
        'No se pudo verificar tu participación en la campaña.';
    final groupsResponse = await ref
        .read(workspaceProvider.notifier)
        .listCampaignGroups(campaignId: campaignId);
    if (!mounted) return (id: null, error: null);
    if (groupsResponse == null) {
      return (
        id: null,
        error: ref.read(workspaceProvider).errorMessage ?? fallbackError,
      );
    }

    final rawGroups = groupsResponse['items'];
    final groupIds = (rawGroups is List ? rawGroups : const [])
        .whereType<Map>()
        .map((group) => group['groupId']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();

    String? lookupError;
    for (final groupId in groupIds) {
      final overview = await ref
          .read(campaignProvider.notifier)
          .getGroupOverview(groupId: groupId);
      if (!mounted) return (id: null, error: null);
      if (overview == null) {
        lookupError ??=
            ref.read(campaignProvider).errorMessage ?? fallbackError;
        continue;
      }
      for (final participant in overview.participants) {
        if (participant.membershipId == ownMembershipId &&
            participant.participationId.isNotEmpty &&
            participant.participationId != overview.associateParticipationId) {
          return (id: participant.participationId, error: null);
        }
      }
    }
    return (id: null, error: lookupError);
  }

  Iterable<Map<String, dynamic>> _availableItems(
    CampaignCatalog catalog,
    DateTime acquiredAt,
  ) => catalog.items.where((item) {
    if ((item['catalogItemId']?.toString() ?? '').isEmpty) return false;
    if ((item['listPrice']?.toString() ?? '').isEmpty) return false;
    final validFrom = DateTime.tryParse(item['validFrom']?.toString() ?? '');
    final validToText = item['validTo']?.toString() ?? '';
    final validTo = DateTime.tryParse(validToText);
    final endsAt = validToText.length == 10
        ? validTo?.add(const Duration(days: 1))
        : validTo;
    return (validFrom == null || !acquiredAt.isBefore(validFrom)) &&
        (endsAt == null || acquiredAt.isBefore(endsAt));
  });

  Future<void> _save() async {
    final catalog = _catalog;
    final participationId = _participationId;
    if (ref.read(catalogProvider).isLoading ||
        catalog == null ||
        participationId == null) {
      return;
    }

    final acquiredAt = DateTime.now().toUtc();
    final availableIds = _availableItems(
      catalog,
      acquiredAt,
    ).map((item) => item['catalogItemId'].toString()).toSet();
    if (_quantities.keys.any((id) => !availableIds.contains(id))) {
      setState(() {
        _quantities.removeWhere((id, _) => !availableIds.contains(id));
        _errorMessage =
            'Cambió la vigencia de algunos materiales. Revisa el pedido.';
      });
      return;
    }

    final items = [
      for (final entry in _quantities.entries)
        {'catalogItemId': entry.key, 'quantity': entry.value},
    ];
    if (items.isEmpty) {
      setState(() {
        _errorMessage = 'Selecciona materiales con precio vigente.';
      });
      return;
    }

    setState(() => _errorMessage = null);
    final reference = _referenceController.text.trim();
    final result = await ref
        .read(catalogProvider.notifier)
        .createAcquisition(
          campaignId: catalog.campaignId,
          participationId: participationId,
          catalogId: catalog.catalogId,
          acquiredAt: acquiredAt.toIso8601String(),
          items: items,
          externalReference: reference.isEmpty ? null : reference,
        );
    if (!mounted) return;
    if (result == null) {
      setState(() {
        _errorMessage =
            ref.read(catalogProvider).errorMessage ??
            'No se pudo registrar el pedido.';
      });
      return;
    }
    SnackBarFormat().show(context, 'Pedido registrado correctamente');
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final campaignId = _campaignId;
    final catalog = _catalog;
    final isSaving = ref.watch(catalogProvider.select((s) => s.isLoading));
    final isBusy = _isLoadingData || isSaving;
    final items = catalog == null
        ? const <Map<String, dynamic>>[]
        : _availableItems(catalog, DateTime.now().toUtc()).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_campaigns.isNotEmpty)
          DropdownFormat<String>(
            labelText: 'Campaña',
            value: campaignId,
            items: [
              for (final campaign in _campaigns)
                DropdownMenuItem(
                  value: campaign['campaignId'].toString(),
                  child: TextFormat.body(campaign['name']?.toString() ?? ''),
                ),
            ],
            onChanged: isBusy
                ? null
                : (value) {
                    if (value != null) _selectCampaign(value);
                  },
          ),
        if (_isLoadingData)
          const Center(child: CircularLoading())
        else if (_errorMessage != null && _catalog == null)
          ErrorHttpFormat(
            message: _errorMessage!,
            onRetry: campaignId == null
                ? _loadCampaigns
                : () => _selectCampaign(campaignId),
          )
        else if (_campaigns.isEmpty)
          TextFormat.body('No hay campañas disponibles.')
        else if (campaignId != null && _catalogs.isNotEmpty && _participationId != null) ...[
          AppSpacing.heightMedium,
          DropdownFormat<CampaignCatalog>(
              labelText: 'Catálogo',
              value: catalog,
              items: [
                for (final option in _catalogs)
                  DropdownMenuItem(
                    value: option,
                    child: TextFormat.body(
                      '${option.name} · ${option.currency}',
                    ),
                  ),
              ],
              onChanged: isSaving
                  ? null
                  : (value) => setState(() {
                      _catalog = value;
                      _quantities.clear();
                      _errorMessage = null;
                    }),
            ),
            if (catalog != null) ...[
              AppSpacing.heightMedium,
              if (items.isEmpty)
                TextFormat.body(
                  'El catálogo no tiene materiales con precio vigente.',
                )
              else ...[
                TextFormat.subtitle('Materiales'),
                for (final item in items) ...[
                  AppSpacing.heightSmall,
                  _materialRow(item, catalog.currency, isSaving),
                ],
                AppSpacing.heightMedium,
                InputTextFormart(
                  labelText: 'Referencia externa (opcional)',
                  hintText: 'Ej. folio del pedido',
                  controller: _referenceController,
                  maxLength: 100,
                ),
                if (_errorMessage != null) ...[
                  AppSpacing.heightSmall,
                  ErrorHttpFormat(message: _errorMessage!),
                ],
                AppSpacing.heightMedium,
                ButtonFormat.primary(
                  label: 'Registrar pedido',
                  isLoading: isSaving,
                  onPressed: _save,
                ),
              ],
            ],
        ],
      ],
    );
  }

  Widget _materialRow(
    Map<String, dynamic> item,
    String currency,
    bool isSaving,
  ) {
    final id = item['catalogItemId'].toString();
    final name =
        item['name'] ??
        item['materialName'] ??
        item['code'] ??
        item['materialId'] ??
        id;
    final symbol = GlobalLabels.currencySymbol(currency);
    return ContainerFormat(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormat.body(name.toString()),
                  TextFormat.label('$symbol ${item['listPrice']} $currency'),
                ],
              ),
            ),
            AppSpacing.widthSmall,
            QuantitySelectorFormat(
              value: _quantities[id] ?? 0,
              enabled: !isSaving,
              onChanged: (quantity) => setState(() {
                if (quantity == 0) {
                  _quantities.remove(id);
                } else {
                  _quantities[id] = quantity;
                }
                _errorMessage = null;
              }),
            ),
          ],
        ),
      ],
    );
  }
}
