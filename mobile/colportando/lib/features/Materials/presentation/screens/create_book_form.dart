import 'dart:io';

import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/dialog_format.dart';
import 'package:colportando/core/widgets/file_upload_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CreateBookForm extends ConsumerStatefulWidget {
  const CreateBookForm({super.key});

  @override
  ConsumerState<CreateBookForm> createState() => _CreateBookFormState();
}

class _CreateBookFormState extends ConsumerState<CreateBookForm> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _resourcePaths = <String>[];
  String? _coverPath;
  String? _errorMessage;
  bool _isBonus = false;
  bool _isSaving = false;
  int _descriptionWordCount = 0;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_categoryController.text.trim().isEmpty) {
      final withoutCategory = await _confirm(
        title: 'Libro sin categoría',
        message: '¿Quieres crear el libro sin una categoría?',
      );
      if (!withoutCategory || !mounted) return;
    }
    final confirmed = await _confirm(
      title: 'Crear libro',
      message: '¿Deseas crear este libro?',
    );
    if (!confirmed || !mounted) return;

    final workspace = ref.read(workspaceProvider).workspace;
    final clubId = workspace == null || workspace.clubs.isEmpty
        ? null
        : workspace.clubs.first.clubId;
    if (clubId == null || clubId.isEmpty) {
      const error = 'No se encontró un club asignado para esta cuenta.';
      setState(() {
        _errorMessage = error;
      });
      SnackBarFormat().show(context, error, isError: true);
      return;
    }

    setState(() => _isSaving = true);
    Map<String, dynamic>? material;
    try {
      material = await ref
          .read(catalogProvider.notifier)
          .createMaterial(
            clubId: clubId,
            code: _codeController.text.trim(),
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim().isEmpty
                ? null
                : _descriptionController.text.trim(),
            category: _categoryController.text.trim().isEmpty
                ? null
                : _categoryController.text.trim(),
          );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
    if (!mounted) return;

    if (material == null) {
      final error =
          ref.read(catalogProvider).errorMessage ??
          'No se pudo crear el material.';
      setState(() => _errorMessage = error);
      SnackBarFormat().show(context, error, isError: true);
      return;
    }

    SnackBarFormat().show(context, 'Material creado correctamente');
    Navigator.pop(context, true);
  }

  Future<void> _cancel() async {
    final confirmed = await _confirm(
      title: 'Cancelar creación',
      message: '¿Deseas cancelar? Se perderán los datos ingresados.',
    );
    if (confirmed && mounted) Navigator.pop(context);
  }

  Future<bool> _confirm({
    required String title,
    required String message,
  }) async {
    var confirmed = false;
    await DialogFormat(
      title: title,
      content: Text(message),
      onPressed: () => confirmed = true,
    ).show(context);
    return confirmed;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FileUploadFormat(
            label: 'Subir portada',
            fileName: _coverPath,
            fileType: FileType.image,
            allowedExtensions: const ['jpg', 'jpeg', 'png'],
            onFileSelected: (path) => setState(() => _coverPath = path),
            onRemove: () => setState(() => _coverPath = null),
          ),
          if (_coverPath != null) ...[
            AppSpacing.heightSmall,
            ClipRRect(
              borderRadius: AppSpacing.borderSmall,
              child: Image.file(
                File(_coverPath!),
                height: 150,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    TextFormat.bodySecondary('No se pudo mostrar la portada.'),
              ),
            ),
          ],
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Título',
            hintText: 'Escribe el título del libro',
            controller: _nameController,
            maxLength: 100,
            validator: (value) {
              final name = value?.trim() ?? '';
              if (name.isEmpty) return 'Escribe el título del libro';
              return null;
            },
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Código del material',
            hintText: 'Ej. LIB-001',
            controller: _codeController,
            maxLength: 50,
            validator: (value) => value?.trim().isEmpty ?? true
                ? 'Escribe el código del material'
                : null,
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Descripción',
            hintText: 'Describe el libro',
            controller: _descriptionController,
            maxLength: 500,
            maxLines: 3,
            inputFormatters: const [
              WordLimitTextInputFormatter(
                maxWords: TextFormat.descriptionWordLimit,
              ),
            ],
            onChanged: (value) => setState(
              () => _descriptionWordCount = TextFormat.descriptionWordCount(
                value,
              ),
            ),
            validator: (value) {
              final words = TextFormat.descriptionWordCount(value ?? '');
              return words > TextFormat.descriptionWordLimit
                  ? 'La descripción debe tener máximo ${TextFormat.descriptionWordLimit} palabras.'
                  : null;
            },
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextFormat.label(
              '$_descriptionWordCount/${TextFormat.descriptionWordLimit} palabras',
              color: _descriptionWordCount == TextFormat.descriptionWordLimit
                  ? AppColor.warning
                  : AppColor.gray,
            ),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            labelText: 'Categoría',
            hintText: 'Escribe la categoría (opcional)',
            controller: _categoryController,
            maxLength: 50,
          ),
          if (_categoryController.text.isEmpty)
            TextFormat.bodySecondary('La categoría es opcional.'),
          if (_errorMessage != null)
            TextFormat.bodySecondary(
              _errorMessage!,
              color: AppColor.error,
              fontWeight: FontWeight.w700,
            ),
          AppSpacing.heightMedium,
          FileUploadFormat(
            label: 'Agregar recurso',
            allowCamera: false,
            allowMultiple: true,
            fileType: FileType.custom,
            allowedExtensions: const [
              'jpg',
              'jpeg',
              'png',
              'gif',
              'webp',
              'mp4',
              'pdf',
            ],
            onFilesSelected: (paths) => setState(() {
              for (final path in paths) {
                final extension = path.split('.').last.toLowerCase();
                if ([
                      'jpg',
                      'jpeg',
                      'png',
                      'gif',
                      'webp',
                      'mp4',
                      'mov',
                      'avi',
                      'mkv',
                      'webm',
                      'pdf',
                    ].contains(extension) &&
                    !_resourcePaths.contains(path)) {
                  _resourcePaths.add(path);
                }
              }
            }),
          ),
          for (final path in _resourcePaths)
            ListTile(
              dense: true,
              title: Text(path.split(Platform.pathSeparator).last),
              trailing: IconButton(
                icon: AppIcon.cancel,
                onPressed: () => setState(() => _resourcePaths.remove(path)),
              ),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Bonificable'),
            value: _isBonus,
            onChanged: (value) => setState(() => _isBonus = value),
          ),
          ButtonFormat.primary(
            label: 'Crear libro',
            formKey: _formKey,
            onPressed: _save,
            isLoading: _isSaving,
          ),
          ButtonFormat.secondary(label: 'Cancelar', onPressed: _cancel),
        ],
      ),
    );
  }
}
