import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/container_format.dart';
import 'package:colportando/core/widgets/container_list_tile_format.dart';
import 'package:colportando/core/widgets/list_view_format.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/state_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/Materials/presentation/riverpod/books_riverpod.dart';
import 'package:colportando/features/Materials/presentation/screens/books_screen.dart';
import 'package:colportando/features/Materials/presentation/screens/categories_screen.dart';
import 'package:colportando/features/Materials/presentation/screens/create_catalog_form.dart';
import 'package:colportando/features/Materials/presentation/screens/resources_screen.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MaterialsScreen extends ConsumerStatefulWidget {
  const MaterialsScreen({super.key});

  @override
  ConsumerState<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends ConsumerState<MaterialsScreen> {
  String? _clubId;
  String? _selectedCampaignId;
  String? _errorMessage;
  bool _isLoading = true;
  List<Map<String, String>> _campaigns = [];
  List<CampaignCatalog> _catalogs = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCampaigns();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(workspaceProvider, (_, next) {
      final clubs = next.workspace?.clubs ?? const [];
      if (clubs.isNotEmpty && clubs.first.clubId != _clubId) {
        _loadCampaigns();
      } else if (clubs.isEmpty && !next.isLoading && _clubId == null) {
        _loadCampaigns();
      }
    });

    final availableBooks = ref
        .watch(booksProvider)
        .map((book) => book.name)
        .toList();
    final campaignId = _selectedCampaignId;
    final selectedCampaignIsValid = _campaigns.any(
      (campaign) => campaign['campaignId'] == campaignId,
    );

    return ScaffoldFormat(
      titleAppBar: 'Materiales',
      onRefresh: _loadCampaigns,
      children: [
        ContainerFormat(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BooksScreen()),
          ),
          children: [
            Row(
              children: [
                AppIcon.libro,
                const SizedBox(width: 10),
                TextFormat.title('Libros'),
                const Spacer(),
                AppIcon.arrowRight,
              ],
            ),
          ],
        ),
        const SizedBox(height: 15),
        ContainerFormat(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ResourcesScreen()),
          ),
          children: [
            Row(
              children: [
                AppIcon.file,
                const SizedBox(width: 10),
                TextFormat.title('Recursos'),
                const Spacer(),
                AppIcon.arrowRight,
              ],
            ),
          ],
        ),
        const SizedBox(height: 15),
        ContainerFormat(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CategoriesScreen(availableBooks: availableBooks),
            ),
          ),
          children: [
            Row(
              children: [
                AppIcon.categoria,
                const SizedBox(width: 10),
                TextFormat.title('Categorías'),
                const Spacer(),
                AppIcon.arrowRight,
              ],
            ),
          ],
        ),
        const SizedBox(height: 15),
        TextFormat.title('Catálogos'),
        const SizedBox(height: 12),
        if (_campaigns.isNotEmpty)
          DropdownButtonFormField<String>(
            value: selectedCampaignIsValid ? campaignId : null,
            decoration: const InputDecoration(labelText: 'Campaña'),
            items: [
              for (final campaign in _campaigns)
                DropdownMenuItem(
                  value: campaign['campaignId'],
                  child: Text(
                    '${campaign['name']} · ${_campaignStatusLabel(campaign['status']!)}',
                  ),
                ),
            ],
            onChanged: _isLoading
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCampaignId = value;
                        _catalogs = [];
                      });
                      _loadCatalogs(value);
                    }
                  },
          ),
        const SizedBox(height: 12),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_errorMessage != null)
          Column(
            children: [
              TextFormat.bodySecondary(_errorMessage!, color: AppColor.error),
              const SizedBox(height: 8),
              ButtonFormat.secondary(
                label: 'Reintentar',
                onPressed: _loadCampaigns,
              ),
            ],
          )
        else if (_selectedCampaignId == null)
          TextFormat.subtitle('No hay campañas activas o próximas disponibles.')
        else if (_catalogs.isEmpty)
          ListViewFormat(
            itemCount: 0,
            emptyMessage: 'No hay catálogos para esta campaña.',
            itemBuilder: (context, index) => const SizedBox.shrink(),
          )
        else
          for (final catalog in _catalogs) ...[
            _CampaignCatalogTile(
              catalog: catalog,
              onDetails: () => _showCatalogDetails(context, catalog),
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 12),
        ButtonFormat.primary(
          label: 'Crear catálogo',
          onPressed: _openCreateCatalog,
          isLoading: _isLoading,
        ),
      ],
    );
  }

  Future<void> _loadCampaigns() async {
    final workspaceState = ref.read(workspaceProvider);
    final clubs = workspaceState.workspace?.clubs ?? const [];
    if (clubs.isEmpty) {
      if (workspaceState.isLoading) return;
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            workspaceState.errorMessage ??
            'No se encontró un club asignado para esta cuenta.';
      });
      return;
    }

    final club = clubs.first;
    _clubId = club.clubId;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    Map<String, dynamic>? response;
    try {
      response = await ref
          .read(workspaceProvider.notifier)
          .listClubCampaigns(clubId: club.clubId);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (!mounted) return;

    final rawItems = response?['items'];
    if (rawItems is! List) {
      setState(() {
        _errorMessage =
            ref.read(workspaceProvider).errorMessage ??
            'No se pudieron cargar las campañas.';
      });
      return;
    }

    final campaigns = <Map<String, String>>[];
    for (final item in rawItems) {
      if (item is! Map) continue;
      final campaignId = item['campaignId']?.toString() ?? '';
      final name = item['name']?.toString() ?? '';
      final status = item['status']?.toString().trim().toUpperCase() ?? '';
      if (campaignId.isEmpty ||
          name.isEmpty ||
          (status != 'ACTIVE' && status != 'PLANNED')) {
        continue;
      }
      campaigns.add({'campaignId': campaignId, 'name': name, 'status': status});
    }

    Map<String, String>? selectedCampaign;
    for (final campaign in campaigns) {
      if (campaign['campaignId'] == _selectedCampaignId) {
        selectedCampaign = campaign;
        break;
      }
    }
    final activeCampaign = campaigns.where(
      (campaign) => campaign['status'] == 'ACTIVE',
    );
    final defaultCampaign = activeCampaign.isNotEmpty
        ? activeCampaign.first
        : campaigns.isEmpty
        ? null
        : campaigns.first;

    setState(() {
      _campaigns = campaigns;
      _selectedCampaignId =
          selectedCampaign?['campaignId'] ?? defaultCampaign?['campaignId'];
      _catalogs = [];
      _errorMessage = campaigns.isEmpty
          ? 'No hay campañas activas o próximas disponibles.'
          : null;
    });

    final selectedId = _selectedCampaignId;
    if (selectedId != null) await _loadCatalogs(selectedId);
  }

  Future<void> _loadCatalogs(String campaignId) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    List<CampaignCatalog>? catalogs;
    try {
      catalogs = await ref
          .read(catalogProvider.notifier)
          .listCampaignCatalogs(campaignId: campaignId);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (!mounted) return;

    final loadedCatalogs = catalogs;
    if (loadedCatalogs == null) {
      setState(() {
        _errorMessage =
            ref.read(catalogProvider).errorMessage ??
            'No se pudieron cargar los catálogos.';
      });
      return;
    }

    setState(() {
      _catalogs = loadedCatalogs;
      _errorMessage = null;
    });
  }

  Future<void> _openCreateCatalog({CampaignCatalog? sourceCatalog}) async {
    final clubId = _clubId;
    final initialCampaignId = sourceCatalog?.campaignId ?? _selectedCampaignId;
    if (clubId == null || initialCampaignId == null) return;

    final createdCampaignId = await BottomSheetFormat.content(
      CreateCatalogForm(
        clubId: clubId,
        campaigns: _campaigns,
        initialCampaignId: initialCampaignId,
        sourceCatalog: sourceCatalog,
      ),
      title: sourceCatalog == null ? 'Nuevo catálogo' : 'Reutilizar catálogo',
    ).show<String>(context);
    if (createdCampaignId == null || !mounted) return;

    setState(() => _selectedCampaignId = createdCampaignId);
    await _loadCatalogs(createdCampaignId);
  }

  Future<void> _showCatalogDetails(
    BuildContext context,
    CampaignCatalog catalog,
  ) async {
    final campaign = _campaigns.firstWhere(
      (item) => item['campaignId'] == catalog.campaignId,
      orElse: () => const {'name': 'Campaña'},
    );
    final nextStatus = switch (catalog.status) {
      'DRAFT' => 'ACTIVE',
      'ACTIVE' => 'CLOSED',
      _ => null,
    };
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(catalog.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Campaña: ${campaign['name']}'),
            StateFormat(
              code: 'Estado',
              status: catalog.status,
              label: _catalogStatusLabel(catalog.status),
              primaryStatus: 'ACTIVE',
              secondaryStatus: 'CLOSED',
              tertiaryStatus: 'DRAFT',
            ),
            Text('Tipo de origen: ${catalog.sourceType}'),
            Text('Nombre del origen: ${catalog.sourceName}'),
            Text('Fecha de corte: ${catalog.sourceCutAt}'),
            Text('Moneda: ${catalog.currency}'),
            Text('Libros incluidos: ${catalog.items.length}'),
          ],
        ),
        actions: [
          if (nextStatus != null)
            SizedBox(
              width: 300,
              height: 48,
              child: nextStatus == 'ACTIVE'
                  ? ButtonFormat.primary(
                      label: 'Publicar catálogo',
                      onPressed: () => Navigator.pop(context, nextStatus),
                    )
                  : TextButton(
                      onPressed: () => Navigator.pop(context, nextStatus),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColor.error,
                        side: const BorderSide(color: AppColor.error),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderSmall,
                        ),
                      ),
                      child: TextFormat.body(
                        'Cerrar catálogo',
                        color: AppColor.error,
                      ),
                    ),
            ),
          if (catalog.status == 'CLOSED')
            ButtonFormat.primary(
              label: 'Reutilizar',
              onPressed: () => Navigator.pop(context, 'reuse'),
            ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Cerrar',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'reuse') {
      await _openCreateCatalog(sourceCatalog: catalog);
      return;
    }

    final result = await ref
        .read(catalogProvider.notifier)
        .updateCatalogStatus(catalogId: catalog.catalogId, status: action);
    if (!mounted) return;
    if (result == null) {
      SnackBarFormat().show(
        this.context,
        ref.read(catalogProvider).errorMessage ??
            'No se pudo cambiar el estado del catálogo.',
        isError: true,
      );
      return;
    }
    if (_selectedCampaignId == catalog.campaignId) {
      await _loadCatalogs(catalog.campaignId);
    }
  }
}

