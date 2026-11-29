part of '../screens/trainings_screen.dart';

// Contenido de los modales de capacitaciones; su apertura y cierre se coordinan en el State.
extension _TrainingsScreenSheets on _TrainingsScreenState {
  // Traducciones de los valores conocidos del progreso; los desconocidos se muestran tal cual.
  static const Map<String, String> _enrollmentStatusLabels = {
    "ENROLLED": "Inscrito",
    "WITHDRAWN": "Retirado",
  };
  static const Map<String, String> _memberConditionLabels = {
    "ASPIRANT": "Aspirante",
    "COLPORTOR": "Colportor",
  };
  static const Map<String, String> _eligibilityLabels = {
    "NOT_EVALUATED": "Promoción no evaluada",
  };
  // Opciones de decisión y su resultado; los valores enviados son los del contrato.
  static const Map<String, String> _decisionOutcomeLabels = {
    "APPROVED": "Aprobar",
    "REJECTED": "Rechazar",
  };
  static const Map<String, String> _decisionResultLabels = {
    "APPROVED": "Aprobada",
    "REJECTED": "Rechazada",
  };
  // Métodos de cambio de condición; los desconocidos se indican como tales.
  static const Map<String, String> _transitionMethodLabels = {
    "INITIAL_REGISTRATION": "Registro inicial",
    "TRAINING_COMPLETION": "Finalización de capacitación",
    "PRIOR_EXPERIENCE_RECOGNITION": "Reconocimiento de experiencia previa",
    "ADMIN_CORRECTION": "Corrección administrativa",
  };

