import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/circular_loading.dart';
import 'package:colportando/core/widgets/container_format.dart';
import 'package:colportando/core/widgets/container_list_tile_format.dart';
import 'package:colportando/core/widgets/date_picker_format.dart';
import 'package:colportando/core/widgets/dialog_format.dart';
import 'package:colportando/core/widgets/dropdown_format.dart';
import 'package:colportando/core/widgets/icon_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/list_view_format.dart';
import 'package:colportando/core/widgets/menu_button_format.dart';
import 'package:colportando/core/widgets/qr_generator_format.dart';
import 'package:colportando/core/widgets/qr_scanner_format.dart';
import 'package:colportando/core/widgets/scaffold_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/trainings/domain/entities/training_progress.dart';
import 'package:colportando/features/trainings/presentation/riverpod/training_riverpod.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'trainings_forms.dart';
part '../widgets/trainings_sheets.dart';

// Campos de una evidencia del formulario de decisión de promoción.
typedef _DecisionEvidence = ({
  TextEditingController code,
  TextEditingController reference,
  TextEditingController description,
});

// Aviso de las acciones por membresía: contexto cuenta|club, texto, acción y miembro del historial.
typedef _MemberNotice = ({
  String key,
  String message,
  String action,
  Map<String, dynamic>? member,
});

// Pantalla de capacitaciones: lista, crea programas y toma asistencia del club seleccionado.
class TrainingsScreen extends ConsumerStatefulWidget {
  const TrainingsScreen({super.key});

  @override
  ConsumerState<TrainingsScreen> createState() => _TrainingsScreenState();
}

class _TrainingsScreenState extends ConsumerState<TrainingsScreen> {
  // Elemento de esqueleto mientras se consulta el contexto o los programas.
  static const _skeletonItem = ContainerListTile(
    icon: AppIcon.capacitaciones,
    title: "Programa de capacitación",
    subtitle: "Código · Estado",
  );

  // Consecuencia de un envío cuyo resultado no quedó confirmado.
  static const _unconfirmedNotice =
      "La decisión anterior pudo haberse registrado. Volver a confirmar enviará una nueva solicitud.";

  String? _selectedClubId;
  // Identificador incremental; solo la consulta vigente puede actualizar la lista.
  int _requestId = 0;
  bool _isFetching = false;
  bool _hasFailed = false;
  Map<String, dynamic>? _programsPage;
  // Cuenta y club a los que pertenece la página cargada.
  String? _loadedAccountId;
  String? _loadedClubId;
  // Formulario en línea para crear un programa en el club seleccionado.
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _versionController = TextEditingController();
  final _startsOnController = TextEditingController();
  final _endsOnController = TextEditingController();
  bool _isFormOpen = false;
  // Cuenta y club de la creación en curso; null si no hay envío vigente.
  String? _createKey;
  // Evita abrir varios modales de detalle o QR por pulsaciones repetidas.
  bool _isModalOpen = false;
  // Pase de lista abierto y su clave cuenta|club|programa|versión.
  Map<String, dynamic>? _attendanceProgram;
  String? _attendanceFlowKey;
  // Clave del flujo que tiene una operación en curso; null si no hay ninguna.
  String? _attendanceBusy;
  // Aviso del último resultado no confirmado del pase de lista.
  String? _attendanceNotice;
  // Asistencias no confirmadas con inscripción confirmada, por sessionId|membershipId y en orden de intento.
  final Set<String> _pendingAttendance = {};
  // Participante cuya consulta de progreso falló; permite reintentar solo el GET.
  String? _progressRetryMembershipId;
  final _sessionTitleController = TextEditingController();
  final _sessionStartsController = TextEditingController();
  final _sessionEndsController = TextEditingController();
  // Referencias confirmadas durante este uso de la pantalla; no sustituyen consultas al servidor.
  // Sesiones conocidas por flujo (cuenta|club|programa|versión), en orden de creación: sessionId → sesión.
  final Map<String, Map<String, Map<String, dynamic>>> _sessions = {};
  // Sesión seleccionada por flujo; sin entrada se muestra el formulario de nueva sesión.
  final Map<String, String> _selectedSessions = {};
  // Inscripciones por flujo|membershipId; se reutilizan en todas las sesiones de la versión.
  final Map<String, String> _enrollments = {};
  // Asistencias confirmadas por sessionId|membershipId.
  final Set<String> _attended = {};
  // Criterios de promoción: borrador del intento abierto; cada apertura parte de _savedCriteria.
  final _minimumSessionsController = TextEditingController();
  final _minimumRateController = TextEditingController();
  final _evidenceCodesController = TextEditingController();
  // Clave cuenta|club|versión del guardado de criterios en curso; null si no hay ninguno.
  String? _criteriaBusy;
  // Últimos criterios confirmados por el servidor durante este uso de la pantalla, por cuenta|club|versión.
  final Map<String, Map<String, dynamic>> _savedCriteria = {};
  // Nombres de la lista de membresías por flujo|membershipId; solo se muestran como contexto.
  final Map<String, String> _memberNames = {};
  // Borrador de la decisión de promoción y la inscripción a la que pertenece (flujo|enrollmentId).
  String? _decisionDraftKey;
  String? _decisionOutcome;
  final _decisionReasonController = TextEditingController();
  final List<_DecisionEvidence> _decisionEvidence = [];
  // Aviso del último envío de la decisión sin respuesta confirmada.
  String? _decisionNotice;
  // Inscripción cuya decisión se está enviando; null si no hay envío.
  String? _decisionBusy;
  // Operación por membresía en curso (cuenta|club|…) y su texto de carga; null si no hay ninguna.
  String? _memberBusy;
  String? _memberBusyLabel;
  // Último aviso de las acciones por membresía; solo se muestra para su cuenta y club.
  _MemberNotice? _memberNotice;
  // Borrador del reconocimiento de experiencia previa y su membresía (cuenta|club|membershipId).
  String? _recognitionDraftKey;
  String? _recognitionOutcome;
  final _recognitionSummaryController = TextEditingController();
  final _recognitionReasonController = TextEditingController();
  final List<_DecisionEvidence> _recognitionEvidence = [];
  // Aviso del último envío del reconocimiento sin respuesta confirmada.
  String? _recognitionNotice;

  @override
  void initState() {
    super.initState();
    _isFetching = _contextKey(ref.read(workspaceProvider).workspace) != null;
    Future.microtask(_loadPrograms);
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _versionController.dispose();
    _startsOnController.dispose();
    _endsOnController.dispose();
    _sessionTitleController.dispose();
    _sessionStartsController.dispose();
    _sessionEndsController.dispose();
    _minimumSessionsController.dispose();
    _minimumRateController.dispose();
    _evidenceCodesController.dispose();
    _decisionReasonController.dispose();
    _recognitionSummaryController.dispose();
    _recognitionReasonController.dispose();
    for (final entry in [..._decisionEvidence, ..._recognitionEvidence]) {
      entry.code.dispose();
      entry.reference.dispose();
      entry.description.dispose();
    }
    super.dispose();
  }

  // Devuelve el club elegido o, si ya no está disponible, el primero del contexto.
  String? _activeClubId(List<WorkspaceClub>? clubs) {
    if (clubs == null || clubs.isEmpty) return null;
    final isAvailable = clubs.any((club) => club.clubId == _selectedClubId);
    return isAvailable ? _selectedClubId : clubs.first.clubId;
  }

  // Clave de cuenta y club activo que determina qué resultados son válidos.
  String? _contextKey(Workspace? workspace) {
    final clubId = _activeClubId(workspace?.clubs);
    if (workspace == null || clubId == null) return null;
    return '${workspace.accountId}|$clubId';
  }

  // Clave vigente solo si la cuenta de Workspace es la del usuario autenticado.
  String? _sessionContextKey() {
    final auth = ref.read(authProvider);
    final workspace = ref.read(workspaceProvider).workspace;
    final isSameAccount =
        auth.isAuthenticated && auth.user?.accountId == workspace?.accountId;
    return isSameAccount ? _contextKey(workspace) : null;
  }

  // Club activo solo si la sesión, la cuenta y el club siguen siendo los de la clave.
  WorkspaceClub? _currentClub(String key) {
    if (!mounted || _sessionContextKey() != key) return null;
    final clubs = ref.read(workspaceProvider).workspace!.clubs;
    final clubId = _activeClubId(clubs);
    return clubs.firstWhere((club) => club.clubId == clubId);
  }

  // Identificador de la membresía del club; null si no existe o no es utilizable.
  String? _membershipId(WorkspaceClub club) {
    final membershipId = club.membership?['membershipId'];
    return membershipId is String && membershipId.trim().isNotEmpty
        ? membershipId
        : null;
  }

