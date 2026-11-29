import 'package:colportando/features/trainings/domain/entities/training_progress.dart';
import 'package:colportando/features/trainings/presentation/riverpod/training_di.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'training_riverpod.freezed.dart';

// Estado inmutable de capacitación.
@freezed
abstract class TrainingState with _$TrainingState {
  const factory TrainingState({
    @Default(false) bool isLoading,
    String? errorMessage,
    String? selectedClubId,
    @Default([]) List<Map<String, dynamic>> programs,
    @Default({}) Map<String, List<Map<String, dynamic>>> sessionsByVersion,
    @Default({}) Map<String, String> selectedSessionIdByVersion,
    @Default({}) Map<String, String> enrollmentsByKey,
    @Default({}) Map<String, Set<String>> attendedBySession,
    @Default({}) Map<String, Set<String>> pendingAttendanceBySession,
    @Default({}) Map<String, Map<String, dynamic>> criteriaByVersion,
    TrainingProgress? progress,
    Map<String, dynamic>? transitionHistory,
  }) = _TrainingState;
}

// Notificador que gestiona el estado y las acciones del módulo de capacitación.
class TrainingNotifier extends Notifier<TrainingState> {
  @override
  TrainingState build() => const TrainingState();

  // Actualiza el club activo y la lista de programas consultados.
  void setPrograms(String clubId, List<Map<String, dynamic>> programs) {
    state = state.copyWith(selectedClubId: clubId, programs: programs);
  }

  // Cambia la sesión seleccionada en memoria o limpia la selección para crear una nueva.
  void selectSession(String versionId, String? sessionId) {
    final updated = Map<String, String>.from(state.selectedSessionIdByVersion);
    if (sessionId == null) {
      updated.remove(versionId);
    } else {
      updated[versionId] = sessionId;
    }
    state = state.copyWith(selectedSessionIdByVersion: updated);
  }

