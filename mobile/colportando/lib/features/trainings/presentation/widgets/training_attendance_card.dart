import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/button_format.dart';
import 'package:colportando/core/widgets/date_picker_format.dart';
import 'package:colportando/core/widgets/dropdown_format.dart';
import 'package:colportando/core/widgets/input_text_formart.dart';
import 'package:colportando/core/widgets/qr_scanner_format.dart';
import 'package:colportando/core/widgets/snackbar_format.dart';
import 'package:colportando/core/widgets/state_format.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:colportando/features/trainings/presentation/riverpod/training_riverpod.dart';
import 'package:colportando/features/trainings/presentation/widgets/training_sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Contenido del pase de lista, sesiones, escaneo QR y seguimiento de inscritos.
class TrainingAttendanceCard extends ConsumerStatefulWidget {
  final String clubId;
  final Map<String, dynamic> program;

  const TrainingAttendanceCard({
    super.key,
    required this.clubId,
    required this.program,
  });

  @override
  ConsumerState<TrainingAttendanceCard> createState() =>
      _TrainingAttendanceCardState();
}

class _TrainingAttendanceCardState
    extends ConsumerState<TrainingAttendanceCard> {
  final _sessionFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _startsController = TextEditingController();
  final _endsController = TextEditingController();
  final Map<String, String> _memberNames = {};

  String get _versionId => widget.program['activeVersionId']?.toString() ?? '';

  @override
  void dispose() {
    _titleController.dispose();
    _startsController.dispose();
    _endsController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime(TextEditingController controller) async {
    final date = await const DatePickerFormat().show(context);
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;

    controller.text = GlobalFormatDate.toDateTime(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  Future<void> _createSession() async {
    if (!(_sessionFormKey.currentState?.validate() ?? false)) return;
    final startsAt = GlobalValidator.parseLocalDateTime(_startsController.text);
    final endsAt = GlobalValidator.parseLocalDateTime(_endsController.text);
    if (startsAt == null || endsAt == null) return;

    final created = await ref
        .read(trainingProvider.notifier)
        .createSession(
          versionId: _versionId,
          title: _titleController.text.trim(),
          startsAt: startsAt.toUtc().toIso8601String(),
          endsAt: endsAt.toUtc().toIso8601String(),
        );

    if (created != null && mounted) {
      _titleController.clear();
      _startsController.clear();
      _endsController.clear();
      SnackBarFormat().show(context, 'Sesión creada.');
    }
  }

  Future<void> _closeSession(String sessionId) async {
    final updated = await ref
        .read(trainingProvider.notifier)
        .changeSessionStatus(
          versionId: _versionId,
          sessionId: sessionId,
          status: 'CLOSED',
        );
    if (updated != null && mounted) {
      SnackBarFormat().show(context, 'Sesión cerrada.');
    }
  }

  Future<void> _registerAttendance({
    required String sessionId,
    required String membershipId,
    String? memberName,
  }) async {
    if (memberName != null) {
      _memberNames[membershipId] = memberName;
    }

    final targetName = memberName ?? _memberNames[membershipId];
    final state = ref.read(trainingProvider);
    if (state.attendedBySession[sessionId]?.contains(membershipId) == true) {
      SnackBarFormat().show(
        context,
        targetName != null
            ? 'La asistencia de $targetName ya fue registrada en esta sesión.'
            : 'La asistencia de este participante ya se registró en esta sesión.',
      );
      return;
    }

    var enrollmentId = state.enrollmentsByKey['$_versionId|$membershipId'];
    if (enrollmentId == null) {
      final enrollment = await ref
          .read(trainingProvider.notifier)
          .createEnrollment(
            versionId: _versionId,
            membershipId: membershipId,
          );
      enrollmentId = enrollment?['enrollmentId']?.toString();
      if (enrollmentId == null || enrollmentId.isEmpty || !mounted) return;
    }

    final recorded = await ref
        .read(trainingProvider.notifier)
        .recordAttendance(
          sessionId: sessionId,
          membershipId: membershipId,
          enrollmentId: enrollmentId,
          attendanceStatus: 'PRESENT',
        );
    if (recorded != null && mounted) {
      SnackBarFormat().show(
        context,
        targetName != null
            ? 'Asistencia manual registrada para $targetName.'
            : 'Asistencia registrada por QR.',
      );
    }
  }

  Future<void> _scanQr(String sessionId) async {
    final code = await const QrScannerFormat(
      title: 'Escanear QR',
      label: 'Escanea el código QR del participante',
    ).show(context);
    if (code == null || !mounted) return;

    final membershipId = code.trim();
    if (GlobalValidator.validateUuid(membershipId) != null) {
      SnackBarFormat().show(
        context,
        'El código QR escaneado no es un identificador válido.',
        isError: true,
      );
      return;
    }

    await _registerAttendance(sessionId: sessionId, membershipId: membershipId);
  }

  Future<void> _pickMember(String sessionId) async {
    final member = await showClubMemberPickerSheet(
      context,
      ref,
      widget.clubId,
      onlyAspirants: true,
    );
    if (member == null || !mounted) return;
    final membershipId = member['membershipId']?.toString() ?? '';
    if (membershipId.isEmpty) return;

    await _registerAttendance(
      sessionId: sessionId,
      membershipId: membershipId,
      memberName: describeTrainingMember(member),
    );
  }

  Future<void> _showProgress(String membershipId, String enrollmentId) async {
    final progress = await ref
        .read(trainingProvider.notifier)
        .getProgress(enrollmentId: enrollmentId);
    if (progress == null || !mounted) return;

    await showTrainingProgressSheet(
      context,
      progress,
      _memberNames[membershipId] ?? membershipId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final isLoading = state.isLoading;
    final errorMessage = state.errorMessage;
    final sessions = state.sessionsByVersion[_versionId] ?? const [];
    final selectedSessionId = state.selectedSessionIdByVersion[_versionId];
    final currentSession = sessions
        .where((s) => s['sessionId'] == selectedSessionId)
        .firstOrNull;
    final sessionId = currentSession?['sessionId']?.toString();
    final sessionStatus = currentSession?['status']?.toString() ?? '';
    final isOpen = sessionStatus == 'OPEN';
    final pendingIds = sessionId == null
        ? const <String>{}
        : (state.pendingAttendanceBySession[sessionId] ?? const <String>{});
    final attendedCount = sessionId == null
        ? 0
        : (state.attendedBySession[sessionId]?.length ?? 0);

    final prefix = '$_versionId|';
    final enrollments = state.enrollmentsByKey.entries
        .where((e) => e.key.startsWith(prefix))
        .map((e) => MapEntry(e.key.substring(prefix.length), e.value))
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormat.bodySecondary(
          'Versión: ${widget.program['activeVersionLabel'] ?? 'Sin versión'}',
        ),
        AppSpacing.heightMedium,
        if (errorMessage != null && errorMessage.isNotEmpty) ...[
          TextFormat.bodySecondary(errorMessage, color: AppColor.error),
          AppSpacing.heightSmall,
        ],
        if (sessions.isNotEmpty) ...[
          DropdownFormat<String>(
            value: selectedSessionId,
            labelText: 'Sesión activa en memoria',
            items: [
              for (final session in sessions)
                DropdownMenuItem(
                  value: session['sessionId']?.toString(),
                  child: TextFormat.body(
                    '${session['title'] ?? 'Sesión'} · ${GlobalLabels.translate(session['status'])}',
                  ),
                ),
            ],
            onChanged: isLoading
                ? null
                : (value) => ref
                      .read(trainingProvider.notifier)
                      .selectSession(_versionId, value),
          ),
          AppSpacing.heightSmall,
          if (currentSession != null)
            ButtonFormat.text(
              label: 'Crear otra sesión',
              onPressed: () => ref
                  .read(trainingProvider.notifier)
                  .selectSession(_versionId, null),
            ),
          AppSpacing.heightSmall,
        ],
        if (currentSession == null)
          Form(
            key: _sessionFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormat.subtitle('Nueva sesión'),
                AppSpacing.heightSmall,
                InputTextFormart(
                  controller: _titleController,
                  labelText: 'Título de la sesión',
                  hintText: 'Ej. Sesión 1: Inducción',
                  maxLength: 100,
                  validator: (v) =>
                      GlobalValidator.validateRequiredMaxLength(v, 100),
                ),
                AppSpacing.heightMedium,
                InkWell(
                  onTap: isLoading
                      ? null
                      : () => _selectDateTime(_startsController),
                  child: AbsorbPointer(
                    child: InputTextFormart(
                      controller: _startsController,
                      labelText: 'Inicio',
                      hintText: 'YYYY-MM-DD HH:mm',
                      prefixIcon: AppIcon.calendar,
                      maxLength: 16,
                      validator: GlobalValidator.validateDateTime,
                    ),
                  ),
                ),
                AppSpacing.heightMedium,
                InkWell(
                  onTap: isLoading
                      ? null
                      : () => _selectDateTime(_endsController),
                  child: AbsorbPointer(
                    child: InputTextFormart(
                      controller: _endsController,
                      labelText: 'Fin',
                      hintText: 'YYYY-MM-DD HH:mm',
                      prefixIcon: AppIcon.calendar,
                      maxLength: 16,
                      validator: (v) => GlobalValidator.validateEndDateTime(
                        v,
                        _startsController.text,
                      ),
                    ),
                  ),
                ),
                AppSpacing.heightMedium,
                ButtonFormat.primary(
                  label: 'Crear sesión',
                  formKey: _sessionFormKey,
                  isLoading: isLoading,
                  onPressed: _createSession,
                ),
              ],
            ),
          )
        else ...[
          StateFormat(
            code: currentSession['title']?.toString(),
            status: sessionStatus,
            label: GlobalLabels.translate(sessionStatus),
            primaryStatus: 'OPEN',
            secondaryStatus: 'CLOSED',
            tertiaryStatus: 'CANCELLED',
          ),
          AppSpacing.heightSmall,
          TextFormat.bodySecondary(
            '${GlobalFormatDate.formatIsoDateTime(currentSession['startsAt'])} - ${GlobalFormatDate.formatIsoDateTime(currentSession['endsAt'])}',
          ),
          TextFormat.label('Asistencias registradas en sesión: $attendedCount'),
          AppSpacing.heightMedium,
          if (isOpen && sessionId != null) ...[
            ButtonFormat.primary(
              label: 'Escanear QR de participante',
              icon: AppIcon.camera,
              isLoading: isLoading,
              onPressed: () => _scanQr(sessionId),
            ),
            AppSpacing.heightSmall,
            ButtonFormat.secondary(
              label: 'Pasar lista manual',
              icon: AppIcon.person,
              isLoading: isLoading,
              onPressed: () => _pickMember(sessionId),
            ),
            AppSpacing.heightSmall,
            if (pendingIds.isNotEmpty) ...[
              ButtonFormat.secondary(
                label: 'Reintentar asistencia pendiente',
                isLoading: isLoading,
                onPressed: () {
                  final membershipId = pendingIds.first;
                  _registerAttendance(
                    sessionId: sessionId,
                    membershipId: membershipId,
                  );
                },
              ),
              AppSpacing.heightSmall,
            ],
            ButtonFormat.secondary(
              label: 'Cerrar sesión',
              isLoading: isLoading,
              onPressed: () => _closeSession(sessionId),
            ),
          ],
        ],
        if (enrollments.isNotEmpty) ...[
          AppSpacing.heightMedium,
          TextFormat.subtitle('Inscritos en esta sesión'),
          AppSpacing.heightSmall,
          for (final entry in enrollments) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormat.body(_memberNames[entry.key] ?? entry.key),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ButtonFormat.text(
                      label: 'Progreso',
                      onPressed: () => _showProgress(entry.key, entry.value),
                    ),
                    ButtonFormat.text(
                      label: 'Promover',
                      onPressed: () => showPromotionDecisionSheet(
                        context,
                        ref,
                        enrollmentId: entry.value,
                        memberName: _memberNames[entry.key] ?? entry.key,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            AppSpacing.heightSmall,
          ],
        ],
      ],
    );
  }
}
