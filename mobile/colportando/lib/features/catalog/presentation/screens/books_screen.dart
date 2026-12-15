import 'dart:async';
import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/widgets/display/book_card_format.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/display/error_http_format.dart';
import 'package:colportando/core/widgets/display/filter_chip_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/skeleton_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/catalog/presentation/widgets/add_catalog_item_form.dart';
import 'package:colportando/features/catalog/presentation/widgets/create_book_form.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla de catálogo maestro de libros del club.
class BooksScreen extends ConsumerStatefulWidget {
  final CampaignCatalog? catalog;

  const BooksScreen({super.key, this.catalog});

  @override
  ConsumerState<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends ConsumerState<BooksScreen> {
  static const _pageSize = 25;

  String _search = '';
  String? _statusFilter;
  _BookSort _sort = _BookSort.nameAscending;
  bool _showFavorites = false;
  final _favoriteMaterialIds = <String>{};
  final _materials = <CatalogMaterial>[];
  Timer? _searchDebounce;
  String? _clubId;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  CampaignCatalog? _catalog;

  @override
  void initState() {
    super.initState();
    _catalog = widget.catalog;
    final catalog = _catalog;
    if (catalog != null) {
      _materials.addAll(_catalogMaterials(catalog.items));
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMaterials();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_catalog == null) {
      // Escucha cambios en el club activo del workspace para recargar libros.
      ref.listen(workspaceProvider, (_, next) {
        final clubs = next.workspace?.clubs ?? const [];
        final nextClubId = clubs.isEmpty ? null : clubs.first.clubId;
        if (nextClubId != null && nextClubId != _clubId) {
          _loadMaterials();
        } else if (nextClubId == null && !next.isLoading) {
          _loadMaterials();
        }
      });
    }

    // Muestra errores de catálogo mediante SnackBar.
    ref.listen(catalogProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final workspaceState = ref.watch(workspaceProvider);
    final activeClub = workspaceState.workspace?.clubs.firstOrNull;
    final canManage = RoleNavigationConfig.canManageCatalog(activeClub);
    final catalog = _catalog;
    final canIncludeBooks =
        canManage &&
        catalog?.status == 'DRAFT' &&
        (activeClub?.clubId.isNotEmpty ?? false);
    final catalogState = ref.watch(catalogProvider);
    final isLoading = catalog == null && catalogState.isLoading;
    final materials = _filteredMaterials(_materials);

    return ScaffoldFormat(
      titleAppBar: 'Libros',
      onRefresh: _loadMaterials,
      floatingActionButton: (canManage && catalog == null)
          ? ButtonFormat.fab(
              icon: AppIcon.addBook,
              label: 'Agregar libro',
              onPressed: () async {
                final created = await const BottomSheetFormat.content(
                  CreateBookForm(),
                  title: 'Nuevo libro',
                ).show<bool>(context);
                if (created == true) _loadMaterials();
              },
            )
          : (canIncludeBooks
                ? ButtonFormat.fab(
                    icon: AppIcon.addBook,
                    label: 'Incluir libros',
                    onPressed: _includeBooks,
                  )
                : null),
      children: [
        InputTextFormart(
          hintText: 'Buscar libro',
          onChanged: (value) {
            setState(() => _search = value.trim());
            _searchDebounce?.cancel();
            _searchDebounce = Timer(
              const Duration(milliseconds: 350),
              _loadMaterials,
            );
          },
          maxLength: 50,
          prefixIcon: AppIcon.search,
        ),
        AppSpacing.heightSmall,
        ListViewFormat(
          scrollDirection: Axis.horizontal,
          itemCount: 4,
          itemBuilder: (context, index) {
            return switch (index) {
              0 => FilterChipFormat(
                label: '',
                icon: _FavoriteIcon(isSelected: _showFavorites),
                count: _favoriteMaterialIds.length,
                isSelected: _showFavorites,
                onSelected: (value) => setState(() => _showFavorites = value),
              ),
              1 => FilterChipFormat(
                label: 'Todos',
                count: _materials.length,
                isSelected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              2 => Builder(
                builder: (chipContext) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showStatusMenu(chipContext),
                  child: FilterChipFormat(
                    label: _statusFilter != null
                        ? GlobalLabels.translate(_statusFilter)
                        : 'Estado',
                    count: _statusFilter != null
                        ? _materials
                              .where((m) => m.status == _statusFilter)
                              .length
                        : null,
                    isSelected: _statusFilter != null,
                  ),
                ),
              ),
              _ => Builder(
                builder: (chipContext) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showNameSortMenu(chipContext),
                  child: FilterChipFormat(
                    label: _sort == _BookSort.nameDescending
                        ? 'Nombre: Z-A'
                        : 'Nombre: A-Z',
                    isSelected:
                        _sort == _BookSort.nameAscending ||
                        _sort == _BookSort.nameDescending,
                  ),
                ),
              ),
            };
          },
        ),
        AppSpacing.heightMedium,
        if ((catalog == null && workspaceState.isLoading && _clubId == null) ||
            (isLoading && _materials.isEmpty))
          SkeletonFormat(
            isLoading: true,
            child: Row(
              children: [
                for (var i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  const Expanded(
                    child: BookCardFormat(
                      title: 'Cargando libro',
                      category: 'Categoría',
                      image: SizedBox.shrink(),
                      imageHeight: 160,
                    ),
                  ),
                ],
              ],
            ),
          )
        else if (catalog == null &&
            catalogState.errorMessage != null &&
            _materials.isEmpty)
          ErrorHttpFormat(
            message: catalogState.errorMessage!,
            onRetry: _loadMaterials,
          )
        else if (materials.isEmpty)
          ListViewFormat(
            itemCount: 0,
            emptyWidget: AppIcon.book,
            emptyMessage: 'No hay libros que coincidan.',
            itemBuilder: (context, index) => const SizedBox.shrink(),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 720 ? 3 : 2;
              final cardWidth =
                  (constraints.maxWidth - ((crossAxisCount - 1) * 16)) /
                  crossAxisCount;
              final rowCount = (materials.length / crossAxisCount).ceil();
              return Column(
                children: [
                  for (var row = 0; row < rowCount; row++) ...[
                    if (row > 0) AppSpacing.heightMedium,
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var col = 0; col < crossAxisCount; col++) ...[
                            if (col > 0) const SizedBox(width: 16),
                            if ((row * crossAxisCount + col) < materials.length)
                              Builder(
                                builder: (context) {
                                  final material =
                                      materials[row * crossAxisCount + col];
                                  return SizedBox(
                                    width: cardWidth,
                                    child: _CatalogMaterialTile(
                                      material: material,
                                      isFavorite: _favoriteMaterialIds.contains(
                                        material.materialId,
                                      ),
                                      imageHeight: cardWidth * 1.25,
                                      onFavorite: () {
                                        setState(() {
                                          if (!_favoriteMaterialIds.add(
                                            material.materialId,
                                          )) {
                                            _favoriteMaterialIds.remove(
                                              material.materialId,
                                            );
                                          }
                                        });
                                        SnackBarFormat().show(
                                          context,
                                          _favoriteMaterialIds.contains(
                                                material.materialId,
                                              )
                                              ? 'Libro agregado a favoritos'
                                              : 'Libro eliminado de favoritos',
                                        );
                                      },
                                    ),
                                  );
                                },
                              )
                            else
                              SizedBox(width: cardWidth),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        if (isLoading && _materials.isNotEmpty)
          const Padding(
            padding: AppSpacing.paddingMedium,
            child: Center(child: CircularLoading()),
          ),
        if (_hasMore && !isLoading && !_isLoadingMore)
          Padding(
            padding: AppSpacing.paddingSymetric0_8,
            child: ButtonFormat.secondary(
              label: 'Cargar más',
              onPressed: () => _loadMaterials(loadMore: true),
            ),
          ),
        if (_isLoadingMore)
          const Padding(
            padding: AppSpacing.paddingMedium,
            child: Center(child: CircularLoading()),
          ),
      ],
    );
  }

  Future<void> _loadMaterials({bool loadMore = false}) async {
    if (_catalog != null) return;

    final workspaceState = ref.read(workspaceProvider);
    if ((workspaceState.workspace?.clubs ?? const []).isEmpty &&
        workspaceState.isLoading) {
      return;
    }

    final clubId = workspaceState.workspace?.clubs.firstOrNull?.clubId;
    if (clubId == null || clubId.isEmpty) {
      if (mounted) {
        setState(() {
          _clubId = null;
          _materials.clear();
          _hasMore = false;
        });
        SnackBarFormat().show(
          context,
          'No se encontró un club asignado para esta cuenta.',
          isError: true,
        );
      }
      return;
    }

    final clubChanged = _clubId != null && _clubId != clubId;
    _clubId = clubId;
    final requestedPage = loadMore ? _page + 1 : 1;

    setState(() {
      if (clubChanged) {
        _materials.clear();
        _favoriteMaterialIds.clear();
        _statusFilter = null;
      }
      if (loadMore) _isLoadingMore = true;
    });

    final result = await ref
        .read(catalogProvider.notifier)
        .listClubMaterials(
          clubId: clubId,
          page: requestedPage,
          pageSize: _pageSize,
          search: _search.isEmpty ? null : _search,
        );
    if (!mounted) return;

    setState(() {
      _isLoadingMore = false;
      if (result != null) {
        if (loadMore) {
          final currentIds = _materials.map((item) => item.materialId).toSet();
          _materials.addAll(
            result.where((item) => !currentIds.contains(item.materialId)),
          );
        } else {
          _materials
            ..clear()
            ..addAll(result);
        }
        _page = requestedPage;
        _hasMore = result.length == _pageSize;
      }
    });
  }

  Future<void> _includeBooks() async {
    final catalog = _catalog;
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    final clubId = club?.clubId;
    if (catalog == null ||
        catalog.status != 'DRAFT' ||
        clubId == null ||
        clubId.isEmpty ||
        !RoleNavigationConfig.canManageCatalog(club)) {
      return;
    }

    await BottomSheetFormat.content(
      AddCatalogItemForm(
        clubId: clubId,
        catalog: catalog,
        onAdded: () async {
          if (!mounted) return;
          SnackBarFormat().show(context, 'Libro incluido en el catálogo');
          final catalogs = await ref
              .read(catalogProvider.notifier)
              .listCampaignCatalogs(campaignId: catalog.campaignId);
          if (!mounted || catalogs == null) return;

          final updatedCatalog = catalogs
              .where((item) => item.catalogId == catalog.catalogId)
              .firstOrNull;
          if (updatedCatalog == null) {
            SnackBarFormat().show(
              context,
              'No se encontró el catálogo actualizado.',
              isError: true,
            );
            return;
          }

          setState(() {
            _catalog = updatedCatalog;
            _materials
              ..clear()
              ..addAll(_catalogMaterials(updatedCatalog.items));
          });
        },
      ),
      title: 'Incluir libros',
    ).show<void>(context);
  }

  Future<void> _showStatusMenu(BuildContext context) async {
    final renderBox = context.findRenderObject() as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = position & renderBox.size;

    final statuses = _materials.map((material) => material.status).toSet();
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(rect, Offset.zero & overlay.size),
      items: [
        PopupMenuItem(
          value: '',
          child: Row(
            children: [
              Expanded(child: TextFormat.body('Todos los estados')),
              if (_statusFilter == null) const Icon(Icons.check_circle),
            ],
          ),
        ),
        for (final status in statuses)
          PopupMenuItem(
            value: status,
            child: Row(
              children: [
                Expanded(
                  child: TextFormat.body(GlobalLabels.translate(status)),
                ),
                if (_statusFilter == status) const Icon(Icons.check_circle),
              ],
            ),
          ),
      ],
    );

    if (selected != null) {
      setState(() => _statusFilter = selected.isEmpty ? null : selected);
    }
  }

  Future<void> _showNameSortMenu(BuildContext context) async {
    final renderBox = context.findRenderObject() as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = position & renderBox.size;

    final selected = await showMenu<_BookSort>(
      context: context,
      position: RelativeRect.fromRect(rect, Offset.zero & overlay.size),
      items: [
        PopupMenuItem(
          value: _BookSort.nameAscending,
          child: Row(
            children: [
              Expanded(child: TextFormat.body('Nombre: A-Z')),
              if (_sort == _BookSort.nameAscending)
                const Icon(Icons.check_circle),
            ],
          ),
        ),
        PopupMenuItem(
          value: _BookSort.nameDescending,
          child: Row(
            children: [
              Expanded(child: TextFormat.body('Nombre: Z-A')),
              if (_sort == _BookSort.nameDescending)
                const Icon(Icons.check_circle),
            ],
          ),
        ),
      ],
    );

    if (selected != null) {
      setState(() => _sort = selected);
    }
  }

  List<CatalogMaterial> _filteredMaterials(List<CatalogMaterial> materials) {
    final filtered = materials.where((material) {
      final matchesFavorites =
          !_showFavorites || _favoriteMaterialIds.contains(material.materialId);
      final matchesStatus =
          _statusFilter == null || material.status == _statusFilter;
      return matchesStatus && matchesFavorites;
    }).toList();

    filtered.sort(
      (a, b) => _sort == _BookSort.nameAscending
          ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
          : b.name.toLowerCase().compareTo(a.name.toLowerCase()),
    );
    return filtered;
  }

  List<CatalogMaterial> _catalogMaterials(List<Map<String, dynamic>> items) {
    return [for (final item in items) _catalogMaterial(item)];
  }

  CatalogMaterial _catalogMaterial(Map<String, dynamic> item) {
    final material = item['material'] is Map
        ? Map<String, dynamic>.from(item['material'] as Map)
        : item;
    final materialId =
        material['materialId']?.toString() ??
        item['materialId']?.toString() ??
        item['catalogItemId']?.toString() ??
        '';
    final code =
        material['code']?.toString() ??
        item['code']?.toString() ??
        item['materialCode']?.toString() ??
        materialId;
    final name =
        material['name']?.toString() ??
        item['name']?.toString() ??
        item['materialName']?.toString() ??
        code;

    return CatalogMaterial(
      materialId: materialId,
      code: code,
      name: name,
      category:
          material['category']?.toString() ??
          item['category']?.toString() ??
          item['materialCategory']?.toString(),
      status:
          material['status']?.toString() ??
          item['status']?.toString() ??
          item['materialStatus']?.toString() ??
          'ACTIVE',
    );
  }
}

enum _BookSort { nameAscending, nameDescending }

class _CatalogMaterialTile extends StatelessWidget {
  final CatalogMaterial material;
  final double imageHeight;
  final bool isFavorite;
  final VoidCallback onFavorite;

  const _CatalogMaterialTile({
    required this.material,
    required this.imageHeight,
    required this.isFavorite,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return BookCardFormat(
      title: material.name,
      category: material.category,
      categoryCrossAxisAlignment: CrossAxisAlignment.center,
      image: const _BookCover(),
      imageHeight: imageHeight,
      onPressed: () => _showMaterialDetails(context),
      titleTrailing: StateFormat(
        status: material.status,
        label: GlobalLabels.translate(material.status),
        primaryStatus: 'ACTIVE',
        secondaryStatus: 'INACTIVE',
        tertiaryStatus: 'ARCHIVED',
        quaternaryStatus: 'DRAFT',
      ),
      leadingAction: ButtonFormat.icon(
        icon: _FavoriteIcon(isSelected: isFavorite),
        onPressed: onFavorite,
      ),
      categoryLeading: AppIcon.category,
      categoryTrailing: Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormat.bodySecondary(
              material.category?.isNotEmpty == true
                  ? material.category!
                  : 'Sin categoría',
            ),
            TextFormat.label('Código: ${material.code}'),
          ],
        ),
      ),
      leadingActionAtBottom: true,
    );
  }

  Future<void> _showMaterialDetails(BuildContext context) async {
    await BottomSheetFormat.content(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormat.body('Código: ${material.code}'),
          AppSpacing.heightSmall,
          TextFormat.body(
            'Categoría: ${material.category?.isNotEmpty == true ? material.category : 'Sin categoría'}',
          ),
          AppSpacing.heightSmall,
          StateFormat(
            code: 'Estado',
            status: material.status,
            label: GlobalLabels.translate(material.status),
            primaryStatus: 'ACTIVE',
            secondaryStatus: 'INACTIVE',
            tertiaryStatus: 'ARCHIVED',
            quaternaryStatus: 'DRAFT',
          ),
          AppSpacing.heightMedium,
          ButtonFormat.secondary(
            label: 'Cerrar',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      title: material.name,
    ).show(context);
  }
}

class _FavoriteIcon extends StatelessWidget {
  final bool isSelected;

  const _FavoriteIcon({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final icon = isSelected ? AppIcon.bookmarkSolid : AppIcon.bookmark;
    return isSelected
        ? ColorFiltered(
            colorFilter: const ColorFilter.mode(
              AppColor.warning,
              BlendMode.srcIn,
            ),
            child: icon,
          )
        : icon;
  }
}

class _BookCover extends StatelessWidget {
  const _BookCover();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppSpacing.borderSmall,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: AppColor.gray.withValues(alpha: 0.15),
        child: const Center(child: AppIcon.book),
      ),
    );
  }
}