  // Limpia el último mensaje de error para que no persista al abrir otro modal.
  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }

  // Limpia el estado temporal cuando cambia la cuenta o el club activo.
  void resetContext({String? clubId}) {
    state = TrainingState(selectedClubId: clubId);
  }

  // Crea un programa formativo y su versión inicial para el club.
  Future<Map<String, dynamic>?> createProgram({
    required String clubId,
    required String code,
    required String name,
    required String versionLabel,
    String? startsOn,
    String? endsOn,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(createTrainingProgramUsecaseProvider)(
      clubId: clubId,
      code: code,
      name: name,
      versionLabel: versionLabel,
      startsOn: startsOn,
      endsOn: endsOn,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Crea una sesión de capacitación con horario definido y la selecciona en estado.
  Future<Map<String, dynamic>?> createSession({
    required String versionId,
    required String title,
    required String startsAt,
    required String endsAt,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(createTrainingSessionUsecaseProvider)(
      versionId: versionId,
      title: title,
      startsAt: startsAt,
      endsAt: endsAt,
    );

    final session = result.data;
    final sessionId = session?['sessionId'];
    if (result.isSuccess &&
        session != null &&
        sessionId is String &&
        sessionId.isNotEmpty) {
      final sessions = Map<String, List<Map<String, dynamic>>>.from(
        state.sessionsByVersion,
      );
      final currentList = List<Map<String, dynamic>>.from(
        sessions[versionId] ?? const [],
      )..add(session);
      sessions[versionId] = currentList;

      final selected = Map<String, String>.from(
        state.selectedSessionIdByVersion,
      )..[versionId] = sessionId;

      state = state.copyWith(
        isLoading: false,
        sessionsByVersion: sessions,
        selectedSessionIdByVersion: selected,
      );
      return session;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Inscribe una membresía en una versión de programa y guarda su identificador.
  Future<Map<String, dynamic>?> createEnrollment({
    required String versionId,
    required String membershipId,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(createTrainingEnrollmentUsecaseProvider)(
      versionId: versionId,
      membershipId: membershipId,
    );

    final enrollmentId = result.data?['enrollmentId'];
    if (result.isSuccess &&
        enrollmentId is String &&
        enrollmentId.isNotEmpty) {
      final enrollments = Map<String, String>.from(state.enrollmentsByKey)
        ..['$versionId|$membershipId'] = enrollmentId;
      state = state.copyWith(isLoading: false, enrollmentsByKey: enrollments);
      return result.data;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Cierra o cancela una sesión de capacitación y actualiza la caché local.
  Future<Map<String, dynamic>?> changeSessionStatus({
    required String versionId,
    required String sessionId,
    required String status,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(changeTrainingSessionStatusUsecaseProvider)(
      sessionId: sessionId,
      status: status,
    );

    if (result.isSuccess && result.data != null) {
      final sessions = Map<String, List<Map<String, dynamic>>>.from(
        state.sessionsByVersion,
      );
      final list = (sessions[versionId] ?? const []).map((item) {
        return item['sessionId'] == sessionId ? result.data! : item;
      }).toList();
      sessions[versionId] = list;
      state = state.copyWith(isLoading: false, sessionsByVersion: sessions);
      return result.data;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Registra o rectifica asistencia de un aspirante a una sesión.
  Future<Map<String, dynamic>?> recordAttendance({
    required String sessionId,
    required String membershipId,
    required String enrollmentId,
    required String attendanceStatus,
    String? notes,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(recordTrainingAttendanceUsecaseProvider)(
      sessionId: sessionId,
      enrollmentId: enrollmentId,
      attendanceStatus: attendanceStatus,
      notes: notes,
    );

    final attended = Map<String, Set<String>>.from(state.attendedBySession);
    final pending = Map<String, Set<String>>.from(
      state.pendingAttendanceBySession,
    );

    if (result.isSuccess && result.data != null) {
      attended[sessionId] = {...(attended[sessionId] ?? const {}), membershipId};
      pending[sessionId] = {...(pending[sessionId] ?? const {})}
        ..remove(membershipId);
      state = state.copyWith(
        isLoading: false,
        attendedBySession: attended,
        pendingAttendanceBySession: pending,
      );
      return result.data;
    }

    pending[sessionId] = {...(pending[sessionId] ?? const {}), membershipId};
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.error,
      pendingAttendanceBySession: pending,
    );
    return null;
  }

  // Consulta el progreso factual de asistencia del aspirante.
  Future<TrainingProgress?> getProgress({required String enrollmentId}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(getTrainingProgressUsecaseProvider)(
      enrollmentId: enrollmentId,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
      progress: result.data,
    );
    return result.data;
  }

  // Configura los criterios oficiales requeridos para graduar en la versión.
  Future<Map<String, dynamic>?> configurePromotionCriteria({
    required String versionId,
    required Map<String, dynamic> criteria,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(configurePromotionCriteriaUsecaseProvider)(
      versionId: versionId,
      criteria: criteria,
    );

    if (result.isSuccess && result.data != null) {
      final criteriaMap = Map<String, Map<String, dynamic>>.from(
        state.criteriaByVersion,
      )..[versionId] = criteria;
      state = state.copyWith(isLoading: false, criteriaByVersion: criteriaMap);
      return result.data;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Aprueba o rechaza explícitamente la promoción del aspirante.
  Future<Map<String, dynamic>?> decidePromotion({
    required String enrollmentId,
    required String outcome,
    required String reason,
    List<Map<String, dynamic>>? evidence,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(decideTrainingPromotionUsecaseProvider)(
      enrollmentId: enrollmentId,
      outcome: outcome,
      reason: reason,
      evidence: evidence,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Valida y acredita experiencia previa de un aspirante.
  Future<Map<String, dynamic>?> decideExperienceRecognition({
    required String membershipId,
    required String outcome,
    required String reason,
    required String experienceSummary,
    required List<Map<String, dynamic>> evidence,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(decideExperienceRecognitionUsecaseProvider)(
      membershipId: membershipId,
      outcome: outcome,
      reason: reason,
      experienceSummary: experienceSummary,
      evidence: evidence,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
    );
    return result.data;
  }

  // Consulta el historial auditable de condiciones y transiciones del aspirante.
  Future<Map<String, dynamic>?> getMemberTransitionHistory({
    required String membershipId,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await ref.read(getMemberTransitionHistoryUsecaseProvider)(
      membershipId: membershipId,
    );
    state = state.copyWith(
      isLoading: false,
      errorMessage: result.isFailure ? result.error : null,
      transitionHistory: result.data,
    );
    return result.data;
  }
}

// Proveedor global para el módulo de capacitación.
final trainingProvider = NotifierProvider<TrainingNotifier, TrainingState>(() {
  return TrainingNotifier();
});
