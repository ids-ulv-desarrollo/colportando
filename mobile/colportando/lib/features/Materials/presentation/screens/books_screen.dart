import 'dart:async';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/book_card_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/filter_chip_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/list_view_format.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/Materials/presentation/screens/create_book_form.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BooksScreen extends ConsumerStatefulWidget {
  const BooksScreen({super.key});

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
  String? _errorMessage;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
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
    ref.listen(workspaceProvider, (_, next) {
      final clubs = next.workspace?.clubs ?? const [];
      final nextClubId = clubs.isEmpty ? null : clubs.first.clubId;
      if (nextClubId != null && nextClubId != _clubId) {
        _loadMaterials();
      } else if (nextClubId == null && !next.isLoading) {
        _loadMaterials();
      }
    });
    final workspaceState = ref.watch(workspaceProvider);
    final materials = _filteredMaterials(_materials);

    return ScaffoldFormat(
      titleAppBar: 'Libros',
      floatingActionButton: FloatingActionButton(
        tooltip: 'Agregar libro',
        onPressed: () async {
          final created = await BottomSheetFormat.content(
            const CreateBookForm(),
            title: 'Nuevo libro',
          ).show<bool>(context);
          if (created == true) _loadMaterials();
        },
        child: AppIcon.add,
      ),
      onRefresh: _loadMaterials,
      children: [
        InputTextFormart(
          hintText: 'Buscar libro',
          onChanged: (value) {
            setState(() => _search = value.trim());
            _requestVersion++;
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
                isSelected: _showFavorites,
                onSelected: (value) => setState(() => _showFavorites = value),
              ),
              1 => FilterChipFormat(
                label: 'Todos',
                isSelected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              2 => Builder(
                builder: (chipContext) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showStatusMenu(chipContext),
                  child: FilterChipFormat(
                    label: _statusFilter ?? 'Estado',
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
        if (workspaceState.isLoading && _clubId == null)
          const Center(child: CircularProgressIndicator())
        else if (_errorMessage != null && _materials.isEmpty)
          Column(
            children: [
              TextFormat.bodySecondary(_errorMessage!, color: AppColor.error),
              AppSpacing.heightSmall,
              ButtonFormat.secondary(
                label: 'Reintentar',
                onPressed: _loadMaterials,
              ),
            ],
          )
        else if (_isLoading && _materials.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (materials.isEmpty)
          ListViewFormat(
            itemCount: 0,
            emptyWidget: AppIcon.libro,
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
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final material in materials)
                    SizedBox(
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
                              _favoriteMaterialIds.remove(material.materialId);
                            }
                          });
                          SnackBarFormat().show(
                            context,
                            _favoriteMaterialIds.contains(material.materialId)
                                ? 'Libro agregado de favoritos'
                                : 'Libro eliminado de favoritos',
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        if (_isLoading && _materials.isNotEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_errorMessage != null && _materials.isNotEmpty)
          TextFormat.bodySecondary(_errorMessage!, color: AppColor.error),
        if (_hasMore && !_isLoading && !_isLoadingMore)
          ButtonFormat.secondary(
            label: 'Cargar más',
            onPressed: () => _loadMaterials(loadMore: true),
          ),
        if (_isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Future<void> _loadMaterials({bool loadMore = false}) async {
    final workspaceState = ref.read(workspaceProvider);
    final clubs = workspaceState.workspace?.clubs ?? const [];
    if (clubs.isEmpty) {
      if (workspaceState.isLoading) return;
      if (!mounted) return;
      setState(() {
        _clubId = null;
        _materials.clear();
        _hasMore = false;
        _isLoading = false;
        _errorMessage =
            workspaceState.errorMessage ??
            'No se encontró un club asignado para esta cuenta.';
      });
      return;
    }

    final clubId = clubs.first.clubId;
    final clubChanged = _clubId != null && _clubId != clubId;
    _clubId = clubId;
    final requestVersion = loadMore ? _requestVersion : ++_requestVersion;
    final requestedPage = loadMore ? _page + 1 : 1;
    if (!mounted) return;
    setState(() {
      if (clubChanged) {
        _materials.clear();
        _favoriteMaterialIds.clear();
        _statusFilter = null;
      }
      _errorMessage = null;
      if (loadMore) {
        _isLoadingMore = true;
      } else {
        _isLoading = true;
        _isLoadingMore = false;
      }
    });

    List<CatalogMaterial>? result;
    try {
      result = await ref
          .read(catalogProvider.notifier)
          .listClubMaterials(
            clubId: clubId,
            page: requestedPage,
            pageSize: _pageSize,
            search: _search.isEmpty ? null : _search,
          );
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
    if (!mounted || requestVersion != _requestVersion) return;

    final error = ref.read(catalogProvider).errorMessage;
    setState(() {
      if (result == null) {
        _errorMessage = error ?? 'No se pudieron cargar los libros.';
      } else {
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
              const Expanded(child: Text('Todos los estados')),
              if (_statusFilter == null) const Icon(Icons.check_circle),
            ],
          ),
        ),
        for (final status in statuses)
          PopupMenuItem(
            value: status,
            child: Row(
              children: [
                Expanded(child: Text(status)),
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
              const Expanded(child: Text('Nombre: A-Z')),
              if (_sort == _BookSort.nameAscending)
                const Icon(Icons.check_circle),
            ],
          ),
        ),
        PopupMenuItem(
          value: _BookSort.nameDescending,
          child: Row(
            children: [
              const Expanded(child: Text('Nombre: Z-A')),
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
      final matchesSearch =
          material.name.toLowerCase().contains(_search.toLowerCase()) ||
          material.code.toLowerCase().contains(_search.toLowerCase());
      final matchesFavorites =
          !_showFavorites || _favoriteMaterialIds.contains(material.materialId);
      final matchesStatus =
          _statusFilter == null || material.status == _statusFilter;
      return matchesSearch && matchesStatus && matchesFavorites;
    }).toList();

    filtered.sort(
      (a, b) => _sort == _BookSort.nameAscending
          ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
          : b.name.toLowerCase().compareTo(a.name.toLowerCase()),
    );
    return filtered;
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
      image: _BookCover(),
      imageHeight: imageHeight,
      onPressed: () => _showMaterialDetails(context),
      titleTrailing: _StatusBadge(status: material.status),
      leadingAction: IconButton(
        tooltip: 'Favorito',
        icon: _FavoriteIcon(isSelected: isFavorite),
        onPressed: onFavorite,
      ),
      categoryLeading: AppIcon.categoria,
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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(material.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Código: ${material.code}'),
            AppSpacing.heightSmall,
            Text(
              'Categoría: ${material.category?.isNotEmpty == true ? material.category : 'Sin categoría'}',
            ),
            AppSpacing.heightSmall,
            Text('Estado: ${material.status}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _FavoriteIcon extends StatelessWidget {
  final bool isSelected;

  const _FavoriteIcon({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final icon = isSelected ? AppIcon.marcadorSolid : AppIcon.marcador;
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
      child: _emptyCover(),
    );
  }

  Widget _emptyCover() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColor.gray.withOpacity(0.15),
      child: Center(child: AppIcon.libro),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppColor.gray;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: AppSpacing.borderSmall,
      ),
      child: TextFormat.label(
        status,
        color: color,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}
