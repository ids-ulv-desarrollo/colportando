part of 'trainings_screen.dart';

// Construcción visual del formulario de programas y del pase de lista; el estado se gestiona en el State.
extension _TrainingsScreenForms on _TrainingsScreenState {
  // Tarjeta de la capacitación con el pase de lista integrado; sin onPressed para no abrir el detalle.
  Widget _buildAttendance() {
    final program = _attendanceProgram!;
    final flowKey = _attendanceFlowKey!;
    final session = _selectedSession(flowKey);
    final knownSessions = _sessions[flowKey]?.values.toList() ?? const [];
    final hasVersion = _versionId(program) != null;
    final isBusy = _attendanceBusy != null;
    final sessionId = session?['sessionId'];
    final attendedCount = _attended
        .where((key) => key.startsWith('$sessionId|'))
        .length;
    final pendingCount = _pendingAttendance
        .where((key) => key.startsWith('$sessionId|'))
        .length;
    return ContainerFormat(
      children: [
        // Mismo encabezado que ContainerListTile: nombre, código y estado.
        ListTile(
          leading: const IconFormat(icon: AppIcon.capacitaciones),
          title: TextFormat.subtitle(program['name'] as String),
          subtitle: _buildProgramSubtitle(program),
          contentPadding: AppSpacing.paddingSymetric8_0,
          // Flecha de estado expandido; al pulsarla cierra el pase de lista con el callback existente.
          trailing: ButtonFormat.icon(
            icon: AppIcon.arrowUp,
            onPressed: _cancelAttendance,
          ),
        ),
        AppSpacing.heightSmall,
        if (_attendanceNotice != null) ...[
          TextFormat.bodySecondary(_attendanceNotice!),
          AppSpacing.heightSmall,
        ],
        // Selector mínimo entre las sesiones creadas durante este uso de la pantalla.
        if (hasVersion && knownSessions.isNotEmpty) ...[
          DropdownFormat<String>(
            labelText: "Sesión",
            hintText: "Selecciona una sesión",
            prefixIcon: AppIcon.calendar,
            value: sessionId as String?,
            items: knownSessions
                .map(
                  (known) => DropdownMenuItem(
                    value: known['sessionId'] as String,
                    child: TextFormat.body(
                      "${known['title']} · ${_sessionStatusLabels[known['status']] ?? known['status']}",
                    ),
                  ),
                )
                .toList(),
            // Bloquea el cambio de sesión mientras hay una operación en curso.
            onChanged: isBusy ? null : _handleSessionChanged,
          ),
          AppSpacing.heightSmall,
          TextFormat.bodySecondary("Sesiones creadas."),
          AppSpacing.heightMedium,
        ],
        if (!hasVersion)
          TextFormat.bodySecondary(
            "Esta capacitación no tiene una versión activa, por lo que no se puede iniciar una sesión.",
          )
        else if (session == null) ...[
          // Sección del formulario con el fondo de la pantalla para diferenciarla de la tarjeta.
          ContainerFormat(
            color: Theme.of(context).scaffoldBackgroundColor,
            children: [
              TextFormat.body("Añadir Nueva Sesión"),
              AppSpacing.heightMedium,
              InputTextFormart(
                controller: _sessionTitleController,
                labelText: "Título de la sesión",
                hintText: "Ej. Sesión de formación",
                maxLength: 180,
                validator: GlobalValidator.validateRequired,
                prefixIcon: AppIcon.edit,
              ),
              AppSpacing.heightMedium,
              InputTextFormart(
                controller: _sessionStartsController,
                labelText: "Fecha de Inicio",
                hintText: "AAAA-MM-DD HH:mm",
                maxLength: 16,
                keyboardType: TextInputType.datetime,
                validator: GlobalValidator.validateDateTime,
                suffixIcon: ButtonFormat.icon(
                  icon: AppIcon.calendar,
                  onPressed: () => _selectDateTime(_sessionStartsController),
                ),
              ),
              AppSpacing.heightMedium,
              InputTextFormart(
                controller: _sessionEndsController,
                labelText: "Fecha de Fin",
                hintText: "AAAA-MM-DD HH:mm",
                maxLength: 16,
                keyboardType: TextInputType.datetime,
                validator: (value) => GlobalValidator.validateEndDateTime(
                  value,
                  _sessionStartsController.text,
                ),
                suffixIcon: ButtonFormat.icon(
                  icon: AppIcon.calendar,
                  onPressed: () => _selectDateTime(_sessionEndsController),
                ),
              ),
            ],
          ),
          AppSpacing.heightMedium,
          Row(
            children: [
              Expanded(
                child: ButtonFormat.secondary(
                  label: "Cancelar",
                  onPressed: _cancelAttendance,
                ),
              ),
              AppSpacing.widthMedium,
              Expanded(
                child: ButtonFormat.primary(
                  label: "Guardar",
                  formKey: _formKey,
                  isLoading: isBusy,
                  onPressed: _handleCreateSession,
                ),
              ),
            ],
          ),
        ] else ...[
          // Resumen de la sesión con el fondo de la pantalla para diferenciarlo de la tarjeta.
          ContainerFormat(
            color: Theme.of(context).scaffoldBackgroundColor,
            children: [
              TextFormat.subtitle("Sesión: ${session['title']}"),
              AppSpacing.heightSmall,
              Row(
                children: [
                  AppIcon.calendar,
                  AppSpacing.widthSmall,
                  Expanded(
                    child: TextFormat.body(
                      _formatSchedule(session['startsAt'], session['endsAt']),
                    ),
                  ),
                ],
              ),
              AppSpacing.heightSmall,
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  TextFormat.body("Estado:"),
                  _buildSessionStatus(session['status']),
                ],
              ),
              AppSpacing.heightSmall,
              Row(
                children: [
                  AppIcon.grupos,
                  AppSpacing.widthSmall,
                  Expanded(
                    child: TextFormat.body(
                      "Asistencias registradas: $attendedCount",
                    ),
                  ),
                ],
              ),
              AppSpacing.heightSmall,
              TextFormat.bodySecondary(
                "Asistencias confirmadas en esta sesión.",
              ),
            ],
          ),
          AppSpacing.heightMedium,
          if (session['status'] == 'OPEN') ...[
            if (pendingCount > 0) ...[
              TextFormat.bodySecondary(
                "Asistencias sin confirmar en esta sesión: $pendingCount.",
              ),
              ButtonFormat.text(
                label: "Reintentar asistencia",
                isLoading: isBusy,
                onPressed: _handleRetryAttendance,
              ),
            ],
            ButtonFormat.primary(
              icon: AppIcon.camera,
              label: "Escanear QR",
              isLoading: isBusy,
              onPressed: _handleScanAttendance,
            ),
            AppSpacing.heightSmall,
            Row(
              children: [
                Expanded(
                  child: ButtonFormat.secondary(
                    icon: AppIcon.person,
                    label: "Aspirantes",
                    isLoading: isBusy,
                    onPressed: _handleSelectMember,
                  ),
                ),
                AppSpacing.widthSmall,
                // Expanded limita el ancho: el tema de OutlinedButton pide ancho mínimo infinito.
                Expanded(
                  // Mientras hay una operación en curso se muestra deshabilitado en lugar del menú.
                  child: isBusy
                      ? ButtonFormat.secondary(
                          label: "Más opciones",
                          isLoading: true,
                          onPressed: () {},
                        )
                      // PopupMenuButton llama a onSelected después de cerrar el menú.
                      : MenuButtonFormat(
                          items: [
                            MenuItemModel(
                              value: 'progress',
                              icon: AppIcon.participaciones,
                              text: "Consultar progreso",
                            ),
                            MenuItemModel(
                              value: 'close',
                              icon: AppIcon.cancel,
                              text: "Finalizar sesión",
                            ),
                          ],
                          onSelected: (value) => value == 'close'
                              ? _handleCloseSession()
                              : _handleProgress(),
                          // El botón solo es visual; AbsorbPointer cede el toque al menú.
                          child: AbsorbPointer(
                            child: ButtonFormat.secondary(
                              icon: AppIcon.moreHoriz,
                              label: "Más opciones",
                              onPressed: () {},
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ] else ...[
            TextFormat.bodySecondary(
              "Esta sesión no está abierta. No se pueden registrar más asistencias.",
            ),
            // Con la sesión cerrada se sigue pudiendo consultar el progreso.
            ButtonFormat.text(
              label: "Consultar progreso",
              isLoading: isBusy,
              onPressed: _handleProgress,
            ),
          ],
          if (_progressRetryMembershipId != null) ...[
            TextFormat.bodySecondary("No se pudo consultar el progreso."),
            ButtonFormat.text(
              label: "Reintentar consulta de progreso",
              isLoading: isBusy,
              onPressed: _handleRetryProgress,
            ),
          ],
          // Otra sesión de la misma versión; reutiliza las inscripciones conocidas.
          ButtonFormat.text(
            label: "Nueva sesión",
            isLoading: isBusy,
            onPressed: _startNewSession,
          ),
        ],
        if (!hasVersion || session != null) ...[
          ButtonFormat.secondary(
            label: "Ocultar pase de lista",
            onPressed: _cancelAttendance,
          ),
        ],
      ],
    );
  }

  // Código y estado de la capacitación; ACTIVE se muestra como "Activo" con un indicador del color primario.
  Widget _buildProgramSubtitle(Map<String, dynamic> program) {
    final primary = Theme.of(context).colorScheme.primary;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        TextFormat.bodySecondary("${program['code']} ·"),
        if (program['status'] == 'ACTIVE') ...[
          Icon(Icons.circle, size: 8, color: primary),
          TextFormat.bodySecondary("Activo", color: primary),
        ] else
          TextFormat.bodySecondary("${program['status']}"),
      ],
    );
  }

  static const _sessionStatusLabels = {
    'OPEN': "Abierta",
    'CLOSED': "Cerrada",
    'CANCELLED': "Cancelada",
  };

  // Estado de la sesión con indicador de color: abierta en primario, cancelada en error y cerrada en secundario.
  Widget _buildSessionStatus(Object? status) {
    final color = switch (status) {
      'OPEN' => AppColor.primary,
      'CANCELLED' => AppColor.error,
      _ => Theme.of(context).hintColor,
    };
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        TextFormat.body(
          _sessionStatusLabels[status] ?? "$status",
          color: color,
        ),
      ],
    );
  }

