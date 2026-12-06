import 'package:colportando/core/error/result.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_di.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'workspace_riverpod.freezed.dart';

// Estado inmutable de workspace.
@freezed
abstract class WorkspaceState with _$WorkspaceState {
  const factory WorkspaceState({
    @Default(false) bool isLoading,
    String? errorMessage,
    Workspace? workspace,
  }) = _WorkspaceState;
}

// Notificador que gestiona el estado y las acciones de workspace.
class WorkspaceNotifier extends Notifier<WorkspaceState> {
  @override
  WorkspaceState build() {
    if (ref.watch(authProvider.select((s) => s.isAuthenticated))) {
      Future.microtask(getContext);
    }
    return const WorkspaceState();
  }

  bool get _hasActiveSession => ref.read(authProvider).isAuthenticated;

  Future<T?> _run<T>(Future<Result<T>> Function() action) async {
    if (!_hasActiveSession) return null;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await action();
    if (!_hasActiveSession) return null;
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Consulta el contexto de clubes, membresías y roles del usuario autenticado.
  Future<void> getContext() async {
    if (!_hasActiveSession) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(getWorkspaceContextUsecaseProvider)();
    if (!_hasActiveSession) return;

    if (result.isSuccess) {
      state = state.copyWith(isLoading: false, workspace: result.data);
    } else {
      state = state.copyWith(isLoading: false, errorMessage: result.error);
    }
  }

  // Lista las membresías registradas en un club.
  Future<Map<String, dynamic>?> listClubMemberships({
    required String clubId,
  }) => _run(
    () => ref.read(listClubMembershipsUsecaseProvider)(clubId: clubId),
  );

  // Lista las campañas visibles en el club seleccionado.
  Future<Map<String, dynamic>?> listClubCampaigns({
    required String clubId,
  }) => _run(
    () => ref.read(listClubCampaignsUsecaseProvider)(clubId: clubId),
  );

  // Lista los grupos visibles dentro de una campaña específica.
  Future<Map<String, dynamic>?> listCampaignGroups({
    required String campaignId,
  }) => _run(
    () => ref.read(listCampaignGroupsUsecaseProvider)(campaignId: campaignId),
  );

  // Lista los programas de capacitación visibles en el club.
  Future<Map<String, dynamic>?> listClubTrainingPrograms({
    required String clubId,
  }) => _run(
    () => ref.read(listClubTrainingProgramsUsecaseProvider)(clubId: clubId),
  );

  // Lista los roles fijos asignables dentro de un club.
  Future<List<dynamic>?> listClubRoles({required String clubId}) =>
      _run(() => ref.read(listClubRolesUsecaseProvider)(clubId: clubId));

  // Asigna un rol fijo del sistema en el ámbito del club.
  Future<Map<String, dynamic>?> assignClubRole({
    required String clubId,
    required String accountId,
    required String roleCode,
    String? reason,
  }) => _run(
    () => ref.read(assignClubRoleUsecaseProvider)(
      clubId: clubId,
      accountId: accountId,
      roleCode: roleCode,
      reason: reason,
    ),
  );

  // Revoca una asignación de rol sin eliminar el historial.
  Future<Map<String, dynamic>?> revokeAccessAssignment({
    required String accessAssignmentId,
    required String reason,
  }) => _run(
    () => ref.read(revokeAccessAssignmentUsecaseProvider)(
      accessAssignmentId: accessAssignmentId,
      reason: reason,
    ),
  );
}

// Proveedor global que consume la interfaz de usuario.
final workspaceProvider = NotifierProvider<WorkspaceNotifier, WorkspaceState>(
  () {
    return WorkspaceNotifier();
  },
);
