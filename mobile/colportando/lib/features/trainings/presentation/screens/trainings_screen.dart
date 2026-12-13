import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/display/error_http_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/display/icon_format.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/layout/scaffold_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/trainings/presentation/riverpod/training_riverpod.dart';
import 'package:colportando/features/trainings/presentation/widgets/training_program_dialog.dart';
import 'package:colportando/features/trainings/presentation/widgets/training_sheets.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla principal del módulo de capacitaciones.
class TrainingsScreen extends ConsumerStatefulWidget {
  const TrainingsScreen({super.key});

  @override
  ConsumerState<TrainingsScreen> createState() => _TrainingsScreenState();
}

class _TrainingsScreenState extends ConsumerState<TrainingsScreen> {
  bool _isFetchingPrograms = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadPrograms);
  }

  WorkspaceClub? _resolveClub(List<WorkspaceClub> clubs) {
    if (clubs.isEmpty) return null;
    final selectedId = ref.read(trainingProvider).selectedClubId;
    return clubs.where((c) => c.clubId == selectedId).firstOrNull ??
        clubs.first;
  }

  Future<void> _loadPrograms({String? clubId}) async {
    if (!mounted) return;
    final workspace = ref.read(workspaceProvider).workspace;
    if (workspace == null) {
      await ref.read(workspaceProvider.notifier).getContext();
      return;
    }

    final club = _resolveClub(workspace.clubs);
    final targetClubId = clubId ?? club?.clubId;
    if (targetClubId == null) return;

    setState(() => _isFetchingPrograms = true);
    final response = await ref
        .read(workspaceProvider.notifier)
        .listClubTrainingPrograms(clubId: targetClubId);
    if (!mounted) return;

    setState(() => _isFetchingPrograms = false);
    final rawItems = response?['items'];
    if (rawItems is List) {
      final programs = rawItems
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      ref.read(trainingProvider.notifier).setPrograms(targetClubId, programs);
    }
  }

  Future<void> _openCreateProgram(WorkspaceClub club) async {
    final created = await showCreateTrainingProgramSheet(
      context,
      clubId: club.clubId,
      clubName: club.clubName,
    );
    if (created && mounted) {
      await _loadPrograms(clubId: club.clubId);
    }
  }

  Future<void> _handleProgramTap(
    WorkspaceClub club,
    Map<String, dynamic> program,
  ) async {
    final membershipId = club.membership?['membershipId']?.toString();
    final canManage = RoleNavigationConfig.canManageTrainings(club);
    final action = await showTrainingProgramDetailSheet(
      context,
      program,
      membershipId != null && membershipId.isNotEmpty ? membershipId : null,
      canManage: canManage,
    );
    if (!mounted || action == null) return;

    switch (action) {
      case 'qr':
        if (membershipId != null) {
          await showTrainingQrSheet(context, membershipId);
        }
      case 'attendance':
        await showTrainingAttendanceSheet(
          context,
          ref,
          clubId: club.clubId,
          program: program,
        );
      case 'criteria':
        await showPromotionCriteriaSheet(context, ref, program);
    }
  }

  Future<void> _handleExperienceRecognition(String clubId) async {
    final member = await showClubMemberPickerSheet(context, ref, clubId);
    if (member == null || !mounted) return;
    final membershipId = member['membershipId']?.toString() ?? '';
    if (membershipId.isEmpty) return;

    await showExperienceRecognitionSheet(
      context,
      ref,
      membershipId: membershipId,
      memberName: describeTrainingMember(member),
    );
  }

  Future<void> _handleMemberHistory(String clubId) async {
    final member = await showClubMemberPickerSheet(context, ref, clubId);
    if (member == null || !mounted) return;
    final membershipId = member['membershipId']?.toString() ?? '';
    if (membershipId.isEmpty) return;

    await showMemberTransitionHistorySheet(
      context,
      ref,
      membershipId: membershipId,
      memberName: describeTrainingMember(member),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Escucha cambios en el contexto de clubes o cuenta.
    ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      if (next.workspace != null &&
          next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
      final accountChanged =
          previous?.workspace?.accountId != next.workspace?.accountId;
      final clubsChanged =
          previous?.workspace?.clubs.length != next.workspace?.clubs.length;
      if (accountChanged || clubsChanged) {
        ref.read(trainingProvider.notifier).resetContext();
        Future.microtask(_loadPrograms);
      }
    });

    // Escucha errores del módulo de capacitación solo cuando ya hay datos en pantalla.
    ref.listen<TrainingState>(trainingProvider, (previous, next) {
      if (next.programs.isNotEmpty &&
          next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final isAuthenticated = ref.watch(
      authProvider.select((s) => s.isAuthenticated),
    );
    final workspaceState = ref.watch(workspaceProvider);
    final trainingState = ref.watch(trainingProvider);
    final clubs = workspaceState.workspace?.clubs ?? const <WorkspaceClub>[];
    final activeClub = _resolveClub(clubs);
    final canManage = RoleNavigationConfig.canManageTrainings(activeClub);

    return ScaffoldFormat(
      titleAppBar: 'Capacitaciones',
      onRefresh: isAuthenticated ? _loadPrograms : null,
      floatingActionButton: (isAuthenticated && activeClub != null && canManage)
          ? ButtonFormat.fab(
              icon: AppIcon.addTraining,
              label: 'Crear capacitación',
              onPressed: () => _openCreateProgram(activeClub),
            )
          : null,
      children: [
        if (isAuthenticated && activeClub != null) ...[
          if (clubs.length > 1) ...[
            DropdownFormat<String>(
              labelText: 'Club',
              prefixIcon: AppIcon.home,
              value: activeClub.clubId,
              items: [
                for (final club in clubs)
                  DropdownMenuItem(
                    value: club.clubId,
                    child: TextFormat.body(
                      '${club.clubName} · ${club.institutionName}',
                    ),
                  ),
              ],
              onChanged: trainingState.isLoading
                  ? null
                  : (clubId) {
                      if (clubId == null || clubId == activeClub.clubId) return;
                      ref
                          .read(trainingProvider.notifier)
                          .resetContext(clubId: clubId);
                      _loadPrograms(clubId: clubId);
                    },
            ),
            AppSpacing.heightMedium,
          ] else ...[
            ContainerFormat(
              children: [
                Row(
                  children: [
                    const IconFormat(icon: AppIcon.club),
                    AppSpacing.widthSmall,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormat.subtitle(activeClub.clubName),
                          TextFormat.bodySecondary(activeClub.institutionName),
                        ],
                      ),
                    ),
                  ],
                ),
                if (canManage) ...[
                  AppSpacing.heightMedium,
                  if (AppBreakpoint.isTablet(context))
                    Row(
                      children: [
                        Expanded(
                          child: ButtonFormat.secondary(
                            label: 'Acreditar experiencia',
                            icon: AppIcon.accredit,
                            isLoading: trainingState.isLoading,
                            onPressed: () =>
                                _handleExperienceRecognition(activeClub.clubId),
                          ),
                        ),
                        AppSpacing.widthSmall,
                        Expanded(
                          child: ButtonFormat.secondary(
                            label: 'Historial de condición',
                            icon: AppIcon.history,
                            isLoading: trainingState.isLoading,
                            onPressed: () =>
                                _handleMemberHistory(activeClub.clubId),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    ButtonFormat.secondary(
                      label: 'Acreditar experiencia',
                      icon: AppIcon.accredit,
                      isLoading: trainingState.isLoading,
                      onPressed: () =>
                          _handleExperienceRecognition(activeClub.clubId),
                    ),
                    AppSpacing.heightSmall,
                    ButtonFormat.secondary(
                      label: 'Historial de condición',
                      icon: AppIcon.history,
                      isLoading: trainingState.isLoading,
                      onPressed: () => _handleMemberHistory(activeClub.clubId),
                    ),
                  ],
                ],
              ],
            ),
            AppSpacing.heightMedium,
          ],
        ],
        TextFormat.subtitle('Programas de capacitación'),
        AppSpacing.heightMedium,
        if (!isAuthenticated)
          TextFormat.bodySecondary(
            'Inicia sesión para consultar los programas de capacitación.',
          )
        else if (workspaceState.workspace == null)
          if (workspaceState.isLoading)
            const _ProgramsSkeleton()
          else
            ErrorHttpFormat(
              message: workspaceState.errorMessage ?? 'Clubes no disponibles.',
              onRetry: _loadPrograms,
            )
        else if (activeClub == null)
          TextFormat.bodySecondary('No perteneces a ningún club.')
        else ...[
          if (trainingState.isLoading) ...[
            Row(
              children: [
                const CircularLoading(),
                AppSpacing.widthSmall,
                Expanded(
                  child: TextFormat.bodySecondary('Procesando capacitación...'),
                ),
              ],
            ),
            AppSpacing.heightSmall,
          ],
          if (_isFetchingPrograms && trainingState.programs.isEmpty)
            const _ProgramsSkeleton()
          else if (!trainingState.isLoading &&
              trainingState.errorMessage != null &&
              trainingState.programs.isEmpty)
            ErrorHttpFormat(
              message: trainingState.errorMessage!,
              onRetry: _loadPrograms,
            )
          else
            ListViewFormat(
              itemCount: trainingState.programs.length,
              emptyMessage: 'No hay programas de capacitación registrados.',
              itemBuilder: (context, index) {
                final program = trainingState.programs[index];
                final status = program['status']?.toString() ?? '';
                return ContainerListTile(
                  icon: AppIcon.trainings,
                  title: program['name']?.toString() ?? 'Programa',
                  footerText: program['code']?.toString(),
                  status: StateFormat(
                    status: status,
                    label: GlobalLabels.translate(status),
                    primaryStatus: 'ACTIVE',
                    secondaryStatus: 'CLOSED',
                    tertiaryStatus: 'ARCHIVED',
                  ),
                  showTrailing: true,
                  onPressed: () => _handleProgramTap(activeClub, program),
                );
              },
            ),
        ],
      ],
    );
  }
}

class _ProgramsSkeleton extends StatelessWidget {
  const _ProgramsSkeleton();

  @override
  Widget build(BuildContext context) {
    const item = ContainerListTile(
      icon: AppIcon.trainings,
      title: 'Cargando programa',
      showTrailing: false,
    );
    return ListViewFormat(
      isLoading: true,
      itemCount: 0,
      skeletonItem: item,
      itemBuilder: (_, _) => item,
    );
  }
}