  // Horario en hora local: una fecha con dos horas si es el mismo día, o ambas fechas si cambia de día.
  String _formatSchedule(Object? startsAt, Object? endsAt) {
    final start = startsAt is String
        ? DateTime.tryParse(startsAt)?.toLocal()
        : null;
    final end = endsAt is String ? DateTime.tryParse(endsAt)?.toLocal() : null;
    if (start == null || end == null) {
      return "${_formatInstant(startsAt)} a ${_formatInstant(endsAt)}";
    }
    if (_formatDate(start) != _formatDate(end)) {
      return "${_formatDateTime(start)} a ${_formatDateTime(end)}";
    }
    return "${_formatDate(start)}, ${_formatDateTime(start).substring(11)} a ${_formatDateTime(end).substring(11)}";
  }

  // Formulario de creación con el club activo como contexto.
  Widget _buildForm(WorkspaceClub club, bool isSubmitting) => ContainerFormat(
    children: [
      TextFormat.subtitle("Nueva capacitación"),
      AppSpacing.heightSmall,
      TextFormat.bodySecondary(
        "Club: ${club.clubName} · ${club.institutionName}",
      ),
      AppSpacing.heightMedium,
      InputTextFormart(
        controller: _codeController,
        labelText: "Código de la Capacitación",
        hintText: "Ej. LIDERES-2026",
        maxLength: 60,
        validator: GlobalValidator.validateTrainingCode,
      ),
      AppSpacing.heightMedium,
      InputTextFormart(
        controller: _nameController,
        labelText: "Nombre de la capacitación",
        hintText: "Ej. Formación de líderes",
        maxLength: 180,
        validator: GlobalValidator.validateRequired,
      ),
      AppSpacing.heightMedium,
      InputTextFormart(
        controller: _versionController,
        labelText: "Versión",
        hintText: "Ej. v1",
        maxLength: 120,
        validator: GlobalValidator.validateRequired,
      ),
      AppSpacing.heightMedium,
      InputTextFormart(
        controller: _startsOnController,
        labelText: "Fecha de inicio (opcional)",
        hintText: "AAAA-MM-DD",
        maxLength: 10,
        keyboardType: TextInputType.datetime,
        validator: GlobalValidator.validateOptionalDate,
        suffixIcon: ButtonFormat.icon(
          icon: AppIcon.calendar,
          onPressed: () => _selectDate(_startsOnController),
        ),
      ),
      AppSpacing.heightMedium,
      InputTextFormart(
        controller: _endsOnController,
        labelText: "Fecha de fin (opcional)",
        hintText: "AAAA-MM-DD",
        maxLength: 10,
        keyboardType: TextInputType.datetime,
        validator: (value) =>
            GlobalValidator.validateEndDate(value, _startsOnController.text),
        suffixIcon: ButtonFormat.icon(
          icon: AppIcon.calendar,
          onPressed: () => _selectDate(_endsOnController),
        ),
      ),
      AppSpacing.heightMedium,
      Row(
        children: [
          Expanded(
            child: ButtonFormat.secondary(
              label: "Cancelar",
              onPressed: _cancelForm,
            ),
          ),
          AppSpacing.widthMedium,
          Expanded(
            child: ButtonFormat.primary(
              label: "Guardar",
              formKey: _formKey,
              isLoading: isSubmitting,
              onPressed: _handleCreateProgram,
            ),
          ),
        ],
      ),
    ],
  );

