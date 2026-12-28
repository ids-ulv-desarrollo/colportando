import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/date_picker_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/trainings/presentation/riverpod/training_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Hoja modal para crear un nuevo programa de capacitación en el club activo.
Future<bool> showCreateTrainingProgramSheet(
  BuildContext context, {
  required String clubId,
  required String clubName,
}) async {
  final result = await BottomSheetFormat.content(
    _CreateTrainingProgramDialog(clubId: clubId, clubName: clubName),
    title: 'Nuevo programa de capacitación',
  ).show<bool>(context);
  return result == true;
}

class _CreateTrainingProgramDialog extends ConsumerStatefulWidget {
  final String clubId;
  final String clubName;

  const _CreateTrainingProgramDialog({
    required this.clubId,
    required this.clubName,
  });

  @override
  ConsumerState<_CreateTrainingProgramDialog> createState() =>
      _CreateTrainingProgramDialogState();
}

class _CreateTrainingProgramDialogState
    extends ConsumerState<_CreateTrainingProgramDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _versionController = TextEditingController();
  final _startsOnController = TextEditingController();
  final _endsOnController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _versionController.dispose();
    _startsOnController.dispose();
    _endsOnController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final date = await const DatePickerFormat().show(context);
    if (date != null && mounted) {
      controller.text = GlobalFormatDate.toApi(date);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final startsOn = _startsOnController.text.trim();
    final endsOn = _endsOnController.text.trim();

    final created = await ref
        .read(trainingProvider.notifier)
        .createProgram(
          clubId: widget.clubId,
          code: _codeController.text.trim().toUpperCase(),
          name: _nameController.text.trim(),
          versionLabel: _versionController.text.trim(),
          startsOn: startsOn.isEmpty ? null : startsOn,
          endsOn: endsOn.isEmpty ? null : endsOn,
        );

    if (created != null && mounted) {
      SnackBarFormat().show(context, 'Programa de capacitación creado.');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(trainingProvider.select((s) => s.isLoading));

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormat.bodySecondary('Club: ${widget.clubName}'),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _codeController,
            labelText: 'Código',
            hintText: 'Ej. CAP-2026',
            prefixIcon: AppIcon.trainings,
            maxLength: 50,
            validator: GlobalValidator.validateTrainingCode,
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _nameController,
            labelText: 'Nombre del programa',
            hintText: 'Ej. Capacitación inicial de aspirantes',
            prefixIcon: AppIcon.edit,
            maxLength: 100,
            validator: (value) =>
                GlobalValidator.validateRequiredMaxLength(value, 100),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _versionController,
            labelText: 'Versión inicial',
            hintText: 'Ej. 2026-v1',
            prefixIcon: AppIcon.document,
            maxLength: 50,
            validator: (value) =>
                GlobalValidator.validateRequiredMaxLength(value, 50),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _startsOnController,
            labelText: 'Fecha de inicio',
            hintText: 'YYYY-MM-DD',
            maxLength: 10,
            isRequired: false,
            validator: GlobalValidator.validateOptionalDate,
            suffixIcon: ButtonFormat.icon(
              icon: AppIcon.calendar,
              onPressed: () {
                if (!isLoading) _selectDate(_startsOnController);
              },
            ),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _endsOnController,
            labelText: 'Fecha de fin',
            hintText: 'YYYY-MM-DD',
            maxLength: 10,
            isRequired: false,
            validator: (value) => GlobalValidator.validateEndDate(
              value,
              _startsOnController.text,
            ),
            suffixIcon: ButtonFormat.icon(
              icon: AppIcon.calendar,
              onPressed: () {
                if (!isLoading) _selectDate(_endsOnController);
              },
            ),
          ),
          AppSpacing.heightMedium,
          ButtonFormat.primary(
            label: 'Crear programa',
            formKey: _formKey,
            isLoading: isLoading,
            onPressed: _submit,
          ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Cancelar',
            isLoading: isLoading,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }
}
