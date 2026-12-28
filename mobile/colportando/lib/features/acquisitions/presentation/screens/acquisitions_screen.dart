import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/features/acquisitions/presentation/widgets/create_acquisition_form.dart';
import 'package:colportando/features/catalog/presentation/riverpod/catalog_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla de solicitudes y recepción de material para colportaje.
class AcquisitionsScreen extends ConsumerWidget {
  const AcquisitionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      catalogProvider.select((state) => state.isLoading),
    );
    return ScaffoldFormat(
      titleAppBar: 'Adquisiciones',
      floatingActionButton: ButtonFormat.fab(
        icon: AppIcon.addAcquisition,
        label: 'Registrar pedido',
        onPressed: isLoading
            ? null
            : () {
                final club = ref
                    .read(workspaceProvider)
                    .workspace
                    ?.clubs
                    .firstOrNull;
                if (club == null || club.clubId.isEmpty) {
                  SnackBarFormat().show(
                    context,
                    'No se encontró un club asignado para esta cuenta.',
                    isError: true,
                  );
                  return;
                }
                BottomSheetFormat.content(
                  CreateAcquisitionForm(club: club),
                  title: 'Nuevo pedido',
                ).show<void>(context);
              },
      ),
      children: const [],
    );
  }
}
