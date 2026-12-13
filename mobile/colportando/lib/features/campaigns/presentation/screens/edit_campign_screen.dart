import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/date_picker_format.dart';
import 'package:colportando/core/widgets/overlays/dialog_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EditCampignScreen extends ConsumerStatefulWidget {
  const EditCampignScreen({super.key});

  @override
  ConsumerState<EditCampignScreen> createState() => _EditCampignScreenState();
}

class _EditCampignScreenState extends ConsumerState<EditCampignScreen> {
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String? _selectedStatus;

  Future<void> _selectDate(TextEditingController controller) async {
    final pickedDate = await const DatePickerFormat().show(context);

    if (pickedDate != null) {
      final formattedDate =
          "${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.year}";
      controller.text = formattedDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldFormat(
      formKey: _formKey,
      titleAppBar: 'Editar Campaña',
      actions: [
        ButtonFormat.icon(
          icon: AppIcon.delete,
          onPressed: () {
            DialogFormat(
              title: "Eiliminar campaña",
              content: TextFormat.body("Confirma la eliminación de la campaña"),
              onPressed: () {
                SnackBarFormat().show(
                  context,
                  "Campaña eliminada exitosamente",
                );
                Navigator.pop(context);
              },
            ).show(context);
          },
        ),
      ],
      children: [
        TextFormat.subtitle("Ingresa los nuevos datos de la campaña"),
        AppSpacing.heightMedium,
        TextFormat.body("Nombre de la campaña"),
        AppSpacing.heightMedium,
        const InputTextFormart(
          prefixIcon: AppIcon.campaign,
          validator: GlobalValidator.validateRequired,
          labelText: "Nombre",
          hintText: "Ingresa un nuevo nombre",
          maxLength: 30,
        ),
        AppSpacing.heightMedium,
        TextFormat.body('Periodo de la campaña'),
        AppSpacing.heightMedium,
        Row(
          children: [
            Expanded(
              child: InputTextFormart(
                validator: GlobalValidator.validateRequired,
                controller: _startDateController,
                labelText: 'Inicio',
                hintText: 'Ej. 01/06/2026',
                maxLength: 15,
                suffixIcon: ButtonFormat.icon(
                  icon: AppIcon.calendar,
                  onPressed: () => _selectDate(_startDateController),
                ),
              ),
            ),
            AppSpacing.widthMedium,
            Expanded(
              child: InputTextFormart(
                validator: GlobalValidator.validateRequired,
                controller: _endDateController,
                labelText: 'Fin',
                hintText: 'Ej. 01/08/2026',
                maxLength: 15,
                suffixIcon: ButtonFormat.icon(
                  icon: AppIcon.calendar,
                  onPressed: () => _selectDate(_endDateController),
                ),
              ),
            ),
          ],
        ),
        AppSpacing.heightMedium,
        TextFormat.body("Estado de la campaña"),
        AppSpacing.heightMedium,
        DropdownFormat<String>(
          prefixIcon: AppIcon.calendar,
          labelText: "Estado",
          hintText: 'Selecciona un estado',
          value: _selectedStatus,
          onChanged: (value) {
            setState(() => _selectedStatus = value);
          },
          validator: GlobalValidator.validateRequired,
          items: const [
            DropdownMenuItem(value: 'Activa', child: Text('Activa')),
            DropdownMenuItem(value: 'Proxima', child: Text('Próxima')),
            DropdownMenuItem(value: 'Finalizada', child: Text('Finalizada')),
          ],
        ),
        TextFormat.bodySecondary("Puedes cerrar la campaña"),
        AppSpacing.heightMedium,
        ButtonFormat.dialog(
          formKey: _formKey,
          onConfirm: () {
            DialogFormat(
              title: "¿Estas seguro?",
              content: TextFormat.body(
                "Confirma la modificación de la campaña.",
              ),
              onPressed: () {
                SnackBarFormat().show(
                  context,
                  "Campaña modificada exitosamente",
                );
                Navigator.pop(context);
              },
            ).show(context);
          },
        ),
      ],
    );
  }
}