class _CampaignCatalogTile extends StatelessWidget {
  final CampaignCatalog catalog;
  final VoidCallback onDetails;

  const _CampaignCatalogTile({required this.catalog, required this.onDetails});

  @override
  Widget build(BuildContext context) {
    return ContainerListTile(
      title: catalog.name,
      subtitle: catalog.sourceName,
      subsubtitle: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextFormat.label('${catalog.items.length} libros incluidos'),
          StateFormat(
            status: catalog.status,
            label: _catalogStatusLabel(catalog.status),
            primaryStatus: 'ACTIVE',
            secondaryStatus: 'CLOSED',
            tertiaryStatus: 'DRAFT',
          ),
        ],
      ),
      icon: AppIcon.catalogo,
      expandedChild: [
        Padding(
          padding: AppSpacing.paddingSymetric8_0,
          child: ButtonFormat.primary(
            label: 'Ver detalles',
            onPressed: onDetails,
          ),
        ),
      ],
    );
  }
}

String _catalogStatusLabel(String status) =>
    switch (status.trim().toUpperCase()) {
      'ACTIVE' => 'Activo',
      'CLOSED' => 'Cerrado',
      'DRAFT' => 'Borrador',
      _ => status,
    };

String _campaignStatusLabel(String status) => switch (status) {
  'ACTIVE' => 'Activa',
  'PLANNED' => 'Próxima',
  _ => status,
};
