import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:flutter/material.dart';

// Pantalla de notificaciones con diseño de cuadrícula responsiva.
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ScaffoldFormat(
      titleAppBar: "Notificaciones",
      isResponsive: true,
      children: [
        ContainerListTile(
          icon: AppIcon.notifications,
          title: "Nueva actualización",
          subtitle: "Se ha actualizado la lista de libros y materiales.",
        ),
        ContainerListTile(
          icon: AppIcon.deposits,
          title: "Depósito confirmado",
          subtitle: "Tu depósito reciente ha sido verificado con éxito.",
        ),
        ContainerListTile(
          icon: AppIcon.trainings,
          title: "Próxima capacitación",
          subtitle: "Taller virtual este sábado a las 9:00 AM.",
        ),
        ContainerListTile(
          icon: AppIcon.appeals,
          title: "Estado de apelación",
          subtitle: "Tu solicitud se encuentra en proceso de revisión.",
        ),
      ],
    );
  }
}