  // Versión activa real del programa; null si no existe.
  String? _versionId(Map<String, dynamic> program) {
    final versionId = program['activeVersionId'];
    return versionId is String && versionId.isNotEmpty ? versionId : null;
  }

  // Clave del pase de lista: sesión de Auth y Workspace vigente, club, programa y versión.
  String? _currentFlowKey(Map<String, dynamic> program) {
    final key = _sessionContextKey();
    if (key == null) return null;
    return '$key|${program['programId']}|${_versionId(program)}';
  }

  // Indica si el pase de lista abierto sigue perteneciendo a la cuenta, club y flujo vigentes.
  bool _isFlowCurrent(String flowKey) =>
      mounted &&
      _attendanceFlowKey == flowKey &&
      _attendanceProgram != null &&
      _currentFlowKey(_attendanceProgram!) == flowKey;

  // Indica si hay alguna operación de Training en curso desde esta pantalla.
  bool _isTrainingBusy() =>
      _attendanceBusy != null ||
      _createKey != null ||
      _criteriaBusy != null ||
      _memberBusy != null ||
      ref.read(trainingProvider).isLoading;

  // Sesión seleccionada del flujo; null si se está creando una nueva.
  Map<String, dynamic>? _selectedSession(String flowKey) =>
      _sessions[flowKey]?[_selectedSessions[flowKey]];

  // sessionId si el flujo está vigente, sin otra operación ni modal, con versión válida y sesión OPEN.
  String? _openSessionId(String flowKey) {
    if (!_isFlowCurrent(flowKey) || _isTrainingBusy() || _isModalOpen) {
      return null;
    }
    if (_versionId(_attendanceProgram!) == null) return null;
    final session = _selectedSession(flowKey);
    final sessionId = session?['sessionId'];
    if (session?['status'] != 'OPEN' || sessionId is! String) return null;
    return sessionId.isEmpty ? null : sessionId;
  }

  // Indica si se puede consultar progreso: flujo vigente, versión válida, sin operación ni modal.
  bool _canQueryProgress(String flowKey) =>
      _isFlowCurrent(flowKey) &&
      !_isTrainingBusy() &&
      !_isModalOpen &&
      _versionId(_attendanceProgram!) != null;

  // Descarta la página cargada e invalida cualquier consulta en curso.
  void _resetPrograms() {
    _requestId++;
    _isFetching = false;
    _hasFailed = false;
    _programsPage = null;
    _loadedAccountId = null;
    _loadedClubId = null;
  }

  // Consulta los programas del club activo con el método existente de Workspace.
  Future<void> _loadPrograms() async {
    if (!mounted) return;
    final workspace = ref.read(workspaceProvider).workspace;
    final clubId = _activeClubId(workspace?.clubs);
    if (workspace == null || clubId == null) {
      setState(() => _isFetching = false);
      return;
    }

    final requestId = ++_requestId;
    setState(() {
      _isFetching = true;
      _hasFailed = false;
    });

    final page = await ref
        .read(workspaceProvider.notifier)
        .listClubTrainingPrograms(clubId: clubId);
    if (!mounted || requestId != _requestId) return;

    setState(() {
      _isFetching = false;
      _hasFailed = page == null;
      if (page != null) {
        _programsPage = page;
        _loadedAccountId = workspace.accountId;
        _loadedClubId = clubId;
      }
    });
  }

  // Limpia lista, formularios y pase de lista ante un cambio de cuenta o club.
  void _restartPrograms({required bool clearSelection}) {
    if (!mounted) return;
    final clubs = ref.read(workspaceProvider).workspace?.clubs ?? const [];
    setState(() {
      final isAvailable = clubs.any((club) => club.clubId == _selectedClubId);
      if (clearSelection || !isAvailable) _selectedClubId = null;
      _resetPrograms();
      _closeForm();
      _createKey = null;
      _criteriaBusy = null;
      _resetAttendance();
      // Las referencias del pase de lista no se conservan para otra cuenta.
      if (clearSelection) {
        _sessions.clear();
        _selectedSessions.clear();
        _enrollments.clear();
        _attended.clear();
        _pendingAttendance.clear();
        _savedCriteria.clear();
        _fillCriteria(null);
        // El borrador de decisión y los nombres conocidos no se conservan para otra cuenta.
        _memberNames.clear();
        _decisionDraftKey = null;
        _decisionNotice = null;
        // Las acciones por membresía tampoco conservan avisos ni borradores de otra cuenta.
        _memberNotice = null;
        _recognitionDraftKey = null;
        _recognitionNotice = null;
      }
    });
    _loadPrograms();
  }

  // Reintenta el contexto de clubes si no existe o, si existe, los programas.
  Future<void> _retry() async {
    if (!mounted) return;
    if (ref.read(workspaceProvider).workspace == null) {
      await ref.read(workspaceProvider.notifier).getContext();
      return;
    }
    await _loadPrograms();
  }

  // Cambia el club seleccionado, descarta la lista anterior y consulta la nueva.
  void _handleClubChanged(String? clubId) {
    final clubs = ref.read(workspaceProvider).workspace?.clubs;
    if (clubId == null ||
        clubId == _activeClubId(clubs) ||
        _attendanceBusy != null ||
        _memberBusy != null) {
      return;
    }
    setState(() {
      _selectedClubId = clubId;
      _resetPrograms();
      _resetAttendance();
    });
    _loadPrograms();
  }

  // Formatea la fecha como YYYY-MM-DD.
  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  // Abre el selector existente y escribe la fecha solo si el formulario sigue abierto.
  Future<void> _selectDate(TextEditingController controller) async {
    final date = await DatePickerFormat(
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    ).show(context);
    if (!mounted || date == null || !_isFormOpen) return;
    controller.text = _formatDate(date);
  }

  // Formatea fecha y hora local como YYYY-MM-DD HH:mm.
  String _formatDateTime(DateTime date) =>
      '${_formatDate(date)} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  // Muestra en hora local un instante recibido del servidor.
  String _formatInstant(Object? value) {
    final date = value is String ? DateTime.tryParse(value) : null;
    return date == null ? "Sin dato" : _formatDateTime(date.toLocal());
  }

