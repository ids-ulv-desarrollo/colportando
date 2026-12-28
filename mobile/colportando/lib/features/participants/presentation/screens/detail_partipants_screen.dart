import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/overlays/dialog_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

class DetailPartipantsScreen extends StatefulWidget {
  const DetailPartipantsScreen({super.key});

  @override
  State<DetailPartipantsScreen> createState() => _DetailPartipantsScreenState();
}

class _DetailPartipantsScreenState extends State<DetailPartipantsScreen> {
  String? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final List<String> nameDoc = ["Doc 1", "Doc 2"];
    final List<String> typeDoc = [
      "Carta de recomendación",
      "Certificado de bautizmo",
    ];
    return ScaffoldFormat(
      titleAppBar: 'Participante',
      actions: [
        ButtonFormat.icon(
          icon: AppIcon.edit,
          onPressed: () {
            BottomSheetFormat.content(
              StatefulBuilder(
                builder: (sheetContext, setSheetState) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownFormat<String>(
                      labelText: "Estado",
                      hintText: 'Selecciona una opción',
                      value: _selectedStatus,
                      onChanged: (value) {
                        setState(() => _selectedStatus = value);
                        setSheetState(() {});
                      },
                      validator: GlobalValidator.validateRequired,
                      items: const [
                        DropdownMenuItem(
                          value: 'Aceptado',
                          child: Text('Aceptado'),
                        ),
                        DropdownMenuItem(
                          value: 'Rechazado',
                          child: Text('Rechazado'),
                        ),
                      ],
                    ),
                    AppSpacing.heightMedium,
                    ButtonFormat.primary(
                      label: 'Guardar',
                      onPressed: () {
                        SnackBarFormat().show(
                          context,
                          "Participante eliminado",
                        );
                        Navigator.pop(sheetContext);
                      },
                    ),
                    AppSpacing.heightSmall,
                    ButtonFormat.secondary(
                      label: 'Cancelar',
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
              ),
              title: "Editar participación",
            ).show(context);
          },
        ),
        ButtonFormat.icon(
          icon: AppIcon.delete,
          onPressed: () {
            DialogFormat(
              title: 'Eliminar participante',
              content: TextFormat.body(
                "Confirma la eliminación del participante",
              ),
              onPressed: () {
                SnackBarFormat().show(context, "Participante eliminado");
                Navigator.pop(context);
              },
            ).show(context);
          },
        ),
      ],
      children: [
        Row(
          children: [
            Expanded(child: TextFormat.title('Nombre del participante')),
          ],
        ),
        AppSpacing.heightMedium,
        ContainerFormat(
          children: [
            TextFormat.subtitle("Tipo"),
            AppSpacing.heightMedium,
            TextFormat.subtitle("Estado"),
            AppSpacing.heightMedium,
            TextFormat.body("Residencia"),
            AppSpacing.heightSmall,
            TextFormat.body("Email"),
            AppSpacing.heightSmall,
            TextFormat.body("Telefono"),
            AppSpacing.heightMedium,
            TextFormat.subtitle("Documentos"),
            AppSpacing.heightSmall,
            ListViewFormat(
              emptyMessage: "No hay documentos aún",
              itemCount: 0,
              itemBuilder: (context, index) {
                return ContainerListTile(
                  onPressed: () =>
                      Navigator.pushNamed(context, GlobalRoute.participants),
                  title: nameDoc[index],
                  subtitle: typeDoc[index],
                  icon: AppIcon.document,
                );
              },
            ),
            AppSpacing.heightMedium,
          ],
        ),
      ],
    );
  }
}
