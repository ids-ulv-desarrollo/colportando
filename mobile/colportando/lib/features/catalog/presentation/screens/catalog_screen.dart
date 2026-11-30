import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/circular_loading.dart';
import 'package:colportando/core/widgets/container_format.dart';
import 'package:colportando/core/widgets/container_list_tile_format.dart';
import 'package:colportando/core/widgets/dropdown_format.dart';
import 'package:colportando/core/widgets/list_view_format.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/state_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/catalog/presentation/screens/books_screen.dart';
import 'package:colportando/features/catalog/presentation/screens/categories_screen.dart';
import 'package:colportando/features/catalog/presentation/widgets/add_catalog_item_form.dart';
import 'package:colportando/features/catalog/presentation/widgets/create_catalog_form.dart';
import 'package:colportando/features/catalog/presentation/screens/resources_screen.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla principal de materiales, categorías y catálogos por campaña.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String? _clubId;
  String? _selectedCampaignId;
  bool _isLoadingCampaigns = true;
  List<Map<String, String>> _campaigns = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCampaigns();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Escucha cambios en el club activo del workspace para recargar campañas.
    ref.listen(workspaceProvider, (_, next) {
      final clubs = next.workspace?.clubs ?? const [];
      if (clubs.isNotEmpty && clubs.first.clubId != _clubId) {
        _loadCampaigns();
      } else if (clubs.isEmpty && !next.isLoading && _clubId == null) {
        _loadCampaigns();
      }
    });

    // Muestra errores del módulo de catálogo mediante SnackBar.
    ref.listen(catalogProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final workspaceState = ref.watch(workspaceProvider);
    final activeClub = workspaceState.workspace?.clubs.firstOrNull;
    final canManage = RoleNavigationConfig.canManageCatalog(activeClub);
    final catalogState = ref.watch(catalogProvider);
    final isLoading = _isLoadingCampaigns || catalogState.isLoading;
    final allCatalogs = _selectedCampaignId == null
        ? const <CampaignCatalog>[]
        : catalogState.catalogs;
    final catalogs = canManage
        ? allCatalogs
        : allCatalogs.where((c) => c.status == 'ACTIVE').toList();
    final availableBooks = catalogState.materials
        .map((book) => book.name)
        .toList();
    final selectedCampaignIsValid = _campaigns.any(
      (campaign) => campaign['campaignId'] == _selectedCampaignId,
    );

    return ScaffoldFormat(
      titleAppBar: 'Materiales',
      onRefresh: _loadCampaigns,
      children: [
        if (canManage) ...[
          _NavigationCard(
            icon: AppIcon.libro,
            title: 'Libros',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BooksScreen()),
            ),
          ),
          AppSpacing.heightMedium,
          _NavigationCard(
            icon: AppIcon.file,
            title: 'Recursos',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ResourcesScreen()),
            ),
          ),
          AppSpacing.heightMedium,
          _NavigationCard(
            icon: AppIcon.categoria,
            title: 'Categorías',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CategoriesScreen(availableBooks: availableBooks),
              ),
            ),
          ),
          AppSpacing.heightMedium,
        ],
        TextFormat.title('Catálogos'),
        AppSpacing.heightSmall,
        if (_campaigns.isNotEmpty)
          DropdownFormat<String>(
            value: selectedCampaignIsValid ? _selectedCampaignId : null,
            labelText: 'Campaña',
            items: [
              for (final campaign in _campaigns)
                DropdownMenuItem(
                  value: campaign['campaignId'],
                  child: TextFormat.body(
                    '${campaign['name']} · ${GlobalLabels.translate(campaign['status'])}',
                  ),
                ),
            ],
            onChanged: isLoading
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _selectedCampaignId = value);
                      ref
                          .read(catalogProvider.notifier)
                          .listCampaignCatalogs(campaignId: value);
                    }
                  },
          ),
        AppSpacing.heightSmall,
        if (isLoading)
          const Center(child: CircularLoading())
        else if (_selectedCampaignId == null)
          TextFormat.subtitle('No hay campañas activas o próximas disponibles.')
        else if (catalogs.isEmpty)
          ListViewFormat(
            itemCount: 0,
            emptyMessage: 'No hay catálogos para esta campaña.',
            itemBuilder: (context, index) => const SizedBox.shrink(),
          )
        else
          for (final catalog in catalogs) ...[
            _CampaignCatalogTile(
              catalog: catalog,
              onDetails: () =>
                  _showCatalogDetails(context, catalog, canManage: canManage),
            ),
            AppSpacing.heightSmall,
          ],
        if (canManage) ...[
          AppSpacing.heightSmall,
          ButtonFormat.primary(
            label: 'Crear catálogo',
            onPressed: _openCreateCatalog,
            isLoading: isLoading,
          ),
        ],
      ],
    );
  }

  Future<void> _loadCampaigns() async {
    final workspaceState = ref.read(workspaceProvider);
    if ((workspaceState.workspace?.clubs ?? const []).isEmpty &&
        workspaceState.isLoading) {
      return;
    }

    final clubId = workspaceState.workspace?.clubs.firstOrNull?.clubId;
    if (clubId == null || clubId.isEmpty) {
      if (mounted) {
        setState(() => _isLoadingCampaigns = false);
        SnackBarFormat().show(
          context,
          'No se encontró un club asignado para esta cuenta.',
          isError: true,
        );
      }
      return;
    }

    _clubId = clubId;
    setState(() => _isLoadingCampaigns = true);

    final response = await ref
        .read(workspaceProvider.notifier)
        .listClubCampaigns(clubId: clubId);
    if (!mounted) return;

    final rawItems = response?['items'];
    if (rawItems is! List) {
      setState(() => _isLoadingCampaigns = false);
      SnackBarFormat().show(
        context,
        ref.read(workspaceProvider).errorMessage ??
            'Error al cargar las campañas.',
        isError: true,
      );
      return;
    }

    final rawCampaigns = rawItems
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final campaigns = rawCampaigns
        .map(
          (item) => {
            'campaignId': item['campaignId']?.toString() ?? '',
            'name': item['name']?.toString() ?? '',
            'status': item['status']?.toString().trim().toUpperCase() ?? '',
          },
        )
        .where(
          (item) =>
              item['campaignId']!.isNotEmpty &&
              item['name']!.isNotEmpty &&
              (item['status'] == 'ACTIVE' || item['status'] == 'PLANNED'),
        )
        .toList();

    final selectedCampaign = campaigns
        .where((item) => item['campaignId'] == _selectedCampaignId)
        .firstOrNull;
    final defaultCampaign =
        campaigns.where((item) => item['status'] == 'ACTIVE').firstOrNull ??
        campaigns.firstOrNull;

    setState(() {
      _campaigns = campaigns;
      _selectedCampaignId =
          selectedCampaign?['campaignId'] ?? defaultCampaign?['campaignId'];
      _isLoadingCampaigns = false;
    });

    final selectedId = _selectedCampaignId;
    if (selectedId != null) {
      await ref
          .read(catalogProvider.notifier)
          .listCampaignCatalogs(campaignId: selectedId);
    }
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
    await ref
        .read(catalogProvider.notifier)
        .listCampaignCatalogs(campaignId: createdCampaignId);
  }

  Future<void> _showCatalogDetails(
    BuildContext context,
    CampaignCatalog catalog, {
    required bool canManage,
  }) async {
    final campaign = _campaigns.firstWhere(
      (item) => item['campaignId'] == catalog.campaignId,
      orElse: () => const {'name': 'Campaña'},
    );
    final nextStatus = switch (catalog.status) {
      'DRAFT' => 'ACTIVE',
      'ACTIVE' => 'CLOSED',
      _ => null,
    };
    final clubId = _clubId;

    final action = await BottomSheetFormat.content(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormat.body('Campaña: ${campaign['name']}'),
          AppSpacing.heightSmall,
          StateFormat(
            code: 'Estado',
            status: catalog.status,
            label: GlobalLabels.translate(catalog.status),
            primaryStatus: 'ACTIVE',
            secondaryStatus: 'CLOSED',
            tertiaryStatus: 'DRAFT',
          ),
          AppSpacing.heightSmall,
          TextFormat.body('Tipo de origen: ${catalog.sourceType}'),
          TextFormat.body('Nombre del origen: ${catalog.sourceName}'),
          TextFormat.body('Fecha de corte: ${catalog.sourceCutAt}'),
          TextFormat.body('Moneda: ${catalog.currency}'),
          TextFormat.body('Libros incluidos: ${catalog.items.length}'),
          AppSpacing.heightMedium,
          if (canManage && catalog.status == 'DRAFT' && clubId != null) ...[
            ButtonFormat.primary(
              label: 'Agregar material',
              onPressed: () => Navigator.pop(context, 'addItem'),
            ),
            AppSpacing.heightSmall,
          ],
          if (canManage && nextStatus != null) ...[
            if (nextStatus == 'ACTIVE')
              ButtonFormat.primary(
                label: 'Publicar catálogo',
                onPressed: () => Navigator.pop(context, nextStatus),
              )
            else
              ButtonFormat.secondary(
                label: 'Cerrar catálogo',
                onPressed: () => Navigator.pop(context, nextStatus),
              ),
            AppSpacing.heightSmall,
          ],
          if (canManage && catalog.status == 'CLOSED') ...[
            ButtonFormat.primary(
              label: 'Reutilizar',
              onPressed: () => Navigator.pop(context, 'reuse'),
            ),
            AppSpacing.heightSmall,
          ],
          ButtonFormat.secondary(
            label: 'Cerrar',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      title: catalog.name,
    ).show<String>(context);

    if (!mounted || action == null) return;
    if (action == 'addItem') {
      if (clubId == null || _clubId != clubId) return;
      await BottomSheetFormat.content(
        AddCatalogItemForm(
          clubId: clubId,
          catalog: catalog,
          onAdded: () async {
            if (!mounted) return;
            SnackBarFormat().show(
              this.context,
              'Material agregado al catálogo',
            );
            if (_clubId == clubId &&
                _selectedCampaignId == catalog.campaignId) {
              await ref
                  .read(catalogProvider.notifier)
                  .listCampaignCatalogs(campaignId: catalog.campaignId);
            }
          },
        ),
        title: 'Agregar material',
      ).show<void>(this.context);
      return;
    }
    if (action == 'reuse') {
      await _openCreateCatalog(sourceCatalog: catalog);
      return;
    }

    final result = await ref
        .read(catalogProvider.notifier)
        .updateCatalogStatus(catalogId: catalog.catalogId, status: action);
    if (!mounted) return;
    if (result != null && _selectedCampaignId == catalog.campaignId) {
      await ref
          .read(catalogProvider.notifier)
          .listCampaignCatalogs(campaignId: catalog.campaignId);
    }
  }
}

class _NavigationCard extends StatelessWidget {
  final Widget icon;
  final String title;
  final VoidCallback onPressed;

  const _NavigationCard({
    required this.icon,
    required this.title,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ContainerFormat(
      onPressed: onPressed,
      children: [
        Row(
          children: [
            icon,
            AppSpacing.widthSmall,
            TextFormat.title(title),
            const Spacer(),
            AppIcon.arrowRight,
          ],
        ),
      ],
    );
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
            label: GlobalLabels.translate(catalog.status),
            primaryStatus: 'ACTIVE',
            secondaryStatus: 'CLOSED',
            tertiaryStatus: 'DRAFT',
          ),
        ],
      ),
      icon: AppIcon.catalogo,
      showTrailing: true,
      onPressed: onDetails,
    );
  }
}
