import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/inputs/date_picker_format.dart';
import 'package:colportando/core/widgets/overlays/dialog_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Formulario para crear o reutilizar un catálogo de campaña con sus libros y precios.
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
  final _materials = <CatalogMaterial>[];
  final _selectedMaterialIds = <String>{};
  final _addedMaterialIds = <String>{};
  final _priceControllers = <String, TextEditingController>{};
  final _bonusEligibleById = <String, bool>{};
  final _sourceItemsById = <String, Map<String, dynamic>>{};
  static const _currencies = ['MXN', 'USD', 'EUR', 'COP', 'GTQ'];
  String _selectedCurrency = 'MXN';
  String? _selectedCampaignId;
  String? _createdCatalogId;
  bool _isLoadingMaterials = true;
  bool _isSaving = false;
  bool _catalogCreated = false;

  @override
  void initState() {
    super.initState();
    _selectedCampaignId = widget.initialCampaignId;
    _sourceCutAtController.text = GlobalFormatDate.toApi(DateTime.now());
    final source = widget.sourceCatalog;
    if (source != null) {
      _nameController.text = source.name;
      _sourceTypeController.text = source.sourceType;
      _sourceNameController.text = source.sourceName;
      final sourceCurrency = source.currency.trim().toUpperCase();
      if (sourceCurrency.isNotEmpty) _selectedCurrency = sourceCurrency;
      final cutoff = DateTime.tryParse(source.sourceCutAt);
      if (cutoff != null) {
        _sourceCutAtController.text = GlobalFormatDate.toApi(cutoff);
      }

      for (final item in source.items) {
        final id = item['materialId'];
        if (id is! String || id.isEmpty || !_selectedMaterialIds.add(id)) {
          continue;
        }
        _sourceItemsById[id] = item;
        _bonusEligibleById[id] = item['bonusEligible'] == true;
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
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMaterials() async {
    setState(() => _isLoadingMaterials = true);
    List<CatalogMaterial>? materials;
    try {
      materials = await ref
          .read(catalogProvider.notifier)
          .listAllClubMaterials(clubId: widget.clubId);
    } finally {
      if (mounted) setState(() => _isLoadingMaterials = false);
    }
    if (!mounted) return;

    if (materials == null) {
      SnackBarFormat().show(
        context,
        ref.read(catalogProvider).errorMessage ??
            'No se pudieron cargar los libros.',
        isError: true,
      );
      return;
    }

    setState(() {
      final materialsById = {
        for (final material in _materials) material.materialId: material,
        for (final material in materials!) material.materialId: material,
      };
      _materials
        ..clear()
        ..addAll(materialsById.values);
    });
  }

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (!_validateSelectedPrices()) return;

    final confirmed = await _confirm(
      title: _catalogCreated ? 'Completar catálogo' : 'Confirmar catálogo',
      message: _catalogCreated
          ? '¿Deseas continuar agregando los libros pendientes?'
          : '¿Deseas crear este catálogo?',
    );
    if (!confirmed || !mounted) return;
    setState(() => _isSaving = true);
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
              currency: _selectedCurrency,
            );
        if (!mounted) return;
        if (result == null) {
          SnackBarFormat().show(
            context,
            ref.read(catalogProvider).errorMessage ??
                'No se pudo crear el catálogo.',
            isError: true,
          );
          return;
        }

        _catalogCreated = true;
        _createdCatalogId = _getCatalogId(result);
      }

      if (_selectedMaterialIds.isNotEmpty && _createdCatalogId == null) {
        SnackBarFormat().show(
          context,
          'El catálogo se creó, pero la respuesta no incluyó su identificador. '
          'No se pudieron agregar los libros.',
          isError: true,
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
              bonusEligible: _bonusEligibleById[materialId] ?? false,
              validFrom: sourceItem?['validFrom']?.toString(),
              validTo: sourceItem?['validTo']?.toString(),
            );
        if (!mounted) return;
        if (result == null) {
          final material = _materials.firstWhere(
            (item) => item.materialId == materialId,
          );
          SnackBarFormat().show(
            context,
            'El catálogo se creó, pero no se pudo agregar '
            '${material.name}: ${ref.read(catalogProvider).errorMessage ?? 'error del servidor'}.',
            isError: true,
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
      final error = GlobalValidator.validateBookPrice(
        _normalizedPrice(materialId),
      );
      if (error != null) {
        SnackBarFormat().show(context, error, isError: true);
        return false;
      }
    }
    return true;
  }

  Future<void> _selectCutoffDate() async {
    final selectedDate = await const DatePickerFormat().show(context);
    if (selectedDate != null && mounted) {
      setState(() {
        _sourceCutAtController.text = GlobalFormatDate.toApi(selectedDate);
      });
    }
  }

  Future<void> _cancel() async {
    final confirmed = await _confirm(
      title: 'Cancelar creación',
      message: _catalogCreated
          ? 'El catálogo ya se creó. ¿Deseas cerrar este formulario?'
          : '¿Deseas cancelar? Se perderán los datos ingresados.',
    );
    if (confirmed && mounted) {
      Navigator.pop(context, _catalogCreated ? _selectedCampaignId : null);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
  }) async {
    var confirmed = false;
    await DialogFormat(
      title: title,
      content: TextFormat.body(message),
      onPressed: () => confirmed = true,
    ).show(context);
    return confirmed;
  }

  Future<void> _selectMaterials() async {
    final selected = Set<String>.from(_selectedMaterialIds);
    final bonusEligibleById = Map<String, bool>.of(_bonusEligibleById);
    var confirmed = false;
    await DialogFormat(
      title: 'Libros del catálogo',
      content: StatefulBuilder(
        builder: (context, setDialogState) => _materials.isEmpty
            ? TextFormat.body('No hay libros disponibles para seleccionar.')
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
                            title: TextFormat.body(material.name),
                            subtitle: TextFormat.label(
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
                              padding: AppSpacing.paddingSymetric16_0,
                              child: InputTextFormart(
                                labelText:
                                    'Precio del libro ($_selectedCurrency)',
                                prefixIcon: TextFormat.body(
                                  GlobalLabels.currencySymbol(
                                    _selectedCurrency,
                                  ),
                                ),
                                hintText: 'Ej. 120.00',
                                controller: _priceControllers.putIfAbsent(
                                  material.materialId,
                                  TextEditingController.new,
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                maxLength: 12,
                                validator: GlobalValidator.validateBookPrice,
                              ),
                            ),
                          if (selected.contains(material.materialId))
                            CheckboxListTile(
                              value:
                                  bonusEligibleById[material.materialId] ??
                                  false,
                              title: TextFormat.body('Bonificable'),
                              onChanged: (value) => setDialogState(() {
                                bonusEligibleById[material.materialId] =
                                    value ?? false;
                              }),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
      ),
      onPressed: () => confirmed = true,
    ).show(context);

    if (confirmed && mounted) {
      setState(() {
        _selectedMaterialIds
          ..clear()
          ..addAll(selected);
        _bonusEligibleById
          ..clear()
          ..addAll(bonusEligibleById);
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
          AppSpacing.heightMedium,
          DropdownFormat<String>(
            value: selectedCampaignIsValid ? _selectedCampaignId : null,
            labelText: 'Campaña',
            items: [
              for (final campaign in widget.campaigns)
                DropdownMenuItem(
                  value: campaign['campaignId'],
                  child: TextFormat.body(campaign['name'] ?? ''),
                ),
            ],
            validator: (value) =>
                value == null ? 'Selecciona una campaña' : null,
            onChanged: _catalogCreated
                ? null
                : (value) => setState(() => _selectedCampaignId = value),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Tipo de origen',
            hintText: 'Ej. GEMA',
            controller: _sourceTypeController,
            maxLength: 40,
            validator: (value) => value?.trim().isEmpty ?? true
                ? 'Escribe el tipo de origen'
                : null,
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Nombre del origen',
            hintText: 'Escribe el nombre del origen',
            controller: _sourceNameController,
            maxLength: 100,
            validator: (value) => value?.trim().isEmpty ?? true
                ? 'Escribe el nombre del origen'
                : null,
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _sourceCutAtController,
            labelText: 'Fecha de corte del origen',
            hintText: 'YYYY-MM-DD',
            maxLength: 10,
            validator: (value) => DateTime.tryParse(value ?? '') == null
                ? 'Selecciona una fecha de corte válida'
                : null,
            suffixIcon: ButtonFormat.icon(
              icon: AppIcon.calendar,
              onPressed: () {
                if (!_catalogCreated) _selectCutoffDate();
              },
            ),
          ),
          AppSpacing.heightMedium,
          DropdownFormat<String>(
            value: _selectedCurrency,
            labelText: 'Moneda',
            items: [
              for (final code in {..._currencies, _selectedCurrency})
                DropdownMenuItem(value: code, child: TextFormat.body(code)),
            ],
            onChanged: _catalogCreated
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _selectedCurrency = value);
                    }
                  },
          ),
          AppSpacing.heightMedium,
          ButtonFormat.secondary(
            label:
                'Seleccionar libros (${_selectedMaterialIds.length} seleccionados)',
            onPressed: _isLoadingMaterials || _catalogCreated
                ? () {}
                : _selectMaterials,
          ),
          if (!_isLoadingMaterials && _materials.isEmpty) ...[
            AppSpacing.heightSmall,
            TextFormat.bodySecondary('No hay libros cargados.'),
            AppSpacing.heightSmall,
            ButtonFormat.secondary(
              label: 'Reintentar',
              onPressed: _loadMaterials,
            ),
          ],
          if (_isLoadingMaterials)
            const Padding(
              padding: AppSpacing.paddingSmall,
              child: Center(child: CircularLoading()),
            ),
          AppSpacing.heightSmall,
          TextFormat.subtitle(
            'Libros incluidos: ${_selectedMaterialIds.length}',
          ),
          for (final materialId in _selectedMaterialIds)
            ListTile(
              dense: true,
              title: TextFormat.body(
                _materials
                    .firstWhere((material) => material.materialId == materialId)
                    .name,
              ),
              subtitle: TextFormat.label(
                'Precio: ${_priceControllers[materialId]?.text ?? ''} · '
                '${_bonusEligibleById[materialId] == true ? 'Bonificable' : 'Sin bonificación'}',
              ),
            ),
          AppSpacing.heightMedium,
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
              isLoading: _isSaving,
            ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(label: 'Cancelar', onPressed: _cancel),
        ],
      ),
    );
  }
}