  // Detalle de la capacitación; se invalida si cambian la sesión, la cuenta o el club.
  Widget _buildProgramDetail(String key, Map<String, dynamic> program) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        final club = _currentClub(key);
        if (club == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. Cierra y vuelve a abrir la capacitación.",
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.subtitle(program['name'] as String),
            AppSpacing.heightMedium,
            TextFormat.body("Código: ${program['code']}"),
            AppSpacing.heightSmall,
            TextFormat.body("Estado: ${program['status']}"),
            AppSpacing.heightMedium,
            if (_membershipId(club) != null)
              ButtonFormat.text(
                label: "Mostrar mi QR",
                onPressed: () {
                  // Solo cierra si la hoja sigue siendo la ruta visible.
                  if (ModalRoute.of(context)?.isCurrent != true) return;
                  Navigator.pop(context, 'qr');
                },
              )
            else
              TextFormat.bodySecondary(
                "No tienes una membresía válida en este club, por lo que no se puede generar tu QR.",
              ),
            AppSpacing.heightSmall,
            // La autorización para tomar asistencia la decide el backend.
            ButtonFormat.text(
              label: "Tomar asistencia",
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                Navigator.pop(context, 'attendance');
              },
            ),
            // La autorización para configurar criterios la decide el backend.
            ButtonFormat.text(
              label: "Configurar criterios",
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                Navigator.pop(context, 'criteria');
              },
            ),
          ],
        );
      },
    );
  }

  // Formulario de criterios de la versión activa; se invalida si cambian la sesión, la cuenta o el club.
  Widget _buildCriteriaForm(
    String key,
    Map<String, dynamic> program,
    GlobalKey<FormState> formKey,
    String note,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (_currentClub(key) == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. No se guardará ningún criterio.",
          );
        }
        return Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormat.subtitle(program['name'] as String),
              AppSpacing.heightSmall,
              TextFormat.bodySecondary(note),
              AppSpacing.heightMedium,
              InputTextFormart(
                controller: _minimumSessionsController,
                labelText: "Mínimo de sesiones",
                hintText: "Mínimo de sesiones",
                maxLength: 20,
                keyboardType: TextInputType.number,
                validator: GlobalValidator.validateOptionalPositiveInteger,
              ),
              AppSpacing.heightMedium,
              InputTextFormart(
                controller: _minimumRateController,
                labelText: "Porcentaje asistencia min ",
                hintText: "Mayor que 0 ",
                maxLength: 20,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: GlobalValidator.validateOptionalPercentage,
              ),
              AppSpacing.heightMedium,
              InputTextFormart(
                controller: _evidenceCodesController,
                labelText: "Códigos de evidencias requeridos (opcional)",
                hintText: "Separados por comas",
                maxLength: 4000,
                maxLines: 3,
                minLines: 1,
                validator: GlobalValidator.validateEvidenceCodes,
              ),
              AppSpacing.heightSmall,
              TextFormat.bodySecondary(
                "Códigos de 1 a 60 caracteres: mayúsculas sin acentos, números, guion o guion bajo.",
              ),
            ],
          ),
        );
      },
    );
  }

  // Resumen de los valores que se enviarán; los campos vacíos no se envían.
  Widget _buildCriteriaSummary(
    String key,
    Map<String, dynamic> program,
    Map<String, dynamic> criteria,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (_currentClub(key) == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. No se guardará ningún criterio.",
          );
        }
        final sessions = criteria['minimumPresentSessions'];
        final rate = criteria['minimumAttendanceRate'];
        final codes = criteria['requiredEvidenceCodes'] as List<String>?;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.subtitle(program['name'] as String),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Versión: ${program['activeVersionLabel'] ?? 'Sin etiqueta'}",
            ),
            AppSpacing.heightMedium,
            TextFormat.body(
              "Mínimo de sesiones presentes: ${sessions ?? 'no se enviará'}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Porcentaje mínimo de asistencia: ${rate == null ? 'no se enviará' : '$rate %'}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Códigos de evidencias requeridas: ${codes == null ? 'no se enviarán' : codes.join(', ')}",
            ),
            AppSpacing.heightMedium,
            TextFormat.bodySecondary(
              "Se enviarán estos valores para esta versión.",
            ),
          ],
        );
      },
    );
  }

  // Diálogo del QR de la membresía; se invalida si cambian la sesión, el club o la membresía.
  Widget _buildQrDialog(String key) {
    return Dialog(
      child: Padding(
        padding: AppSpacing.paddingMedium,
        child: Consumer(
          builder: (context, consumerRef, _) {
            consumerRef.watch(authProvider);
            consumerRef.watch(workspaceProvider);
            final club = _currentClub(key);
            final membershipId = club == null ? null : _membershipId(club);
            if (club == null || membershipId == null) {
              return TextFormat.bodySecondary(" El QR ya no está disponible.");
            }
            // Ajusta el QR al ancho disponible para que el recuadro blanco quede cuadrado.
            return LayoutBuilder(
              builder: (context, constraints) => QrGeneratorFormat(
                data: membershipId,
                title: "Mi QR ",
                subtitle: club.clubName,
                size:
                    (constraints.maxWidth - AppSpacing.paddingMedium.horizontal)
                        .clamp(0.0, 240.0),
              ),
            );
          },
        ),
      ),
    );
  }

  // Selector de aspirantes del pase de lista; se invalida si cambia el flujo.
  Widget _buildMemberPicker(
    String flowKey,
    List<dynamic> items,
    int total,
  ) => _buildMembershipPicker(
    isCurrent: () => _isFlowCurrent(flowKey),
    staleMessage:
        "La sesión o el club cambiaron. Cierra y vuelve a abrir el pase de lista.",
    title: "Seleccionar aspirante",
    items: items,
    total: total,
    describe: (member) {
      final sessionId = _selectedSession(flowKey)?['sessionId'];
      final isAttended = _attended.contains(
        '$sessionId|${member['membershipId']}',
      );
      return "${member['membershipStatus']} · ${member['memberCondition']}"
          "${isAttended ? ' · Asistencia registrada' : ''}";
    },
  );

  // Estado, condición y correo del listado para identificar al miembro; no se inventan datos.
  String _describeClubMember(Map<String, dynamic> member) {
    final condition = member['memberCondition'];
    final email = member['email'];
    return [
      "${member['membershipStatus']}",
      condition is String
          ? _memberConditionLabels[condition] ?? condition
          : "Sin condición",
      if (email is String && email.isNotEmpty) email,
    ].join(' · ');
  }

  // Selector de la primera página de membresías; se invalida cuando isCurrent deja de cumplirse.
  Widget _buildMembershipPicker({
    required bool Function() isCurrent,
    required String staleMessage,
    required String title,
    required List<dynamic> items,
    required int total,
    required String Function(Map<String, dynamic> member) describe,
  }) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (!isCurrent()) {
          return TextFormat.bodySecondary(staleMessage);
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.subtitle(title),
            AppSpacing.heightSmall,
            TextFormat.bodySecondary("Lista de membresías del club."),
            if (total > items.length) ...[
              AppSpacing.heightSmall,
              TextFormat.bodySecondary(
                "Mostrando ${items.length} de $total membresías.",
              ),
            ],
            AppSpacing.heightMedium,
            ListViewFormat(
              itemCount: items.length,
              emptyMessage: "No hay membresías registradas en este club.",
              itemBuilder: (context, index) {
                final member = items[index] as Map<String, dynamic>;
                final id = member['membershipId'];
                return ContainerListTile(
                  icon: AppIcon.person,
                  title: "${member['displayName']}",
                  subtitle: describe(member),
                  showTrailing: false,
                  onPressed: () {
                    if (id is! String) return;
                    if (ModalRoute.of(context)?.isCurrent != true) return;
                    Navigator.pop(context, id);
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  // Elección del medio para identificar al participante; no ejecuta ninguna acción de asistencia.
  Widget _buildProgressSource(String flowKey) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (!_isFlowCurrent(flowKey)) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. Cierra y vuelve a abrir el pase de lista.",
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.subtitle("Consultar progreso"),
            AppSpacing.heightSmall,
            TextFormat.bodySecondary("Identifica al participante."),
            AppSpacing.heightMedium,
            ButtonFormat.text(
              label: "Escanear QR",
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                Navigator.pop(context, 'scan');
              },
            ),
            ButtonFormat.text(
              label: "Seleccionar aspirante",
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                Navigator.pop(context, 'select');
              },
            ),
          ],
        );
      },
    );
  }

  // Progreso factual recibido del backend; se oculta si cambian la cuenta, el club o el flujo.
  Widget _buildProgress(String flowKey, TrainingProgress progress) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (!_isFlowCurrent(flowKey)) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. El progreso ya no está disponible.",
          );
        }
        // Muestra el porcentaje recibido sin recalcularlo; 0 se muestra como 0 %.
        final rate = progress.attendanceRate;
        final rateText = rate == null
            ? "No disponible"
            : "${rate == rate.roundToDouble() ? rate.toStringAsFixed(0) : rate} %";
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.subtitle(progress.programName),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Versión: ${progress.versionNumber} · ${progress.versionLabel}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Estado de la inscripción: ${_enrollmentStatusLabels[progress.enrollmentStatus] ?? progress.enrollmentStatus}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Condición: ${_memberConditionLabels[progress.memberCondition] ?? progress.memberCondition}",
            ),
            AppSpacing.heightMedium,
            TextFormat.body("Total de sesiones: ${progress.totalSessions}"),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Sesiones con asistencia registrada: ${progress.recordedSessions}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body("Presentes: ${progress.presentSessions}"),
            AppSpacing.heightSmall,
            TextFormat.body("Ausentes: ${progress.absentSessions}"),
            AppSpacing.heightSmall,
            TextFormat.body("Justificadas: ${progress.excusedSessions}"),
            AppSpacing.heightSmall,
            TextFormat.body("Porcentaje de asistencia: $rateText"),
            AppSpacing.heightMedium,
            // El progreso no decide la promoción.
            TextFormat.bodySecondary(
              _eligibilityLabels[progress.eligibility] ??
                  "Promoción: ${progress.eligibility}",
            ),
            AppSpacing.heightMedium,
            // Cierra el progreso; el formulario se abre para esta inscripción y el backend decide la autorización.
            ButtonFormat.text(
              label: "Registrar decisión de promoción",
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                Navigator.pop(context, 'decision');
              },
            ),
          ],
        );
      },
    );
  }

  // Participante, capacitación y versión de la inscripción consultada; el nombre solo si se conoce.
  List<Widget> _buildDecisionContext(
    String flowKey,
    String membershipId,
    TrainingProgress progress,
  ) => [
    TextFormat.subtitle(progress.programName),
    AppSpacing.heightSmall,
    TextFormat.body(
      "Versión: ${progress.versionNumber} · ${progress.versionLabel}",
    ),
    AppSpacing.heightSmall,
    TextFormat.body("Participante: ${_memberName(flowKey, membershipId)}"),
  ];

  // Condición traducida; un valor desconocido o ausente se indica sin sustituirlo por otro.
  String _conditionLabel(Object? condition) => condition is String
      ? _memberConditionLabels[condition] ??
            "Condición no reconocida ($condition)"
      : "Sin dato";

  // Desplegable de decisión sin selección inicial; envía APPROVED o REJECTED.
  Widget _buildOutcomeDropdown(
    String? value,
    ValueChanged<String?> onChanged,
  ) => DropdownFormat<String>(
    labelText: "Decisión",
    hintText: "Selecciona una decisión",
    value: value,
    items: _decisionOutcomeLabels.entries
        .map(
          (option) => DropdownMenuItem(
            value: option.key,
            child: TextFormat.body(option.value),
          ),
        )
        .toList(),
    onChanged: onChanged,
    validator: GlobalValidator.validateRequired,
  );

  // Evidencias editables de 1 a 30 entradas; se redibujan con el StatefulBuilder del formulario.
  List<Widget> _buildEvidenceFields(
    List<_DecisionEvidence> evidence,
    StateSetter setFormState,
  ) => [
    TextFormat.body("Evidencias: ${evidence.length} de 30"),
    AppSpacing.heightSmall,
    for (final (index, entry) in evidence.indexed) ...[
      // La clave mantiene cada campo con su evidencia al quitar otra.
      KeyedSubtree(
        key: ObjectKey(entry),
        child: ContainerFormat(
          children: [
            TextFormat.body("Evidencia ${index + 1}"),
            AppSpacing.heightSmall,
            InputTextFormart(
              controller: entry.code,
              labelText: "Código",
              hintText: "Código de la evidencia",
              maxLength: 60,
              validator: GlobalValidator.validateEvidenceCode,
            ),
            AppSpacing.heightSmall,
            InputTextFormart(
              controller: entry.reference,
              labelText: "Referencia",
              hintText: "Referencia de la evidencia",
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              validator: (value) =>
                  GlobalValidator.validateRequiredMaxLength(value, 500),
            ),
            AppSpacing.heightSmall,
            InputTextFormart(
              controller: entry.description,
              labelText: "Descripción (opcional)",
              hintText: "Descripción de la evidencia",
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              validator: (value) =>
                  GlobalValidator.validateOptionalMaxLength(value, 500),
            ),
            if (evidence.length > 1)
              ButtonFormat.text(
                label: "Quitar evidencia",
                onPressed: () =>
                    setFormState(() => _removeEvidence(evidence, entry)),
              ),
          ],
        ),
      ),
      AppSpacing.heightSmall,
    ],
    if (evidence.length < 30)
      ButtonFormat.text(
        label: "Agregar evidencia",
        onPressed: () => setFormState(() => _addEvidence(evidence)),
      ),
    AppSpacing.heightSmall,
    TextFormat.bodySecondary(
      "Se requiere al menos una evidencia, también para rechazar. Cada una tiene un código (mayúsculas sin acentos, números, guion o guion bajo) y una referencia.",
    ),
  ];

  // Evidencias tal como se enviarán, numeradas.
  List<Widget> _buildEvidenceSummary(List<Map<String, dynamic>> evidence) => [
    TextFormat.body("Evidencias: ${evidence.length}"),
    for (final (index, item) in evidence.indexed) ...[
      AppSpacing.heightSmall,
      TextFormat.bodySecondary(
        "${index + 1}. ${item['code']} · ${item['reference']}"
        "${item['description'] == null ? '' : ' · ${item['description']}'}",
      ),
    ],
  ];

  // Formulario de decisión de la inscripción consultada; se invalida si cambian el contexto o la inscripción.
  Widget _buildDecisionForm(
    String flowKey,
    String membershipId,
    String enrollmentId,
    TrainingProgress progress,
    GlobalKey<FormState> formKey,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) {
          return TextFormat.bodySecondary(
            "La sesión, el club o la inscripción cambiaron. No se registrará ninguna decisión.",
          );
        }
        // StatefulBuilder redibuja el formulario al elegir la decisión o al agregar y quitar evidencias.
        return StatefulBuilder(
          builder: (context, setFormState) => Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._buildDecisionContext(flowKey, membershipId, progress),
                if (_decisionNotice != null) ...[
                  AppSpacing.heightSmall,
                  TextFormat.bodySecondary(_decisionNotice!),
                ],
                AppSpacing.heightMedium,
                _buildOutcomeDropdown(
                  _decisionOutcome,
                  (value) => setFormState(() => _decisionOutcome = value),
                ),
                AppSpacing.heightMedium,
                InputTextFormart(
                  controller: _decisionReasonController,
                  labelText: "Motivo",
                  hintText: "Motivo de la decisión",
                  maxLength: 1000,
                  maxLines: 4,
                  minLines: 1,
                  validator: (value) =>
                      GlobalValidator.validateRequiredMaxLength(value, 1000),
                ),
                AppSpacing.heightMedium,
                ..._buildEvidenceFields(_decisionEvidence, setFormState),
              ],
            ),
          ),
        );
      },
    );
  }

  // Resumen de la decisión que se enviará; se invalida si cambian el contexto o la inscripción.
  Widget _buildDecisionSummary(
    String flowKey,
    String membershipId,
    String enrollmentId,
    TrainingProgress progress,
    Map<String, dynamic> decision,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (!_isDecisionCurrent(flowKey, membershipId, enrollmentId)) {
          return TextFormat.bodySecondary(
            "La sesión, el club o la inscripción cambiaron. No se registrará ninguna decisión.",
          );
        }
        final evidence = decision['evidence'] as List<Map<String, dynamic>>;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ..._buildDecisionContext(flowKey, membershipId, progress),
            AppSpacing.heightMedium,
            TextFormat.body(
              "Decisión: ${_decisionOutcomeLabels[decision['outcome']]}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body("Motivo: ${decision['reason']}"),
            AppSpacing.heightMedium,
            ..._buildEvidenceSummary(evidence),
            AppSpacing.heightMedium,
            TextFormat.bodySecondary(
              "Se registrará esta decisión para la inscripción consultada.",
            ),
          ],
        );
      },
    );
  }

  // Resultado confirmado por el servidor; se muestra tal cual sin deducir elegibilidad ni condición.
  Widget _buildDecisionResult(
    String flowKey,
    String membershipId,
    TrainingProgress progress,
    Map<String, dynamic> result,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (!_isFlowCurrent(flowKey)) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. El resultado ya no está disponible.",
          );
        }
        final outcome = result['outcome'] as String;
        final condition = result['memberCondition'] as String;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ..._buildDecisionContext(flowKey, membershipId, progress),
            AppSpacing.heightMedium,
            TextFormat.body(
              "Decisión registrada: ${_decisionResultLabels[outcome] ?? outcome}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Elegible según el servidor: ${result['eligible'] == true ? 'Sí' : 'No'}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Condición del participante: ${_memberConditionLabels[condition] ?? condition}",
            ),
            if (result['replayed'] == true) ...[
              AppSpacing.heightSmall,
              TextFormat.bodySecondary(
                "El servidor indicó que esta solicitud ya se había procesado.",
              ),
            ],
            AppSpacing.heightMedium,
            TextFormat.bodySecondary(
              "Datos devueltos por el servidor al registrar la decisión.",
            ),
          ],
        );
      },
    );
  }

  // Club y miembro elegidos con los datos del listado; el nombre solo si se conoce.
  List<Widget> _buildRecognitionContext(
    WorkspaceClub club,
    Map<String, dynamic> member,
  ) => [
    TextFormat.body("Club: ${club.clubName} · ${club.institutionName}"),
    AppSpacing.heightSmall,
    TextFormat.body("Miembro: ${_clubMemberName(member)}"),
    AppSpacing.heightSmall,
    TextFormat.bodySecondary(_describeClubMember(member)),
  ];

  // Formulario del reconocimiento del miembro elegido; se invalida si cambian la cuenta o el club.
  Widget _buildRecognitionForm(
    String key,
    Map<String, dynamic> member,
    GlobalKey<FormState> formKey,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        final club = _currentClub(key);
        if (club == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. No se registrará ningún reconocimiento.",
          );
        }
        // StatefulBuilder redibuja el formulario al elegir la decisión o al agregar y quitar evidencias.
        return StatefulBuilder(
          builder: (context, setFormState) => Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._buildRecognitionContext(club, member),
                if (_recognitionNotice != null) ...[
                  AppSpacing.heightSmall,
                  TextFormat.bodySecondary(_recognitionNotice!),
                ],
                AppSpacing.heightMedium,
                _buildOutcomeDropdown(
                  _recognitionOutcome,
                  (value) => setFormState(() => _recognitionOutcome = value),
                ),
                AppSpacing.heightMedium,
                InputTextFormart(
                  controller: _recognitionSummaryController,
                  labelText: "Resumen de experiencia previa",
                  hintText: "Experiencia que se reconoce",
                  maxLength: 2000,
                  maxLines: 5,
                  minLines: 2,
                  validator: (value) =>
                      GlobalValidator.validateRequiredMaxLength(value, 2000),
                ),
                AppSpacing.heightMedium,
                InputTextFormart(
                  controller: _recognitionReasonController,
                  labelText: "Motivo de la decisión",
                  hintText: "Por qué se aprueba o se rechaza",
                  maxLength: 1000,
                  maxLines: 4,
                  minLines: 1,
                  validator: (value) =>
                      GlobalValidator.validateRequiredMaxLength(value, 1000),
                ),
                AppSpacing.heightMedium,
                ..._buildEvidenceFields(_recognitionEvidence, setFormState),
              ],
            ),
          ),
        );
      },
    );
  }

  // Resumen del reconocimiento que se enviará; se invalida si cambian la cuenta o el club.
  Widget _buildRecognitionSummary(
    String key,
    Map<String, dynamic> member,
    Map<String, dynamic> recognition,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        final club = _currentClub(key);
        if (club == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. No se registrará ningún reconocimiento.",
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ..._buildRecognitionContext(club, member),
            AppSpacing.heightMedium,
            TextFormat.body(
              "Decisión: ${_decisionOutcomeLabels[recognition['outcome']]}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Resumen de experiencia: ${recognition['experienceSummary']}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body("Motivo: ${recognition['reason']}"),
            AppSpacing.heightMedium,
            ..._buildEvidenceSummary(
              recognition['evidence'] as List<Map<String, dynamic>>,
            ),
            AppSpacing.heightMedium,
            TextFormat.bodySecondary(
              "Se registrará esta decisión para este miembro.",
            ),
          ],
        );
      },
    );
  }

  // Resultado confirmado por el servidor; la condición se muestra tal cual, sin deducirla.
  Widget _buildRecognitionResult(
    String key,
    Map<String, dynamic> member,
    Map<String, dynamic> result,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        final club = _currentClub(key);
        if (club == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. El resultado ya no está disponible.",
          );
        }
        final outcome = result['outcome'] as String;
        final email = member['email'];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Contexto sin la condición del listado: la condición vigente es la confirmada.
            TextFormat.body("Club: ${club.clubName} · ${club.institutionName}"),
            AppSpacing.heightSmall,
            TextFormat.body("Miembro: ${_clubMemberName(member)}"),
            if (email is String && email.isNotEmpty) ...[
              AppSpacing.heightSmall,
              TextFormat.body("Correo: $email"),
            ],
            AppSpacing.heightMedium,
            TextFormat.body(
              "Decisión registrada: ${_decisionResultLabels[outcome] ?? outcome}",
            ),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Condición del participante: ${_conditionLabel(result['memberCondition'])}",
            ),
            if (result['replayed'] == true) ...[
              AppSpacing.heightSmall,
              TextFormat.bodySecondary(
                "El servidor indicó que esta solicitud ya se había procesado.",
              ),
            ],
            AppSpacing.heightMedium,
            TextFormat.bodySecondary(
              "Datos devueltos por el servidor al registrar el reconocimiento.",
            ),
          ],
        );
      },
    );
  }

  // Historial de cambios de condición tal como lo devuelve el servidor; no se agregan eventos.
  Widget _buildHistory(
    String key,
    Map<String, dynamic> member,
    Map<String, dynamic> history,
  ) {
    return Consumer(
      builder: (context, consumerRef, _) {
        consumerRef.watch(authProvider);
        consumerRef.watch(workspaceProvider);
        if (_currentClub(key) == null) {
          return TextFormat.bodySecondary(
            "La sesión o el club cambiaron. El historial ya no está disponible.",
          );
        }
        final events = (history['events'] as List).cast<Map<String, dynamic>>();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormat.body("Miembro: ${_clubMemberName(member)}"),
            AppSpacing.heightSmall,
            TextFormat.body(
              "Condición actual: ${_conditionLabel(history['memberCondition'])}",
            ),
            AppSpacing.heightMedium,
            if (events.isEmpty)
              TextFormat.bodySecondary("Sin cambios de condición registrados."),
            for (final event in events) ...[
              ContainerFormat(
                children: [
                  TextFormat.body(
                    "Fecha: ${_formatInstant(event['occurredAt'])}",
                  ),
                  AppSpacing.heightSmall,
                  TextFormat.body(
                    "Condición anterior: ${event['previousCondition'] == null ? 'Sin condición anterior' : _conditionLabel(event['previousCondition'])}",
                  ),
                  AppSpacing.heightSmall,
                  TextFormat.body(
                    "Condición nueva: ${_conditionLabel(event['newCondition'])}",
                  ),
                  AppSpacing.heightSmall,
                  TextFormat.body(
                    "Método: ${_transitionMethodLabels[event['transitionMethod']] ?? 'Método no reconocido (${event['transitionMethod']})'}",
                  ),
                  if (event['reason'] is String &&
                      (event['reason'] as String).trim().isNotEmpty) ...[
                    AppSpacing.heightSmall,
                    TextFormat.body("Motivo: ${event['reason']}"),
                  ],
                ],
              ),
              AppSpacing.heightSmall,
            ],
            AppSpacing.heightSmall,
            TextFormat.bodySecondary(
              "Historial de cambios de condición; no incluye necesariamente todas las decisiones.",
            ),
          ],
        );
      },
    );
  }
}