  // Acciones por membresía con su carga y su último aviso; la autorización la decide el backend.
  List<Widget> _buildMemberActions() {
    final isBusy = _memberBusy != null;
    final notice = _memberNotice;
    return [
      ButtonFormat.text(
        label: "Reconocer experiencia previa",
        isLoading: isBusy,
        onPressed: () => _handleMemberAction('recognition'),
      ),
      ButtonFormat.text(
        label: "Consultar historial de condición",
        isLoading: isBusy,
        onPressed: () => _handleMemberAction('history'),
      ),
      if (_memberBusyLabel != null) ...[
        AppSpacing.heightSmall,
        Row(
          children: [
            const CircularLoading(),
            AppSpacing.widthSmall,
            Expanded(child: TextFormat.bodySecondary(_memberBusyLabel!)),
          ],
        ),
      ],
      // El aviso solo pertenece a la cuenta y el club en que se produjo.
      if (notice != null && notice.key == _sessionContextKey()) ...[
        AppSpacing.heightSmall,
        TextFormat.bodySecondary(notice.message),
        ButtonFormat.text(
          label: notice.member != null
              ? "Reintentar consulta de historial"
              : "Reintentar listado de membresías",
          isLoading: isBusy,
          onPressed: _handleMemberRetry,
        ),
      ],
      AppSpacing.heightMedium,
    ];
  }
}
