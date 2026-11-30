import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/circular_loading.dart';
import 'package:colportando/core/widgets/dropdown_format.dart';
import 'package:colportando/core/widgets/error_http_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AddCatalogItemForm extends ConsumerStatefulWidget {
  final String clubId;
  final CampaignCatalog catalog;
  final VoidCallback onAdded;

  const AddCatalogItemForm({
    super.key,
    required this.clubId,
    required this.catalog,
    required this.onAdded,
  });

  @override
  ConsumerState<AddCatalogItemForm> createState() => _AddCatalogItemFormState();
}

class _AddCatalogItemFormState extends ConsumerState<AddCatalogItemForm> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  List<CatalogMaterial>? _materials;
  String? _materialId;
  String? _errorMessage;
  bool _bonusEligible = false;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMaterials();
    });
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadMaterials() async {
    setState(() => _isLoading = true);
    final materials = await ref
        .read(catalogProvider.notifier)
        .listAllClubMaterials(clubId: widget.clubId);
    if (!mounted) return;

    final includedIds = widget.catalog.items
        .map((item) => item['materialId']?.toString())
        .toSet();
    setState(() {
      _isLoading = false;
      _materials = materials
          ?.where((material) => !includedIds.contains(material.materialId))
          .toList();
      _errorMessage = materials == null
          ? ref.read(catalogProvider).errorMessage ??
                'No se pudieron cargar los materiales del club.'
          : null;
    });
  }

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final onAdded = widget.onAdded;
    final result = await ref
        .read(catalogProvider.notifier)
        .addCatalogItem(
          catalogId: widget.catalog.catalogId,
          materialId: _materialId!,
          listPrice: _priceController.text.trim().replaceAll(',', '.'),
          bonusEligible: _bonusEligible,
        );
    if (result != null) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
      onAdded();
      return;
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _errorMessage =
          ref.read(catalogProvider).errorMessage ??
          'No se pudo agregar el material al catálogo.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final materials = _materials;
    if (_isLoading) return const Center(child: CircularLoading());
    if (materials == null) {
      return ErrorHttpFormat(message: _errorMessage!, onRetry: _loadMaterials);
    }
    if (materials.isEmpty) {
      return TextFormat.body('No hay materiales disponibles para agregar.');
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownFormat<String>(
            value: _materialId,
            labelText: 'Material',
            items: [
              for (final material in materials)
                DropdownMenuItem(
                  value: material.materialId,
                  child: TextFormat.body('${material.name} · ${material.code}'),
                ),
            ],
            validator: (value) =>
                value == null ? 'Selecciona un material' : null,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _materialId = value),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Precio de lista (${widget.catalog.currency})',
            prefixIcon: TextFormat.body(
              GlobalLabels.currencySymbol(widget.catalog.currency),
            ),
            hintText: 'Ej. 120.00',
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            maxLength: 12,
            validator: GlobalValidator.validateBookPrice,
          ),
          CheckboxListTile(
            title: TextFormat.body('Bonificable'),
            contentPadding: EdgeInsets.zero,
            value: _bonusEligible,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _bonusEligible = value ?? false),
          ),
          if (_errorMessage != null) ...[
            ErrorHttpFormat(message: _errorMessage!),
            AppSpacing.heightMedium,
          ],
          ButtonFormat.primary(
            label: 'Agregar material',
            onPressed: _save,
            isLoading: _isSaving,
          ),
        ],
      ),
    );
  }
}