  // Abre los selectores de fecha y hora; solo escribe si el mismo formulario de sesión sigue visible.
  Future<void> _selectDateTime(TextEditingController controller) async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || _isModalOpen) return;
    bool isSameForm() =>
        _isFlowCurrent(flowKey) &&
        _selectedSession(flowKey) == null &&
        _attendanceBusy == null;
    _isModalOpen = true;
    try {
      final date = await DatePickerFormat(
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      ).show(context);
      if (date == null || !isSameForm()) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (time == null || !isSameForm()) return;
      controller.text = _formatDateTime(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      );
    } finally {
      _isModalOpen = false;
    }
  }

  // Limpia los campos y oculta el formulario; se invoca dentro de setState.
  void _closeForm() {
    _codeController.clear();
    _nameController.clear();
    _versionController.clear();
    _startsOnController.clear();
    _endsOnController.clear();
    _isFormOpen = false;
  }

  // Cierra el formulario sin enviar peticiones; se ignora durante el envío.
  void _cancelForm() {
    if (_createKey != null) return;
    setState(_closeForm);
  }

  // Crea el programa en el club activo y, si tiene éxito, actualiza el listado.
  Future<void> _handleCreateProgram() async {
    // Bloquea la doble pulsación mientras exista un envío vigente.
    if (_createKey != null ||
        _attendanceBusy != null ||
        ref.read(trainingProvider).isLoading) {
      return;
    }
    final contextKey = _sessionContextKey();
    final clubId = _activeClubId(ref.read(workspaceProvider).workspace?.clubs);
    if (contextKey == null || clubId == null) {
      SnackBarFormat().show(
        context,
        "Necesitas una sesión activa y un club disponible para crear la capacitación.",
        isError: true,
      );
      return;
    }

    final startsOn = _startsOnController.text.trim();
    final endsOn = _endsOnController.text.trim();
    _createKey = contextKey;
    final program = await ref
        .read(trainingProvider.notifier)
        .createProgram(
          clubId: clubId,
          code: _codeController.text.trim(),
          name: _nameController.text.trim(),
          versionLabel: _versionController.text.trim(),
          startsOn: startsOn.isEmpty ? null : startsOn,
          endsOn: endsOn.isEmpty ? null : endsOn,
        );
    if (!mounted) return;
    // Solo aplica el resultado si sigue siendo la misma sesión, cuenta y club.
    final isCurrent =
        _createKey == contextKey && _sessionContextKey() == contextKey;
    _createKey = null;
    // Si falla, ref.listen muestra el error y el formulario conserva los datos.
    if (!isCurrent || program == null) return;

    SnackBarFormat().show(context, "Capacitación creada.");
    setState(_closeForm);
    final refresh = _loadPrograms();
    final refreshId = _requestId;
    await refresh;
    if (!mounted || refreshId != _requestId || !_hasFailed) return;
    SnackBarFormat().show(
      context,
      "La capacitación se creó, pero no se pudo actualizar el listado.",
      isError: true,
    );
  }

  // Abre el detalle de la capacitación y, si se solicita, el QR de la membresía.
  Future<void> _openProgram(Map<String, dynamic> program) async {
    if (_isModalOpen) return;
    final key = _sessionContextKey();
    // La capacitación debe pertenecer a la cuenta y al club vigentes.
    if (key == null || key != '$_loadedAccountId|$_loadedClubId') return;
    _isModalOpen = true;
    String? action;
    try {
      action = await BottomSheetFormat(
        // El título va dentro del contenido validado para ocultarlo si cambia el contexto.
        title: null,
        children: [_buildProgramDetail(key, program)],
      ).show<String>(context);
    } finally {
      _isModalOpen = false;
    }
    // La decisión se toma tras cerrar la hoja y liberar el bloqueo de modales.
    if (!mounted || _currentClub(key) == null) return;
    if (action == 'attendance') {
      // Abre el panel en esta pantalla; no crea sesiones ni registra asistencia.
      _openAttendance(program);
      return;
    }
    if (action == 'criteria') {
      // La configuración pertenece a la versión activa y no depende del pase de lista.
      await _openCriteria(key, program);
      return;
    }
    if (action != 'qr' || _isModalOpen) return;

    _isModalOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => _buildQrDialog(key),
      );
    } finally {
      _isModalOpen = false;
    }
  }

  // Oculta el pase de lista y limpia su formulario; conserva sesiones, inscripciones, asistencias y pendientes.
  void _resetAttendance() {
    _attendanceProgram = null;
    _attendanceFlowKey = null;
    _attendanceNotice = null;
    _progressRetryMembershipId = null;
    _sessionTitleController.clear();
    _sessionStartsController.clear();
    _sessionEndsController.clear();
  }

  // Abre el pase de lista de la capacitación en esta pantalla.
  void _openAttendance(Map<String, dynamic> program) {
    if (!mounted || _isTrainingBusy() || _isModalOpen) return;
    final flowKey = _currentFlowKey(program);
    if (flowKey == null) return;
    setState(() {
      _closeForm();
      _resetAttendance();
      _attendanceProgram = program;
      _attendanceFlowKey = flowKey;
    });
  }

  // Cierra el pase de lista sin enviar peticiones; las referencias se conservan.
  void _cancelAttendance() {
    if (_attendanceBusy != null || _isModalOpen) return;
    setState(_resetAttendance);
  }

  // Cambia la sesión mostrada entre las conocidas; no envía peticiones.
  void _handleSessionChanged(String? sessionId) {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || sessionId == null || !_isFlowCurrent(flowKey)) {
      return;
    }
    if (_isTrainingBusy() || _isModalOpen) return;
    if (_sessions[flowKey]?[sessionId] == null) return;
    setState(() {
      _selectedSessions[flowKey] = sessionId;
      _attendanceNotice = null;
    });
  }

  // Muestra el formulario de nueva sesión; las sesiones conocidas se conservan.
  void _startNewSession() {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || !_isFlowCurrent(flowKey)) return;
    if (_isTrainingBusy() || _isModalOpen) return;
    setState(() {
      _selectedSessions.remove(flowKey);
      _attendanceNotice = null;
    });
  }

  // Libera el bloqueo solo si lo tomó la operación de este flujo.
  void _endAttendanceOperation(String flowKey) {
    if (_attendanceBusy != flowKey) return;
    if (mounted) {
      setState(() => _attendanceBusy = null);
    } else {
      _attendanceBusy = null;
    }
  }

  // Inicia explícitamente una sesión nueva para la versión activa del programa.
  Future<void> _handleCreateSession() async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || !_isFlowCurrent(flowKey)) return;
    if (_isTrainingBusy() ||
        _isModalOpen ||
        _selectedSession(flowKey) != null) {
      return;
    }
    final versionId = _versionId(_attendanceProgram!);
    final startsAt = GlobalValidator.parseLocalDateTime(
      _sessionStartsController.text,
    );
    final endsAt = GlobalValidator.parseLocalDateTime(
      _sessionEndsController.text,
    );
    if (versionId == null || startsAt == null || endsAt == null) return;

    setState(() {
      _attendanceBusy = flowKey;
      _attendanceNotice = null;
    });
    try {
      // La hora local se convierte a UTC conservando el instante elegido.
      final session = await ref
          .read(trainingProvider.notifier)
          .createSession(
            versionId: versionId,
            title: _sessionTitleController.text.trim(),
            startsAt: startsAt.toUtc().toIso8601String(),
            endsAt: endsAt.toUtc().toIso8601String(),
          );
      if (!_isFlowCurrent(flowKey)) return;
      final sessionId = session?['sessionId'];
      // Si falla, ref.listen muestra el error y el formulario conserva los datos.
      if (session == null || sessionId is! String || sessionId.isEmpty) {
        setState(
          () => _attendanceNotice =
              "No se pudo confirmar la creación de la sesión. Si llegó a crearse, la app no puede recuperarla.",
        );
        return;
      }
      setState(() {
        // Se añade sin sobrescribir las anteriores y se selecciona solo tras confirmarse.
        _sessions.putIfAbsent(flowKey, () => {})[sessionId] = session;
        _selectedSessions[flowKey] = sessionId;
        _sessionTitleController.clear();
        _sessionStartsController.clear();
        _sessionEndsController.clear();
      });
      SnackBarFormat().show(context, "Sesión iniciada.");
    } finally {
      _endAttendanceOperation(flowKey);
    }
  }

  // Registra PRESENT con una inscripción confirmada; se invoca con el bloqueo ya tomado.
  Future<void> _recordPresence({
    required String flowKey,
    required String sessionId,
    required String membershipId,
    required String enrollmentId,
  }) async {
    final attendance = await ref
        .read(trainingProvider.notifier)
        .recordAttendance(
          sessionId: sessionId,
          enrollmentId: enrollmentId,
          attendanceStatus: 'PRESENT',
        );
    if (!_isFlowCurrent(flowKey)) return;
    if (attendance == null) {
      // La inscripción se conserva para reintentar solo la asistencia en esta misma sesión.
      setState(() => _pendingAttendance.add('$sessionId|$membershipId'));
      return;
    }
    setState(() {
      _attended.add('$sessionId|$membershipId');
      _pendingAttendance.remove('$sessionId|$membershipId');
    });
    SnackBarFormat().show(context, "Asistencia registrada.");
  }

  // Recorrido único: reutiliza la inscripción confirmada de la versión o inscribe, y registra PRESENT.
  Future<void> _registerAttendance(String flowKey, String membershipId) async {
    final sessionId = _openSessionId(flowKey);
    if (sessionId == null) return;
    final versionId = _versionId(_attendanceProgram!)!;
    if (_attended.contains('$sessionId|$membershipId')) {
      SnackBarFormat().show(
        context,
        "La asistencia de este participante ya se registró en esta sesión.",
      );
      return;
    }
    final enrollmentKey = '$flowKey|$membershipId';

    setState(() {
      _attendanceBusy = flowKey;
      _attendanceNotice = null;
    });
    try {
      var enrollmentId = _enrollments[enrollmentKey];
      if (enrollmentId == null) {
        final enrollment = await ref
            .read(trainingProvider.notifier)
            .createEnrollment(versionId: versionId, membershipId: membershipId);
        if (!_isFlowCurrent(flowKey)) return;
        final createdId = enrollment?['enrollmentId'];
        // Sin enrollmentId confirmado (incluido un 409) el recorrido se detiene.
        if (createdId is! String || createdId.isEmpty) {
          setState(
            () => _attendanceNotice =
                "No se pudo confirmar la inscripción. No se registró la asistencia.",
          );
          return;
        }
        enrollmentId = createdId;
        setState(() => _enrollments[enrollmentKey] = createdId);
      }
      await _recordPresence(
        flowKey: flowKey,
        sessionId: sessionId,
        membershipId: membershipId,
        enrollmentId: enrollmentId,
      );
    } finally {
      _endAttendanceOperation(flowKey);
    }
  }

  // Reintenta solo la asistencia pendiente más antigua de la sesión seleccionada, que debe seguir OPEN.
  Future<void> _handleRetryAttendance() async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null) return;
    final sessionId = _openSessionId(flowKey);
    if (sessionId == null) return;
    final membershipId = _pendingAttendance
        .where((key) => key.startsWith('$sessionId|'))
        .map((key) => key.substring(sessionId.length + 1))
        .firstOrNull;
    if (membershipId == null) return;
    final enrollmentId = _enrollments['$flowKey|$membershipId'];
    if (enrollmentId == null) return;

    setState(() {
      _attendanceBusy = flowKey;
      _attendanceNotice = null;
    });
    try {
      await _recordPresence(
        flowKey: flowKey,
        sessionId: sessionId,
        membershipId: membershipId,
        enrollmentId: enrollmentId,
      );
    } finally {
      _endAttendanceOperation(flowKey);
    }
  }

  // Identifica al participante con el escáner existente; solo devuelve el membershipId.
  Future<String?> _scanMembershipId(String flowKey) async {
    _isModalOpen = true;
    String? code;
    try {
      code = await const QrScannerFormat(
        title: "Escanear QR",
        label: "Apunta al QR de membresía del participante",
      ).show(context);
    } finally {
      _isModalOpen = false;
    }
    // Cancelar el escáner no envía peticiones.
    if (code == null || !_isFlowCurrent(flowKey)) return null;
    final membershipId = code.trim();
    if (GlobalValidator.validateUuid(membershipId) != null) {
      SnackBarFormat().show(
        context,
        "El QR no corresponde a una membresía válida.",
        isError: true,
      );
      return null;
    }
    return membershipId;
  }

  // Identifica al participante en la lista de membresías del club; solo devuelve el membershipId.
  Future<String?> _pickMembershipId(String flowKey) async {
    final clubId = _activeClubId(ref.read(workspaceProvider).workspace?.clubs);
    if (clubId == null) return null;

    setState(() => _attendanceBusy = flowKey);
    Map<String, dynamic>? page;
    try {
      page = await ref
          .read(workspaceProvider.notifier)
          .listClubMemberships(clubId: clubId);
    } finally {
      _endAttendanceOperation(flowKey);
    }
    // Si falla, el ref.listen existente de Workspace muestra el error.
    if (page == null || !_isFlowCurrent(flowKey) || _isModalOpen) return null;
    final items = (page['items'] as List?) ?? const [];
    final total = (page['total'] as int?) ?? items.length;

    _isModalOpen = true;
    String? membershipId;
    try {
      membershipId = await BottomSheetFormat(
        // El título va dentro del contenido validado para ocultarlo si cambia el contexto.
        title: null,
        children: [_buildMemberPicker(flowKey, items, total)],
      ).show<String>(context);
    } finally {
      _isModalOpen = false;
    }
    if (membershipId == null || !_isFlowCurrent(flowKey)) return null;
    // Conserva el nombre de la lista solo para mostrarlo como contexto.
    final member = items
        .whereType<Map<String, dynamic>>()
        .where((item) => item['membershipId'] == membershipId)
        .firstOrNull;
    final name = member?['displayName'];
    if (name is String && name.trim().isNotEmpty) {
      _memberNames['$flowKey|$membershipId'] = name.trim();
    }
    return membershipId;
  }

  // Lee el QR de membresía y continúa el recorrido único de asistencia.
  Future<void> _handleScanAttendance() async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || _openSessionId(flowKey) == null) return;
    final membershipId = await _scanMembershipId(flowKey);
    if (membershipId == null) return;
    await _registerAttendance(flowKey, membershipId);
  }

  // Selecciona la membresía en la lista y continúa el recorrido único de asistencia.
  Future<void> _handleSelectMember() async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || _openSessionId(flowKey) == null) return;
    final membershipId = await _pickMembershipId(flowKey);
    if (membershipId == null) return;
    await _registerAttendance(flowKey, membershipId);
  }

  // Consulta el progreso del participante identificado; nunca inscribe ni registra asistencia.
  Future<void> _handleProgress() async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null || !_canQueryProgress(flowKey)) return;
    _isModalOpen = true;
    String? source;
    try {
      source = await BottomSheetFormat(
        title: null,
        children: [_buildProgressSource(flowKey)],
      ).show<String>(context);
    } finally {
      _isModalOpen = false;
    }
    if (source == null || !_canQueryProgress(flowKey)) return;
    final membershipId = source == 'scan'
        ? await _scanMembershipId(flowKey)
        : await _pickMembershipId(flowKey);
    if (membershipId == null || !_canQueryProgress(flowKey)) return;

    // Solo se usa la inscripción confirmada de esta cuenta, club, programa y versión.
    final enrollmentId = _enrollments['$flowKey|$membershipId'];
    if (enrollmentId == null) {
      setState(() {
        _progressRetryMembershipId = null;
        _attendanceNotice =
            "La inscripción de este participante no está disponible para consultar su progreso.";
      });
      return;
    }
    await _queryProgress(flowKey, membershipId, enrollmentId);
  }

  // Reintenta únicamente el GET de progreso del último participante consultado.
  Future<void> _handleRetryProgress() async {
    final flowKey = _attendanceFlowKey;
    final membershipId = _progressRetryMembershipId;
    if (flowKey == null || membershipId == null) return;
    if (!_canQueryProgress(flowKey)) return;
    final enrollmentId = _enrollments['$flowKey|$membershipId'];
    if (enrollmentId == null) return;
    await _queryProgress(flowKey, membershipId, enrollmentId);
  }

  // Ejecuta solo el GET de progreso; devuelve true si se obtuvo el progreso de la consulta solicitada.
  Future<bool> _queryProgress(
    String flowKey,
    String membershipId,
    String enrollmentId,
  ) async {
    final programId = _attendanceProgram!['programId'];
    final versionId = _versionId(_attendanceProgram!);
    setState(() {
      _attendanceBusy = flowKey;
      _attendanceNotice = null;
      _progressRetryMembershipId = null;
    });
    TrainingProgress? progress;
    try {
      progress = await ref
          .read(trainingProvider.notifier)
          .getProgress(enrollmentId: enrollmentId);
    } finally {
      _endAttendanceOperation(flowKey);
    }
    // Descarta la respuesta si cambiaron la cuenta, el club, el programa o la versión.
    if (!_isFlowCurrent(flowKey)) return false;
    // Si falla, ref.listen muestra el error (incluido un 403) y se ofrece reintentar solo el GET.
    if (progress == null) {
      setState(() => _progressRetryMembershipId = membershipId);
      return false;
    }
    bool isSameId(String received, Object? requested) =>
        requested is String &&
        received.toLowerCase() == requested.toLowerCase();
    final isRequested =
        isSameId(progress.enrollmentId, enrollmentId) &&
        isSameId(progress.membershipId, membershipId) &&
        isSameId(progress.programId, programId) &&
        isSameId(progress.programVersionId, versionId);
    if (!isRequested) {
      setState(
        () => _attendanceNotice =
            "La respuesta del progreso no corresponde al participante o a la versión consultados.",
      );
      return false;
    }
    if (_isModalOpen) return true;
    _isModalOpen = true;
    String? action;
    try {
      action = await DialogFormat(
        title: "Progreso de capacitación",
        content: _buildProgress(flowKey, progress),
        onPressed: () {},
      ).show<String>(context);
    } finally {
      _isModalOpen = false;
    }
    // El formulario se abre después de cerrar el progreso y liberar el bloqueo de modales.
    if (action == 'decision') {
      await _openDecision(flowKey, membershipId, enrollmentId, progress);
    }
    return true;
  }

  // La decisión sigue perteneciendo a la cuenta, el club, el flujo y la inscripción consultados.
  bool _isDecisionCurrent(
    String flowKey,
    String membershipId,
    String enrollmentId,
  ) =>
      _isFlowCurrent(flowKey) &&
      _enrollments['$flowKey|$membershipId'] == enrollmentId;

  // Nombre de la lista de membresías o aviso de que no está disponible; nunca se inventa.
  String _memberName(String flowKey, String membershipId) =>
      _memberNames['$flowKey|$membershipId'] ??
      "Nombre no disponible en los datos consultados";

  // Compara identificadores sin distinguir mayúsculas; el recibido debe ser texto.
  bool _isSameId(Object? received, String requested) =>
      received is String && received.toLowerCase() == requested.toLowerCase();

  // Añade una evidencia vacía a la lista indicada.
  void _addEvidence(List<_DecisionEvidence> evidence) => evidence.add((
    code: TextEditingController(),
    reference: TextEditingController(),
    description: TextEditingController(),
  ));

  // Libera los campos después del siguiente frame, cuando el formulario ya no los usa.
  void _disposeEvidence(List<_DecisionEvidence> entries) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in entries) {
        entry.code.dispose();
        entry.reference.dispose();
        entry.description.dispose();
      }
    });
  }

  // Quita una evidencia de la lista indicada; siempre queda al menos una.
  void _removeEvidence(
    List<_DecisionEvidence> evidence,
    _DecisionEvidence entry,
  ) {
    if (evidence.length <= 1 || !evidence.remove(entry)) {
      return;
    }
    _disposeEvidence([entry]);
  }

  // Evidencias escritas y ya validadas: recorta espacios y omite las descripciones vacías.
  List<Map<String, dynamic>> _evidenceFromForm(
    List<_DecisionEvidence> evidence,
  ) => evidence.map((entry) {
    final description = entry.description.text.trim();
    return <String, dynamic>{
      'code': entry.code.text.trim(),
      'reference': entry.reference.text.trim(),
      if (description.isNotEmpty) 'description': description,
    };
  }).toList();

  // Empieza un borrador vacío: sin decisión elegida, sin motivo y con una evidencia vacía.
  void _resetDecisionDraft(String draftKey) {
    _disposeEvidence(List.of(_decisionEvidence));
    _decisionEvidence.clear();
    _decisionDraftKey = draftKey;
    _decisionOutcome = null;
    _decisionNotice = null;
    _decisionReasonController.clear();
    _addEvidence(_decisionEvidence);
  }

  // Decisión escrita y ya validada: recorta espacios y omite las descripciones vacías.
  Map<String, dynamic> _decisionFromForm() => {
    'outcome': _decisionOutcome,
    'reason': _decisionReasonController.text.trim(),
    'evidence': _evidenceFromForm(_decisionEvidence),
  };

  // Registra la decisión de la inscripción cuyo progreso se consultó; envía solo tras confirmar el resumen.
  Future<void> _openDecision(
    String flowKey,
    String membershipId,
    String enrollmentId,
    TrainingProgress progress,
  ) async {
    if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) return;
    if (_isTrainingBusy() || _isModalOpen) {
      SnackBarFormat().show(
        context,
        "Espera a que termine la operación en curso.",
      );
      return;
    }
    // Solo se conserva lo escrito si el último envío de esta inscripción quedó sin confirmar.
    final draftKey = '$flowKey|$enrollmentId';
    if (_decisionDraftKey != draftKey || _decisionNotice == null) {
      _resetDecisionDraft(draftKey);
    }
    while (true) {
      final decision = await _askDecision(
        flowKey,
        membershipId,
        enrollmentId,
        progress,
      );
      if (decision == null) return;
      final isDone = await _sendDecision(
        flowKey,
        membershipId,
        enrollmentId,
        progress,
        decision,
      );
      // Sin confirmación el formulario se reabre con lo escrito; no se reenvía solo.
      if (isDone) return;
    }
  }

  // Muestra el formulario y el resumen; devuelve la decisión confirmada o null si se cancela.
  Future<Map<String, dynamic>?> _askDecision(
    String flowKey,
    String membershipId,
    String enrollmentId,
    TrainingProgress progress,
  ) async {
    while (true) {
      if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) return null;
      if (_isTrainingBusy() || _isModalOpen) return null;
      final formKey = GlobalKey<FormState>();
      var isValid = false;
      _isModalOpen = true;
      try {
        await DialogFormat(
          title: "Decisión de promoción",
          formKey: formKey,
          content: _buildDecisionForm(
            flowKey,
            membershipId,
            enrollmentId,
            progress,
            formKey,
          ),
          onPressed: () => isValid = true,
        ).show<void>(context);
      } finally {
        _isModalOpen = false;
      }
      if (!isValid ||
          !_isDecisionCurrent(flowKey, membershipId, enrollmentId)) {
        return null;
      }

      final decision = _decisionFromForm();
      var isConfirmed = false;
      _isModalOpen = true;
      try {
        await DialogFormat(
          title: "Confirmar decisión",
          content: _buildDecisionSummary(
            flowKey,
            membershipId,
            enrollmentId,
            progress,
            decision,
          ),
          onPressed: () => isConfirmed = true,
        ).show<void>(context);
      } finally {
        _isModalOpen = false;
      }
      if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) return null;
      if (isConfirmed) return decision;
      // Cancelar el resumen vuelve al formulario con lo escrito.
    }
  }

  // Envía con el método existente; true si terminó o cambió el contexto, false si debe reabrirse el formulario.
  Future<bool> _sendDecision(
    String flowKey,
    String membershipId,
    String enrollmentId,
    TrainingProgress progress,
    Map<String, dynamic> decision,
  ) async {
    // Comprueba mounted, contexto e inscripción antes de leer ref o usar context.
    if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) return true;
    if (_isTrainingBusy() || _isModalOpen) return true;
    setState(() {
      _attendanceBusy = flowKey;
      _decisionBusy = enrollmentId;
      _attendanceNotice = null;
      _decisionNotice = null;
    });
    Map<String, dynamic>? result;
    try {
      result = await ref
          .read(trainingProvider.notifier)
          .decidePromotion(
            enrollmentId: enrollmentId,
            outcome: decision['outcome'] as String,
            reason: decision['reason'] as String,
            evidence: decision['evidence'] as List<Map<String, dynamic>>,
          );
    } finally {
      if (mounted) {
        setState(() => _decisionBusy = null);
      } else {
        _decisionBusy = null;
      }
      _endAttendanceOperation(flowKey);
    }
    // Descarta la respuesta si cambiaron la cuenta, el club, el flujo o la inscripción.
    if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) return true;
    // Si falla, ref.listen muestra el error; no se afirma que la decisión no se registró.
    if (result == null) {
      setState(
        () => _decisionNotice =
            "No se pudo confirmar el envío. $_unconfirmedNotice",
      );
      return false;
    }
    bool isSameId(Object? received, String requested) =>
        received is String && received.toLowerCase() == requested.toLowerCase();
    final decisionId = result['promotionDecisionId'];
    // Una respuesta incompleta o de otra inscripción queda sin confirmar.
    if (decisionId is! String ||
        GlobalValidator.validateUuid(decisionId) != null ||
        !isSameId(result['enrollmentId'], enrollmentId) ||
        !isSameId(result['membershipId'], membershipId) ||
        result['outcome'] is! String ||
        result['eligible'] is! bool ||
        result['memberCondition'] is! String ||
        result['replayed'] is! bool) {
      setState(
        () => _decisionNotice =
            "La respuesta del servidor no confirma la decisión de esta inscripción. $_unconfirmedNotice",
      );
      return false;
    }
    // La siguiente apertura empieza con un borrador vacío.
    setState(() => _decisionDraftKey = null);
    SnackBarFormat().show(context, "Decisión registrada.");
    if (_isModalOpen) return true;
    _isModalOpen = true;
    try {
      await DialogFormat(
        title: "Decisión registrada",
        content: _buildDecisionResult(flowKey, membershipId, progress, result),
        onPressed: () {},
      ).show<void>(context);
    } finally {
      _isModalOpen = false;
    }
    // Actualiza el progreso con su método existente; si falla, no se reenvía la decisión.
    if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId) ||
        !_canQueryProgress(flowKey)) {
      return true;
    }
    final isRefreshed = await _queryProgress(
      flowKey,
      membershipId,
      enrollmentId,
    );
    if (!isRefreshed && _isFlowCurrent(flowKey)) {
      setState(
        () => _attendanceNotice =
            "La decisión se registró, pero no se pudo actualizar el progreso.",
      );
    }
    return true;
  }

  // Nombre del miembro según el listado o aviso de que no está disponible; nunca se inventa.
  String _clubMemberName(Map<String, dynamic> member) {
    final name = member['displayName'];
    return name is String && name.trim().isNotEmpty
        ? name.trim()
        : "Nombre no disponible en los datos consultados";
  }

  // Toma el bloqueo de una operación por membresía y muestra su carga.
  void _beginMemberOperation(String busyKey, String label) {
    setState(() {
      _memberBusy = busyKey;
      _memberBusyLabel = label;
      _memberNotice = null;
    });
  }

  // Libera el bloqueo solo si lo tomó esta misma operación.
  void _endMemberOperation(String busyKey) {
    if (_memberBusy != busyKey) return;
    void release() {
      _memberBusy = null;
      _memberBusyLabel = null;
    }

    if (mounted) {
      setState(release);
    } else {
      release();
    }
  }

  // Muestra el aviso de una acción por membresía y lo que permite reintentar.
  void _showMemberNotice(
    String key,
    String message,
    String action, [
    Map<String, dynamic>? member,
  ]) {
    setState(
      () => _memberNotice = (
        key: key,
        message: message,
        action: action,
        member: member,
      ),
    );
  }

  // Elige un miembro del club y ejecuta la acción; nunca inscribe ni registra asistencia.
  Future<void> _handleMemberAction(String action) async {
    if (!mounted) return;
    final key = _sessionContextKey();
    if (key == null || _currentClub(key) == null) return;
    if (_isTrainingBusy() || _isModalOpen) return;
    final member = await _pickClubMember(key, action);
    if (member == null || _currentClub(key) == null) return;
    if (action == 'history') {
      await _queryHistory(key, member);
    } else {
      await _openRecognition(key, member);
    }
  }

  // Repite solo lo que falló: el GET del historial del mismo miembro o el listado de membresías.
  Future<void> _handleMemberRetry() async {
    final notice = _memberNotice;
    if (!mounted || notice == null || notice.key != _sessionContextKey()) {
      return;
    }
    if (_isTrainingBusy() || _isModalOpen) return;
    final member = notice.member;
    if (member != null) {
      await _queryHistory(notice.key, member);
      return;
    }
    await _handleMemberAction(notice.action);
  }

  // Consulta la primera página de membresías con el método existente y devuelve la elegida.
  Future<Map<String, dynamic>?> _pickClubMember(
    String key,
    String action,
  ) async {
    final clubId = _currentClub(key)!.clubId;
    final busyKey = '$key|members';
    _beginMemberOperation(busyKey, "Consultando membresías del club…");
    Map<String, dynamic>? page;
    try {
      page = await ref
          .read(workspaceProvider.notifier)
          .listClubMemberships(clubId: clubId);
    } finally {
      _endMemberOperation(busyKey);
    }
    // Descarta la respuesta si cambiaron la cuenta o el club.
    if (_currentClub(key) == null) return null;
    // Si falla, el ref.listen existente de Workspace muestra el error.
    if (page == null) {
      _showMemberNotice(
        key,
        "No se pudieron cargar las membresías del club.",
        action,
      );
      return null;
    }
    final items = page['items'];
    final total = page['total'];
    // Una respuesta incompleta o con tipos incorrectos no se presenta como lista vacía.
    if (items is! List ||
        total is! int ||
        items.any((item) => item is! Map<String, dynamic>)) {
      _showMemberNotice(
        key,
        "La respuesta del listado de membresías está incompleta.",
        action,
      );
      return null;
    }
    if (_isModalOpen) return null;

    _isModalOpen = true;
    String? membershipId;
    try {
      membershipId = await BottomSheetFormat(
        // El título va dentro del contenido validado para ocultarlo si cambia el contexto.
        title: null,
        children: [
          _buildMembershipPicker(
            isCurrent: () => _currentClub(key) != null,
            staleMessage:
                "La sesión o el club cambiaron. Cierra y vuelve a intentarlo.",
            title: "Seleccionar miembro",
            items: items,
            total: total,
            describe: _describeClubMember,
          ),
        ],
      ).show<String>(context);
    } finally {
      _isModalOpen = false;
    }
    if (membershipId == null || _currentClub(key) == null) return null;
    return items
        .whereType<Map<String, dynamic>>()
        .where((item) => item['membershipId'] == membershipId)
        .firstOrNull;
  }

  // Ejecuta solo el GET del historial; devuelve true si la respuesta corresponde al miembro solicitado.
  Future<bool> _queryHistory(String key, Map<String, dynamic> member) async {
    final membershipId = member['membershipId'] as String;
    if (_currentClub(key) == null || _isTrainingBusy() || _isModalOpen) {
      return false;
    }
    final busyKey = '$key|$membershipId|history';
    _beginMemberOperation(busyKey, "Consultando historial de condición…");
    Map<String, dynamic>? history;
    try {
      history = await ref
          .read(trainingProvider.notifier)
          .getMemberTransitionHistory(membershipId: membershipId);
    } finally {
      _endMemberOperation(busyKey);
    }
    // Descarta la respuesta si cambiaron la cuenta o el club.
    if (_currentClub(key) == null) return false;
    // Si falla, ref.listen muestra el error y se ofrece repetir solo el GET.
    if (history == null) {
      _showMemberNotice(
        key,
        "No se pudo consultar el historial de condición.",
        'history',
        member,
      );
      return false;
    }
    final events = history['events'];
    if (!_isSameId(history['membershipId'], membershipId) ||
        history['memberCondition'] is! String ||
        events is! List ||
        events.any((event) => event is! Map<String, dynamic>)) {
      _showMemberNotice(
        key,
        "La respuesta del historial no corresponde al miembro consultado o está incompleta.",
        'history',
        member,
      );
      return false;
    }
    if (_isModalOpen) return true;
    _isModalOpen = true;
    try {
      await DialogFormat(
        title: "Historial de condición",
        content: _buildHistory(key, member, history),
        onPressed: () {},
      ).show<void>(context);
    } finally {
      _isModalOpen = false;
    }
    return true;
  }

  // Empieza un borrador vacío de reconocimiento: sin decisión, sin textos y con una evidencia vacía.
  void _resetRecognitionDraft(String draftKey) {
    _disposeEvidence(List.of(_recognitionEvidence));
    _recognitionEvidence.clear();
    _recognitionDraftKey = draftKey;
    _recognitionOutcome = null;
    _recognitionNotice = null;
    _recognitionSummaryController.clear();
    _recognitionReasonController.clear();
    _addEvidence(_recognitionEvidence);
  }

  // Reconocimiento escrito y ya validado: recorta espacios y omite las descripciones vacías.
  Map<String, dynamic> _recognitionFromForm() => {
    'outcome': _recognitionOutcome,
    'reason': _recognitionReasonController.text.trim(),
    'experienceSummary': _recognitionSummaryController.text.trim(),
    'evidence': _evidenceFromForm(_recognitionEvidence),
  };

  // Reconoce la experiencia previa del miembro elegido; envía solo tras confirmar el resumen.
  Future<void> _openRecognition(String key, Map<String, dynamic> member) async {
    if (_currentClub(key) == null) return;
    if (_isTrainingBusy() || _isModalOpen) {
      SnackBarFormat().show(
        context,
        "Espera a que termine la operación en curso.",
      );
      return;
    }
    // Solo se conserva lo escrito si el último envío para esta membresía quedó sin confirmar.
    final draftKey = '$key|${member['membershipId']}';
    if (_recognitionDraftKey != draftKey || _recognitionNotice == null) {
      _resetRecognitionDraft(draftKey);
    }
    while (true) {
      final recognition = await _askRecognition(key, member);
      if (recognition == null) return;
      final isDone = await _sendRecognition(key, member, recognition);
      // Sin confirmación el formulario se reabre con lo escrito; no se reenvía solo.
      if (isDone) return;
    }
  }

  // Muestra el formulario y el resumen; devuelve el reconocimiento confirmado o null si se cancela.
  Future<Map<String, dynamic>?> _askRecognition(
    String key,
    Map<String, dynamic> member,
  ) async {
    while (true) {
      if (_currentClub(key) == null || _isTrainingBusy() || _isModalOpen) {
        return null;
      }
      final formKey = GlobalKey<FormState>();
      var isValid = false;
      _isModalOpen = true;
      try {
        await DialogFormat(
          title: "Experiencia previa",
          formKey: formKey,
          content: _buildRecognitionForm(key, member, formKey),
          onPressed: () => isValid = true,
        ).show<void>(context);
      } finally {
        _isModalOpen = false;
      }
      if (!isValid || _currentClub(key) == null) return null;

      final recognition = _recognitionFromForm();
      var isConfirmed = false;
      _isModalOpen = true;
      try {
        await DialogFormat(
          title: "Confirmar reconocimiento",
          content: _buildRecognitionSummary(key, member, recognition),
          onPressed: () => isConfirmed = true,
        ).show<void>(context);
      } finally {
        _isModalOpen = false;
      }
      if (_currentClub(key) == null) return null;
      if (isConfirmed) return recognition;
      // Cancelar el resumen vuelve al formulario con lo escrito.
    }
  }

  // Envía con el método existente; true si terminó o cambió el contexto, false si debe reabrirse el formulario.
  Future<bool> _sendRecognition(
    String key,
    Map<String, dynamic> member,
    Map<String, dynamic> recognition,
  ) async {
    // Comprueba mounted, cuenta y club antes de leer ref o usar context.
    if (_currentClub(key) == null || _isTrainingBusy() || _isModalOpen) {
      return true;
    }
    final membershipId = member['membershipId'] as String;
    final busyKey = '$key|$membershipId|recognition';
    _recognitionNotice = null;
    _beginMemberOperation(
      busyKey,
      "Registrando reconocimiento de experiencia previa…",
    );
    Map<String, dynamic>? result;
    try {
      result = await ref
          .read(trainingProvider.notifier)
          .decideExperienceRecognition(
            membershipId: membershipId,
            outcome: recognition['outcome'] as String,
            reason: recognition['reason'] as String,
            experienceSummary: recognition['experienceSummary'] as String,
            evidence: recognition['evidence'] as List<Map<String, dynamic>>,
          );
    } finally {
      _endMemberOperation(busyKey);
    }
    // Descarta la respuesta si cambiaron la cuenta o el club.
    if (_currentClub(key) == null) return true;
    // Si falla, ref.listen muestra el error; no se afirma que la decisión no se registró.
    if (result == null) {
      setState(
        () => _recognitionNotice =
            "No se pudo confirmar el envío. $_unconfirmedNotice",
      );
      return false;
    }
    final recognitionId = result['experienceRecognitionId'];
    // Una respuesta incompleta o de otra membresía queda sin confirmar.
    if (recognitionId is! String ||
        GlobalValidator.validateUuid(recognitionId) != null ||
        !_isSameId(result['membershipId'], membershipId) ||
        result['outcome'] is! String ||
        result['memberCondition'] is! String ||
        result['replayed'] is! bool) {
      setState(
        () => _recognitionNotice =
            "La respuesta del servidor no confirma el reconocimiento de este miembro. $_unconfirmedNotice",
      );
      return false;
    }
    // La siguiente apertura empieza con un borrador vacío.
    setState(() => _recognitionDraftKey = null);
    SnackBarFormat().show(context, "Reconocimiento registrado.");
    if (_isModalOpen) return true;
    _isModalOpen = true;
    try {
      await DialogFormat(
        title: "Reconocimiento registrado",
        content: _buildRecognitionResult(key, member, result),
        onPressed: () {},
      ).show<void>(context);
    } finally {
      _isModalOpen = false;
    }
    // Consulta el historial del mismo miembro; si falla, solo se ofrece repetir el GET.
    if (_currentClub(key) == null || _isTrainingBusy() || _isModalOpen) {
      return true;
    }
    final isShown = await _queryHistory(key, member);
    if (!isShown && _currentClub(key) != null && _memberNotice != null) {
      _showMemberNotice(
        key,
        "El reconocimiento se registró, pero no se pudo consultar el historial de condición.",
        'history',
        member,
      );
    }
    return true;
  }

  // Finaliza la sesión seleccionada tras confirmar; el programa y sus inscripciones no cambian.
  Future<void> _handleCloseSession() async {
    final flowKey = _attendanceFlowKey;
    if (flowKey == null) return;
    final sessionId = _openSessionId(flowKey);
    if (sessionId == null) return;

    var isConfirmed = false;
    _isModalOpen = true;
    try {
      await DialogFormat(
        title: "Finalizar sesión",
        content: Consumer(
          builder: (context, consumerRef, _) {
            consumerRef.watch(authProvider);
            consumerRef.watch(workspaceProvider);
            return TextFormat.body(
              _isFlowCurrent(flowKey)
                  ? "Se cerrará la sesión \"${_selectedSession(flowKey)?['title']}\" y no se podrán registrar más asistencias en ella. Las inscripciones se conservan."
                  : "La sesión o el club cambiaron. No se cerrará ninguna sesión.",
            );
          },
        ),
        onPressed: () => isConfirmed = true,
      ).show<void>(context);
    } finally {
      _isModalOpen = false;
    }
    // Repite todas las comprobaciones: flujo, sesión OPEN y ninguna otra operación.
    if (!isConfirmed || _openSessionId(flowKey) != sessionId) return;

    setState(() {
      _attendanceBusy = flowKey;
      _attendanceNotice = null;
    });
    try {
      final result = await ref
          .read(trainingProvider.notifier)
          .changeSessionStatus(sessionId: sessionId, status: 'CLOSED');
      if (!_isFlowCurrent(flowKey)) return;
      final status = result?['status'];
      // Sin respuesta confirmada se conserva el último estado conocido.
      if (status is! String) {
        setState(
          () => _attendanceNotice =
              "No se pudo confirmar el cierre de la sesión. Se muestra el último estado conocido.",
        );
        return;
      }
      // Actualiza solo la sesión cerrada (sessionId capturado), aunque la selección cambie después.
      final known = _sessions[flowKey]?[sessionId];
      if (known != null) {
        setState(
          () => _sessions[flowKey]![sessionId] = {...known, 'status': status},
        );
      }
      SnackBarFormat().show(context, "Sesión finalizada.");
    } finally {
      _endAttendanceOperation(flowKey);
    }
  }

  // Carga en el formulario los criterios confirmados por el servidor o lo deja vacío.
  void _fillCriteria(Map<String, dynamic>? criteria) {
    _minimumSessionsController.text =
        criteria?['minimumPresentSessions']?.toString() ?? '';
    _minimumRateController.text =
        criteria?['minimumAttendanceRate']?.toString() ?? '';
    final codes = criteria?['requiredEvidenceCodes'];
    _evidenceCodesController.text = codes is List ? codes.join(', ') : '';
  }

  // Criterios escritos y ya validados: recorta espacios y omite los campos vacíos.
  Map<String, dynamic> _criteriaFromForm() {
    final sessions = _minimumSessionsController.text.trim();
    final rate = _minimumRateController.text.trim();
    final codes = _evidenceCodesController.text.trim();
    return {
      if (sessions.isNotEmpty) 'minimumPresentSessions': int.parse(sessions),
      if (rate.isNotEmpty) 'minimumAttendanceRate': num.parse(rate),
      if (codes.isNotEmpty)
        'requiredEvidenceCodes': GlobalValidator.parseEvidenceCodes(codes),
    };
  }

  // Configura los criterios de promoción de la versión activa; envía solo tras confirmar el resumen.
  Future<void> _openCriteria(String key, Map<String, dynamic> program) async {
    if (!mounted) return;
    final versionId = _versionId(program);
    if (versionId == null) {
      SnackBarFormat().show(
        context,
        "Esta capacitación no tiene una versión activa. No se pueden configurar criterios.",
        isError: true,
      );
      return;
    }
    // Un guardado pendiente bloquea otro intento; no se duplica la petición.
    if (_isTrainingBusy()) {
      SnackBarFormat().show(
        context,
        "Espera a que termine la operación en curso.",
      );
      return;
    }
    final criteriaKey = '$key|$versionId';
    // Cada apertura nueva parte de la última configuración confirmada o de campos vacíos.
    _fillCriteria(_savedCriteria[criteriaKey]);
    var isDraft = false;
    while (true) {
      final criteria = await _askCriteria(key, program, criteriaKey, isDraft);
      if (criteria == null) return;
      final isDone = await _saveCriteria(key, versionId, criteria);
      // Si no se confirmó, el formulario se reabre con lo escrito; no se reenvía solo.
      if (isDone) return;
      isDraft = true;
    }
  }

  // Indica el origen de los valores del formulario sin presentar un borrador como guardado.
  String _criteriaNote(String criteriaKey, bool isDraft) {
    if (isDraft) return "Valores escritos sin guardar.";
    return _savedCriteria[criteriaKey] != null
        ? "Valores de la última configuración guardada durante este uso de la pantalla."
        : "Configuración actual no cargada.";
  }

  // Muestra el formulario y el resumen; devuelve los criterios confirmados o null si se cancela.
  Future<Map<String, dynamic>?> _askCriteria(
    String key,
    Map<String, dynamic> program,
    String criteriaKey,
    bool isDraft,
  ) async {
    var showsDraft = isDraft;
    while (true) {
      if (!mounted || _currentClub(key) == null) return null;
      if (_isTrainingBusy() || _isModalOpen) return null;
      final formKey = GlobalKey<FormState>();
      var isValid = false;
      _isModalOpen = true;
      try {
        await DialogFormat(
          title: "Criterios de promoción",
          formKey: formKey,
          content: _buildCriteriaForm(
            key,
            program,
            formKey,
            _criteriaNote(criteriaKey, showsDraft),
          ),
          onPressed: () => isValid = true,
        ).show<void>(context);
      } finally {
        _isModalOpen = false;
      }
      if (!isValid || !mounted || _currentClub(key) == null) return null;

      final criteria = _criteriaFromForm();
      var isConfirmed = false;
      _isModalOpen = true;
      try {
        await DialogFormat(
          title: "Confirmar criterios",
          content: _buildCriteriaSummary(key, program, criteria),
          onPressed: () => isConfirmed = true,
        ).show<void>(context);
      } finally {
        _isModalOpen = false;
      }
      if (!mounted || _currentClub(key) == null) return null;
      if (isConfirmed) return criteria;
      // Cancelar el resumen vuelve al formulario con lo escrito, marcado como no guardado.
      showsDraft = true;
    }
  }

  // Guarda con el método existente; solo confirma si la respuesta corresponde a la versión enviada.
  Future<bool> _saveCriteria(
    String key,
    String versionId,
    Map<String, dynamic> criteria,
  ) async {
    // Comprueba mounted antes de leer ref o usar context tras cerrar el resumen.
    if (!mounted) return true;
    if (_currentClub(key) == null || _isTrainingBusy() || _isModalOpen) {
      return true;
    }
    final criteriaKey = '$key|$versionId';
    setState(() => _criteriaBusy = criteriaKey);
    Map<String, dynamic>? result;
    try {
      result = await ref
          .read(trainingProvider.notifier)
          .configurePromotionCriteria(versionId: versionId, criteria: criteria);
    } finally {
      // Libera el bloqueo solo si sigue siendo el de esta operación.
      if (_criteriaBusy == criteriaKey) {
        if (mounted) {
          setState(() => _criteriaBusy = null);
        } else {
          _criteriaBusy = null;
        }
      }
    }
    // Descarta la respuesta si cambiaron la cuenta, el club o la pantalla.
    if (!mounted || _currentClub(key) == null) return true;
    // Si falla, ref.listen muestra el error y el formulario conserva lo escrito.
    if (result == null) return false;
    final confirmedVersionId = result['programVersionId'];
    final confirmed = result['criteria'];
    if (confirmedVersionId is! String ||
        confirmedVersionId.toLowerCase() != versionId.toLowerCase() ||
        confirmed is! Map<String, dynamic>) {
      SnackBarFormat().show(
        context,
        "No se pudo confirmar la configuración guardada.",
        isError: true,
      );
      return false;
    }
    // La próxima apertura rellena el formulario con lo devuelto por el servidor.
    setState(() => _savedCriteria[criteriaKey] = confirmed);
    SnackBarFormat().show(context, "Criterios guardados.");
    return true;
  }

  // Lista con esqueleto mientras la consulta está en curso.
  Widget _buildSkeleton() => ListViewFormat(
    isLoading: true,
    itemCount: 0,
    skeletonItem: _skeletonItem,
    itemBuilder: (_, _) => _skeletonItem,
  );

  // Mensaje con botón para reintentar la última consulta.
  List<Widget> _buildRetry(String message) => [
    TextFormat.bodySecondary(message),
    AppSpacing.heightSmall,
    ButtonFormat.secondary(label: "Reintentar", onPressed: _retry),
  ];

  // Lista de programas; la del pase de lista visible se muestra expandida en su posición.
  List<Widget> _buildPrograms(
    Map<String, dynamic> page,
    Object? attendanceProgramId,
  ) {
    final items = (page['items'] as List?) ?? const [];
    final total = (page['total'] as int?) ?? items.length;
    return [
      if (total > items.length) ...[
        TextFormat.bodySecondary(
          "Mostrando ${items.length} de $total programas.",
        ),
        AppSpacing.heightSmall,
      ],
      ListViewFormat(
        itemCount: items.length,
        emptyMessage: "No hay programas de capacitación registrados.",
        itemBuilder: (context, index) {
          final program = items[index] as Map<String, dynamic>;
          // Se identifica por programId; el contexto ya lo validó isAttendanceVisible.
          if (attendanceProgramId != null &&
              program['programId'] == attendanceProgramId) {
            return _buildAttendance();
          }
          return ContainerListTile(
            icon: AppIcon.capacitaciones,
            title: program['name'] as String,
            subsubtitle: _buildProgramSubtitle(program),
            showTrailing: true,
            onPressed: () => _openProgram(program),
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<WorkspaceState>(workspaceProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
      // Invalida la consulta en curso si cambia la cuenta o el club disponible.
      final accountChanged =
          previous?.workspace?.accountId != next.workspace?.accountId;
      final nextKey = _contextKey(next.workspace);
      if (accountChanged || _contextKey(previous?.workspace) != nextKey) {
        _requestId++;
        _isFetching = nextKey != null;
        _createKey = null;
        Future.microtask(
          () => _restartPrograms(clearSelection: accountChanged),
        );
      }
    });
    // Muestra errores de Training solo si pertenecen a la operación y al contexto vigentes.
    ref.listen<TrainingState>(trainingProvider, (previous, next) {
      final isOwnCreate =
          _createKey != null && _createKey == _sessionContextKey();
      final isOwnAttendance =
          _attendanceBusy != null && _isFlowCurrent(_attendanceBusy!);
      final isOwnCriteria =
          _criteriaBusy != null &&
          _criteriaBusy!.startsWith('${_sessionContextKey()}|');
      final isOwnMember =
          _memberBusy != null &&
          _memberBusy!.startsWith('${_sessionContextKey()}|');
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage &&
          (isOwnCreate || isOwnAttendance || isOwnCriteria || isOwnMember)) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final isAuthenticated = ref.watch(
      authProvider.select((state) => state.isAuthenticated),
    );
    final workspaceState = ref.watch(workspaceProvider);
    final isSubmitting = ref.watch(
      trainingProvider.select((state) => state.isLoading),
    );
    final workspace = workspaceState.workspace;
    final clubs = workspace?.clubs ?? const <WorkspaceClub>[];
    final clubId = _activeClubId(clubs);
    // Solo se muestran resultados de la misma cuenta y club consultados.
    final page =
        workspace != null &&
            _loadedAccountId == workspace.accountId &&
            _loadedClubId == clubId
        ? _programsPage
        : null;
    // El pase de lista solo se muestra para la cuenta, club y flujo vigentes.
    final isAttendanceVisible =
        _attendanceProgram != null &&
        _attendanceFlowKey == _currentFlowKey(_attendanceProgram!);

    return ScaffoldFormat(
      titleAppBar: "Capacitaciones",
      onRefresh: isAuthenticated ? _retry : null,
      formKey: _formKey,
      floatingActionButton:
          isAuthenticated &&
              clubId != null &&
              !_isFormOpen &&
              _attendanceProgram == null
          ? Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.sizeOf(context).width < 768 ? 76 : 0,
              ),
              child: FloatingActionButton(
                onPressed: () => setState(() => _isFormOpen = true),
                elevation: 100,
                child: AppIcon.add,
              ),
            )
          : null,
      children: [
        TextFormat.subtitle("Programas de capacitación"),
        AppSpacing.heightMedium,
        if (!isAuthenticated)
          TextFormat.bodySecondary(
            "Inicia sesión para consultar los programas de capacitación.",
          )
        else if (workspace == null)
          ...(workspaceState.isLoading
              ? [_buildSkeleton()]
              : _buildRetry("clubes no está disponible."))
        else if (clubs.isEmpty)
          TextFormat.bodySecondary("No perteneces a ningún club.")
        else ...[
          if (clubs.length > 1) ...[
            DropdownFormat<String>(
              labelText: "Club",
              prefixIcon: AppIcon.home,
              value: clubId,
              items: clubs
                  .map(
                    (club) => DropdownMenuItem(
                      value: club.clubId,
                      child: TextFormat.body(
                        "${club.clubName} · ${club.institutionName}",
                      ),
                    ),
                  )
                  .toList(),
              // Bloquea el cambio de club mientras hay una operación en curso.
              onChanged:
                  isSubmitting || _attendanceBusy != null || _memberBusy != null
                  ? null
                  : _handleClubChanged,
            ),
            AppSpacing.heightMedium,
          ] else ...[
            TextFormat.bodySecondary(
              "Club: ${clubs.first.clubName} · ${clubs.first.institutionName}",
            ),
            AppSpacing.heightSmall,
          ],
          // Acciones por membresía del club; no dependen de programas ni del pase de lista.
          ..._buildMemberActions(),
          // Indicación visible mientras se guardan criterios; los diálogos ya se cerraron.
          if (_criteriaBusy != null) ...[
            Row(
              children: [
                const CircularLoading(),
                AppSpacing.widthSmall,
                Expanded(
                  child: TextFormat.bodySecondary(
                    "Guardando criterios de promoción…",
                  ),
                ),
              ],
            ),
            AppSpacing.heightMedium,
          ],
          // Indicación visible mientras se registra una decisión; los diálogos ya se cerraron.
          if (_decisionBusy != null) ...[
            Row(
              children: [
                const CircularLoading(),
                AppSpacing.widthSmall,
                Expanded(
                  child: TextFormat.bodySecondary(
                    "Registrando decisión de promoción…",
                  ),
                ),
              ],
            ),
            AppSpacing.heightMedium,
          ],
          if (_isFormOpen) ...[
            _buildForm(
              clubs.firstWhere((club) => club.clubId == clubId),
              isSubmitting,
            ),
            AppSpacing.heightMedium,
          ],
          if (page != null)
            ..._buildPrograms(
              page,
              isAttendanceVisible ? _attendanceProgram!['programId'] : null,
            )
          else if (_isFetching)
            _buildSkeleton()
          else
            ..._buildRetry(
              _hasFailed
                  ? "No se pudieron cargar los programas."
                  : "Los programas aún no se han consultado.",
            ),
        ],
      ],
    );
  }
}
