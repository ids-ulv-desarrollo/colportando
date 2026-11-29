import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Utilidades compartidas para consultar datos transversales de Workspace entre pantallas.
class GlobalProvider {
  const GlobalProvider._();

  // Obtiene el club activo del usuario o el indicado; muestra aviso si no existe.
  static WorkspaceClub? activeClub(
    BuildContext context,
    WidgetRef ref, {
    String? clubId,
    bool showError = true,
  }) {
    final clubs = ref.read(workspaceProvider).workspace?.clubs ?? const [];
    final club = (clubId != null && clubId.isNotEmpty)
        ? clubs.where((item) => item.clubId == clubId).firstOrNull
        : clubs.firstOrNull;

    if (club == null || club.clubId.isEmpty) {
      if (showError && context.mounted) {
        SnackBarFormat().show(
          context,
          'No se encontró un club asignado para esta cuenta.',
          isError: true,
        );
      }
      return null;
    }
    return club;
  }

  // Devuelve el identificador del club activo del workspace actual.
  static String? activeClubId(
    BuildContext context,
    WidgetRef ref, {
    String? clubId,
    bool showError = true,
  }) {
    return activeClub(
      context,
      ref,
      clubId: clubId,
      showError: showError,
    )?.clubId;
  }

  // Extrae de forma segura la lista de elementos de una respuesta tipo mapa.
  static List<Map<String, dynamic>> extractItems(
    Map<String, dynamic>? response,
  ) {
    final rawItems = response?['items'];
    if (rawItems is! List) return const [];
    return rawItems
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // Ejecuta una consulta de lista en Workspace y muestra SnackBar si falla.
  static Future<List<Map<String, dynamic>>?> _fetchClubItems({
    required BuildContext context,
    required WidgetRef ref,
    required Future<Map<String, dynamic>?> Function(String clubId) request,
    required String fallbackError,
    String? clubId,
  }) async {
    final id = activeClubId(context, ref, clubId: clubId);
    if (id == null) return null;

    final response = await request(id);
    if (!context.mounted) return null;

    final error = ref.read(workspaceProvider).errorMessage;
    if (error != null && error.isNotEmpty) {
      SnackBarFormat().show(context, error, isError: true);
      return null;
    }
    if (response == null) {
      SnackBarFormat().show(context, fallbackError, isError: true);
      return null;
    }
    return extractItems(response);
  }

  // Consulta las campañas visibles del club activo.
  static Future<List<Map<String, dynamic>>?> fetchClubCampaigns(
    BuildContext context,
    WidgetRef ref, {
    String? clubId,
  }) {
    return _fetchClubItems(
      context: context,
      ref: ref,
      clubId: clubId,
      fallbackError: 'Error al cargar las campañas.',
      request: (id) =>
          ref.read(workspaceProvider.notifier).listClubCampaigns(clubId: id),
    );
  }

  // Consulta las membresías registradas del club activo.
  static Future<List<Map<String, dynamic>>?> fetchClubMemberships(
    BuildContext context,
    WidgetRef ref, {
    String? clubId,
  }) {
    return _fetchClubItems(
      context: context,
      ref: ref,
      clubId: clubId,
      fallbackError: 'Error al cargar las membresías.',
      request: (id) =>
          ref.read(workspaceProvider.notifier).listClubMemberships(clubId: id),
    );
  }

  // Consulta los programas de capacitación visibles del club activo.
  static Future<List<Map<String, dynamic>>?> fetchClubTrainingPrograms(
    BuildContext context,
    WidgetRef ref, {
    String? clubId,
  }) {
    return _fetchClubItems(
      context: context,
      ref: ref,
      clubId: clubId,
      fallbackError: 'Error al cargar las capacitaciones.',
      request: (id) => ref
          .read(workspaceProvider.notifier)
          .listClubTrainingPrograms(clubId: id),
    );
  }
}
