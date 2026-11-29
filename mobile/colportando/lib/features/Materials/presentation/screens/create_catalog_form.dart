import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CreateCatalogForm extends ConsumerStatefulWidget {
  final String clubId;
  final List<Map<String, String>> campaigns;
  final String initialCampaignId;
  final CampaignCatalog? sourceCatalog;

  const CreateCatalogForm({
    super.key,
    required this.clubId,
    required this.campaigns,
    required this.initialCampaignId,
    this.sourceCatalog,
  });

  @override
  ConsumerState<CreateCatalogForm> createState() => _CreateCatalogFormState();
}

class _CreateCatalogFormState extends ConsumerState<CreateCatalogForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sourceTypeController = TextEditingController();
  final _sourceNameController = TextEditingController();
  final _sourceCutAtController = TextEditingController();
  final _currencyController = TextEditingController();
  final _materials = <CatalogMaterial>[];
  final _selectedMaterialIds = <String>{};
  final _addedMaterialIds = <String>{};
  final _priceControllers = <String, TextEditingController>{};
  final _sourceItemsById = <String, Map<String, dynamic>>{};
  String? _selectedCampaignId;
  String? _createdCatalogId;
  String? _errorMessage;
  bool _isLoadingMaterials = true;
  bool _isSaving = false;
  bool _catalogCreated = false;

  @override
  void initState() {
    super.initState();
    _selectedCampaignId = widget.initialCampaignId;
    _sourceCutAtController.text = _formatDate(DateTime.now());
    final source = widget.sourceCatalog;
    if (source != null) {
      _nameController.text = source.name;
      _sourceTypeController.text = source.sourceType;
      _sourceNameController.text = source.sourceName;
      _currencyController.text = source.currency;
      final cutoff = DateTime.tryParse(source.sourceCutAt);
      if (cutoff != null) _sourceCutAtController.text = _formatDate(cutoff);

      for (final item in source.items) {
        final id = item['materialId'];
        if (id is! String || id.isEmpty || !_selectedMaterialIds.add(id)) {
          continue;
        }
        _sourceItemsById[id] = item;
        _materials.add(
          CatalogMaterial(
            materialId: id,
            code: item['code']?.toString() ?? '',
            name: item['name']?.toString() ?? id,
            status: item['status']?.toString() ?? '',
          ),
        );
        _priceControllers[id] = TextEditingController(
          text: item['listPrice']?.toString() ?? '',
        );
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMaterials();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sourceTypeController.dispose();
    _sourceNameController.dispose();
    _sourceCutAtController.dispose();
    _currencyController.dispose();
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMaterials() async {
    List<CatalogMaterial>? materials;
    try {
      final allMaterials = <CatalogMaterial>[];
      var page = 1;
      while (true) {
        final pageMaterials = await ref
            .read(catalogProvider.notifier)
            .listClubMaterials(clubId: widget.clubId, page: page, pageSize: 25);
        if (pageMaterials == null) break;
        allMaterials.addAll(pageMaterials);
        if (pageMaterials.length < 25) {
          materials = allMaterials;
          break;
        }
        page++;
      }
    } finally {
      if (mounted) setState(() => _isLoadingMaterials = false);
    }
    if (!mounted) return;

    final loadedMaterials = materials;
    if (loadedMaterials == null) {
      setState(() {
        _errorMessage =
            ref.read(catalogProvider).errorMessage ??
            'No se pudieron cargar los libros.';
      });
      return;
    }

    setState(() {
      final materialsById = {
        for (final material in _materials) material.materialId: material,
        for (final material in loadedMaterials) material.materialId: material,
      };
      _materials
        ..clear()
        ..addAll(materialsById.values);
      _errorMessage = null;
    });
  }

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;
    if (!_validateSelectedPrices()) return;

    final confirmed = await _confirm(
      title: _catalogCreated ? 'Completar catálogo' : 'Confirmar catálogo',
      message: _catalogCreated
          ? '¿Deseas continuar agregando los libros pendientes?'
          : '¿Deseas crear este catálogo?',
      confirmLabel: _catalogCreated ? 'Continuar' : 'Crear',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (!_catalogCreated) {
        final result = await ref
            .read(catalogProvider.notifier)
            .createCampaignCatalog(
              campaignId: _selectedCampaignId!,
              name: _nameController.text.trim(),
              sourceType: _sourceTypeController.text.trim().toUpperCase(),
              sourceName: _sourceNameController.text.trim(),
              sourceCutAt: DateTime.parse(
                '${_sourceCutAtController.text}T00:00:00Z',
              ).toIso8601String(),
              currency: _currencyController.text.trim().toUpperCase(),
            );
        if (result == null) {
          _showError(
            ref.read(catalogProvider).errorMessage ??
                'No se pudo crear el catálogo.',
          );
          return;
        }

        _catalogCreated = true;
        _createdCatalogId = _getCatalogId(result);
      }

      if (_selectedMaterialIds.isNotEmpty && _createdCatalogId == null) {
        _showError(
          'El catálogo se creó, pero la respuesta no incluyó su identificador. '
          'No se pudieron agregar los libros.',
        );
        return;
      }

      for (final materialId in _selectedMaterialIds) {
        if (_addedMaterialIds.contains(materialId)) continue;
        final sourceItem = _sourceItemsById[materialId];

        final result = await ref
            .read(catalogProvider.notifier)
            .addCatalogItem(
              catalogId: _createdCatalogId!,
              materialId: materialId,
              listPrice: _normalizedPrice(materialId),
              bonusEligible: sourceItem?['bonusEligible'] as bool?,
              validFrom: sourceItem?['validFrom']?.toString(),
              validTo: sourceItem?['validTo']?.toString(),
            );
        if (result == null) {
          final material = _materials.firstWhere(
            (item) => item.materialId == materialId,
          );
          _showError(
            'El catálogo se creó, pero no se pudo agregar '
            '${material.name}: ${ref.read(catalogProvider).errorMessage ?? 'error del servidor'}.',
          );
          return;
        }

        _addedMaterialIds.add(materialId);
      }

      if (!mounted) return;
      SnackBarFormat().show(context, 'Catálogo creado correctamente');
      Navigator.pop(context, _selectedCampaignId);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _getCatalogId(Map<String, dynamic> response) {
    final nestedCatalog = response['catalog'];
    final catalogId =
        response['catalogId'] ??
        (nestedCatalog is Map<String, dynamic>
            ? nestedCatalog['catalogId']
            : null);
    final value = catalogId?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }

  String _normalizedPrice(String materialId) =>
      _priceControllers[materialId]!.text.trim().replaceAll(',', '.');

  bool _validateSelectedPrices() {
    for (final materialId in _selectedMaterialIds) {
      final rawPrice = _normalizedPrice(materialId);
      final price = double.tryParse(rawPrice);
      if (price == null || !price.isFinite || price <= 0) {
        _showError(
          'Escribe un precio mayor a cero para cada libro seleccionado.',
        );
        return false;
      }
    }
    return true;
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
    SnackBarFormat().show(context, message, isError: true);
  }

  Future<void> _selectCutoffDate() async {
    final initialDate =
        DateTime.tryParse(_sourceCutAtController.text) ?? DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selectedDate != null && mounted) {
      setState(() {
        _sourceCutAtController.text = _formatDate(selectedDate);
      });
    }
  }

  Future<void> _cancel() async {
    final confirmed = await _confirm(
      title: 'Cancelar creación',
      message: _catalogCreated
          ? 'El catálogo ya se creó. ¿Deseas cerrar este formulario?'
          : '¿Deseas cancelar? Se perderán los datos ingresados.',
      confirmLabel: 'Cancelar',
    );
    if (confirmed && mounted) {
      Navigator.pop(context, _catalogCreated ? _selectedCampaignId : null);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Volver'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _selectMaterials() async {
    final selected = Set<String>.from(_selectedMaterialIds);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Libros del catálogo'),
          content: _materials.isEmpty
              ? const Text('No hay libros disponibles para seleccionar.')
              : SizedBox(
                  width: double.maxFinite,
                  height: 420,
                  child: ListView(
                    children: [
                      for (final material in _materials)
                        Column(
                          children: [
                            CheckboxListTile(
                              value: selected.contains(material.materialId),
                              title: Text(material.name),
                              subtitle: Text(
                                '${material.code} · ${material.category ?? 'Sin categoría'}',
                              ),
                              contentPadding: EdgeInsets.zero,
                              onChanged: (value) => setDialogState(() {
                                if (value == true) {
                                  selected.add(material.materialId);
                                } else {
                                  selected.remove(material.materialId);
                                }
                              }),
                            ),
                            if (selected.contains(material.materialId))
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  bottom: 8,
                                ),
                                child: TextField(
                                  controller: _priceControllers.putIfAbsent(
                                    material.materialId,
                                    TextEditingController.new,
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Precio del libro',
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _selectedMaterialIds
          ..clear()
          ..addAll(selected);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final campaignIds = widget.campaigns
        .map((campaign) => campaign['campaignId'])
        .toSet();
    final selectedCampaignIsValid = campaignIds.contains(_selectedCampaignId);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InputTextFormart(
            labelText: 'Nombre del catálogo',
            hintText: 'Escribe el nombre del catálogo',
            controller: _nameController,
            maxLength: 80,
            validator: (value) => value?.trim().isEmpty ?? true
                ? 'Escribe el nombre del catálogo'
                : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: selectedCampaignIsValid ? _selectedCampaignId : null,
            decoration: const InputDecoration(labelText: 'Campaña'),
            items: [
              for (final campaign in widget.campaigns)
                DropdownMenuItem(
                  value: campaign['campaignId'],
                  child: Text(campaign['name'] ?? ''),
                ),
            ],
            validator: (value) =>
                value == null ? 'Selecciona una campaña' : null,
            onChanged: _catalogCreated
                ? null
                : (value) => setState(() => _selectedCampaignId = value),
          ),
          const SizedBox(height: 16),
          InputTextFormart(
            labelText: 'Tipo de origen',
            hintText: 'Ej. GEMA',
            controller: _sourceTypeController,
            maxLength: 40,
            validator: (value) => value?.trim().isEmpty ?? true
                ? 'Escribe el tipo de origen'
                : null,
          ),
          const SizedBox(height: 16),
          InputTextFormart(
            labelText: 'Nombre del origen',
            hintText: 'Escribe el nombre del origen',
            controller: _sourceNameController,
            maxLength: 100,
            validator: (value) => value?.trim().isEmpty ?? true
                ? 'Escribe el nombre del origen'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _sourceCutAtController,
            readOnly: true,
            onTap: _catalogCreated ? null : _selectCutoffDate,
            decoration: const InputDecoration(
              labelText: 'Fecha de corte del origen',
              suffixIcon: Icon(Icons.calendar_today),
            ),
            validator: (value) => DateTime.tryParse(value ?? '') == null
                ? 'Selecciona una fecha de corte válida'
                : null,
          ),
          const SizedBox(height: 16),
          InputTextFormart(
            labelText: 'Moneda',
            hintText: 'Ej. MXN',
            controller: _currencyController,
            maxLength: 3,
            validator: (value) {
              final currency = value?.trim() ?? '';
              return RegExp(r'^[A-Za-z]{3}$').hasMatch(currency)
                  ? null
                  : 'Escribe el código de moneda de 3 letras';
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _isLoadingMaterials || _catalogCreated
                ? null
                : _selectMaterials,
            child: Row(
              children: [
                const Expanded(child: Text('Seleccionar libros')),
                Text('${_selectedMaterialIds.length} seleccionados'),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          if (_isLoadingMaterials)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (!_isLoadingMaterials && _materials.isEmpty)
            TextButton(
              onPressed: _loadMaterials,
              child: const Text('No hay libros cargados. Reintentar'),
            ),
          TextFormat.subtitle(
            'Libros incluidos: ${_selectedMaterialIds.length}',
          ),
          for (final materialId in _selectedMaterialIds)
            ListTile(
              dense: true,
              title: Text(
                _materials
                    .firstWhere((material) => material.materialId == materialId)
                    .name,
              ),
              subtitle: Text(
                'Precio: ${_priceControllers[materialId]?.text ?? ''}',
              ),
            ),
          if (_errorMessage != null)
            TextFormat.bodySecondary(_errorMessage!, color: Colors.red),
          const SizedBox(height: 16),
          if (_catalogCreated && _createdCatalogId == null)
            ButtonFormat.primary(
              label: 'Cerrar y actualizar',
              isLoading: _isSaving,
              onPressed: () => Navigator.pop(context, _selectedCampaignId),
            )
          else
            ButtonFormat.primary(
              label: _catalogCreated ? 'Reintentar libros' : 'Crear catálogo',
              formKey: _formKey,
              onPressed: _save,
              isLoading: _isSaving || _isLoadingMaterials,
            ),
          ButtonFormat.secondary(
            label: 'Cancelar',
            onPressed: _cancel,
            isLoading: _isSaving,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
