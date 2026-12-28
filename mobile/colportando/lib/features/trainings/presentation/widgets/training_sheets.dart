import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_format_date.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/display/avatar_format.dart';
import 'package:colportando/core/widgets/overlays/bottom_sheet_format.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/display/filter_chip_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_format.dart';
import 'package:colportando/core/widgets/layout/list_view_format.dart';
import 'package:colportando/core/widgets/display/qr_generator_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/trainings/domain/entities/training_progress.dart';
import 'package:colportando/features/trainings/presentation/riverpod/training_riverpod.dart';
import 'package:colportando/features/trainings/presentation/widgets/training_attendance_card.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Obtiene el nombre visible o correo de una membresía del club.
String describeTrainingMember(Map<String, dynamic> member) {
  final displayName = member['displayName']?.toString().trim();
  if (displayName != null && displayName.isNotEmpty) return displayName;
  final email = member['email']?.toString().trim();
  if (email != null && email.isNotEmpty) return email;
  return member['membershipId']?.toString() ?? 'Miembro';
}

// Muestra el detalle de un programa de capacitación y devuelve la acción elegida.
Future<String?> showTrainingProgramDetailSheet(
  BuildContext context,
  Map<String, dynamic> program,
  String? membershipId, {
  bool canManage = false,
}) {
  final status = program['status']?.toString() ?? '';
  final versionId = program['activeVersionId']?.toString() ?? '';
  final startsOn = program['startsOn']?.toString();
  final endsOn = program['endsOn']?.toString();
  final hasDates =
      (startsOn != null && startsOn.isNotEmpty) ||
      (endsOn != null && endsOn.isNotEmpty);
  final canOperate = versionId.isNotEmpty;

  return BottomSheetFormat.content(
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StateFormat(
          code: program['code']?.toString(),
          status: status,
          label: GlobalLabels.translate(status),
          primaryStatus: 'ACTIVE',
          secondaryStatus: 'CLOSED',
          tertiaryStatus: 'ARCHIVED',
        ),
        AppSpacing.heightSmall,
        TextFormat.bodySecondary(
          'Versión: ${program['activeVersionLabel'] ?? 'Sin versión'}',
        ),
        if (hasDates)
          TextFormat.bodySecondary(
            'Vigencia: ${startsOn ?? 'Sin inicio'} - ${endsOn ?? 'Sin fin'}',
          ),
        AppSpacing.heightMedium,
        if (membershipId != null) ...[
          ButtonFormat.primary(
            label: 'Ver mi QR de asistencia',
            icon: AppIcon.qr,
            onPressed: () => Navigator.pop(context, 'qr'),
          ),
          AppSpacing.heightSmall,
        ],
        if (canManage && canOperate) ...[
          ButtonFormat.primary(
            label: 'Pase de lista',
            icon: AppIcon.participations,
            onPressed: () => Navigator.pop(context, 'attendance'),
          ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Criterios de promoción',
            icon: AppIcon.criteria,
            onPressed: () => Navigator.pop(context, 'criteria'),
          ),
          AppSpacing.heightSmall,
        ] else if (canManage)
          TextFormat.bodySecondary(
            'Este programa no tiene una versión activa configurable.',
          ),
        ButtonFormat.secondary(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
    title: program['name']?.toString() ?? 'Programa',
  ).show<String>(context);
}

// Abre el pase de lista dentro de un BottomSheet consistente con el resto de acciones.
Future<void> showTrainingAttendanceSheet(
  BuildContext context,
  WidgetRef ref, {
  required String clubId,
  required Map<String, dynamic> program,
}) {
  ref.read(trainingProvider.notifier).clearError();
  return BottomSheetFormat.content(
    TrainingAttendanceCard(clubId: clubId, program: program),
    title: program['name']?.toString() ?? 'Pase de lista',
  ).show<void>(context);
}

// Muestra el código QR de la membresía actual del usuario en un BottomSheet.
Future<void> showTrainingQrSheet(BuildContext context, String membershipId) {
  return BottomSheetFormat.content(
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QrGeneratorFormat(
          data: membershipId,
          title: 'Asistencia a capacitación',
          subtitle:
              'Muestra este código al coordinador para registrar tu asistencia.',
        ),
        AppSpacing.heightMedium,
        ButtonFormat.secondary(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
    title: 'Mi código QR',
  ).show<void>(context);
}

// Muestra un selector de miembros del club y devuelve el miembro elegido.
Future<Map<String, dynamic>?> showClubMemberPickerSheet(
  BuildContext context,
  WidgetRef ref,
  String clubId, {
  bool onlyAspirants = false,
}) async {
  final response = await ref
      .read(workspaceProvider.notifier)
      .listClubMemberships(clubId: clubId);
  if (!context.mounted) return null;

  final rawItems = response?['items'];
  if (rawItems is! List) {
    SnackBarFormat().show(
      context,
      ref.read(workspaceProvider).errorMessage ??
          'Error al cargar las membresías.',
      isError: true,
    );
    return null;
  }

  final members = rawItems
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .where((member) {
        if (!onlyAspirants) return true;
        final condition =
            member['memberCondition']?.toString().trim().toUpperCase() ?? '';
        return condition == 'ASPIRANT';
      })
      .toList();

  return BottomSheetFormat.content(
    _ClubMemberPickerBody(members: members, onlyAspirants: onlyAspirants),
    title: 'Seleccionar participante',
  ).show<Map<String, dynamic>>(context);
}

// Contenido con buscador y filtros por condición para seleccionar un miembro del club.
class _ClubMemberPickerBody extends StatefulWidget {
  final List<Map<String, dynamic>> members;
  final bool onlyAspirants;

  const _ClubMemberPickerBody({
    required this.members,
    required this.onlyAspirants,
  });

  @override
  State<_ClubMemberPickerBody> createState() => _ClubMemberPickerBodyState();
}

class _ClubMemberPickerBodyState extends State<_ClubMemberPickerBody> {
  String _search = '';
  String _conditionFilter = 'Todos';

  @override
  Widget build(BuildContext context) {
    final allMembers = widget.members;
    final colportorsCount = allMembers
        .where(
          (m) =>
              (m['memberCondition'] ?? '').toString().toUpperCase() ==
              'COLPORTOR',
        )
        .length;
    final aspirantsCount = allMembers
        .where(
          (m) =>
              (m['memberCondition'] ?? '').toString().toUpperCase() ==
              'ASPIRANT',
        )
        .length;

    final filtered = allMembers.where((member) {
      final condition = (member['memberCondition'] ?? '')
          .toString()
          .toUpperCase();
      final matchesCondition =
          widget.onlyAspirants ||
          _conditionFilter == 'Todos' ||
          (_conditionFilter == 'Colportores' && condition == 'COLPORTOR') ||
          (_conditionFilter == 'Aspirantes' && condition == 'ASPIRANT');
      if (!matchesCondition) return false;
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      final name = describeTrainingMember(member).toLowerCase();
      final email = (member['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputTextFormart(
          hintText: 'Buscar participante',
          prefixIcon: AppIcon.search,
          maxLength: 50,
          onChanged: (value) => setState(() => _search = value.trim()),
        ),
        if (!widget.onlyAspirants) ...[
          AppSpacing.heightSmall,
          ListViewFormat(
            scrollDirection: Axis.horizontal,
            height: 38,
            itemCount: 3,
            itemBuilder: (_, index) {
              final options = [
                ('Todos', allMembers.length),
                ('Colportores', colportorsCount),
                ('Aspirantes', aspirantsCount),
              ];
              final (label, count) = options[index];
              return FilterChipFormat(
                label: label,
                count: count,
                isSelected: _conditionFilter == label,
                onSelected: (_) => setState(() => _conditionFilter = label),
              );
            },
          ),
        ],
        AppSpacing.heightSmall,
        ListViewFormat(
          itemCount: filtered.length,
          emptyMessage: widget.onlyAspirants
              ? 'No hay aspirantes disponibles en este club.'
              : 'No hay miembros que coincidan.',
          itemBuilder: (_, index) {
            final member = filtered[index];
            final condition = member['memberCondition']?.toString() ?? '';
            final email = member['email']?.toString() ?? '';
            final name = describeTrainingMember(member);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: AvatarFormat(name: name, size: 42),
                  title: TextFormat.subtitle(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (email.isNotEmpty && email != name)
                        TextFormat.bodySecondary(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (condition.isNotEmpty)
                        TextFormat.label(GlobalLabels.translate(condition)),
                    ],
                  ),
                  onTap: () => Navigator.pop(context, member),
                ),
                if (index < filtered.length - 1)
                  Divider(height: 1, color: AppColor.glassStroke(context)),
              ],
            );
          },
        ),
      ],
    );
  }
}

// Muestra el progreso factual de asistencia de un aspirante en un BottomSheet.
Future<void> showTrainingProgressSheet(
  BuildContext context,
  TrainingProgress progress,
  String memberName,
) {
  final rate = progress.attendanceRate;
  return BottomSheetFormat.content(
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StateFormat(
          code: 'Inscripción',
          status: progress.enrollmentStatus,
          label: GlobalLabels.translate(progress.enrollmentStatus),
          primaryStatus: 'ENROLLED',
          secondaryStatus: 'WITHDRAWN',
          tertiaryStatus: 'PENDING',
        ),
        AppSpacing.heightSmall,
        TextFormat.body(
          'Asistencias: ${progress.presentSessions} de ${progress.totalSessions} sesiones',
        ),
        TextFormat.body(
          'Porcentaje: ${rate != null ? '${rate.toStringAsFixed(1)}%' : 'Sin dato'}',
        ),
        AppSpacing.heightSmall,
        StateFormat(
          code: 'Elegibilidad',
          status: progress.eligibility,
          label: GlobalLabels.translate(progress.eligibility),
          primaryStatus: 'ELIGIBLE',
          secondaryStatus: 'NOT_ELIGIBLE',
          tertiaryStatus: 'NOT_EVALUATED',
        ),
        AppSpacing.heightMedium,
        ButtonFormat.secondary(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
    title: 'Progreso de $memberName',
  ).show<void>(context);
}

// Abre el formulario para configurar los criterios oficiales de promoción.
Future<void> showPromotionCriteriaSheet(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> program,
) {
  final versionId = program['activeVersionId']?.toString();
  if (versionId == null || versionId.isEmpty) return Future.value();

  ref.read(trainingProvider.notifier).clearError();
  return BottomSheetFormat.content(
    _PromotionCriteriaForm(versionId: versionId),
    title: 'Criterios de promoción',
  ).show<void>(context);
}

class _PromotionCriteriaForm extends ConsumerStatefulWidget {
  final String versionId;

  const _PromotionCriteriaForm({required this.versionId});

  @override
  ConsumerState<_PromotionCriteriaForm> createState() =>
      _PromotionCriteriaFormState();
}

class _PromotionCriteriaFormState
    extends ConsumerState<_PromotionCriteriaForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _sessionsCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _codesCtrl;

  @override
  void initState() {
    super.initState();
    final existing = ref
        .read(trainingProvider)
        .criteriaByVersion[widget.versionId];
    _sessionsCtrl = TextEditingController(
      text: existing?['minimumPresentSessions']?.toString() ?? '',
    );
    _rateCtrl = TextEditingController(
      text: existing?['minimumAttendanceRate']?.toString() ?? '',
    );
    final codes =
        (existing?['requiredEvidenceCodes'] as List?)?.join(', ') ?? '';
    _codesCtrl = TextEditingController(text: codes);
  }

  @override
  void dispose() {
    _sessionsCtrl.dispose();
    _rateCtrl.dispose();
    _codesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final minimumSessions = int.tryParse(_sessionsCtrl.text.trim());
    final minimumRate = double.tryParse(_rateCtrl.text.trim());
    final requiredCodes = GlobalValidator.parseEvidenceCodes(
      _codesCtrl.text,
    ).where((code) => code.isNotEmpty).toList();

    final criteria = <String, dynamic>{
      'minimumPresentSessions': ?minimumSessions,
      'minimumAttendanceRate': ?minimumRate,
      if (requiredCodes.isNotEmpty) 'requiredEvidenceCodes': requiredCodes,
    };

    final saved = await ref
        .read(trainingProvider.notifier)
        .configurePromotionCriteria(
          versionId: widget.versionId,
          criteria: criteria,
        );

    if (saved != null && mounted) {
      SnackBarFormat().show(context, 'Criterios de promoción guardados.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final isLoading = state.isLoading;
    final errorMessage = state.errorMessage;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null && errorMessage.isNotEmpty) ...[
            TextFormat.bodySecondary(errorMessage, color: AppColor.error),
            AppSpacing.heightSmall,
          ],
          InputTextFormart(
            controller: _sessionsCtrl,
            labelText: 'Sesiones mínimas requeridas',
            hintText: 'Ej. 4',
            keyboardType: TextInputType.number,
            maxLength: 5,
            validator: (value) =>
                GlobalValidator.validateRequired(value) ??
                GlobalValidator.validateOptionalPositiveInteger(value),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _rateCtrl,
            labelText: 'Porcentaje mínimo de asistencia',
            hintText: 'Ej. 80',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            maxLength: 6,
            validator: (value) =>
                GlobalValidator.validateRequired(value) ??
                GlobalValidator.validateOptionalPercentage(value),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _codesCtrl,
            labelText: 'Códigos de evidencia',
            hintText: 'Ej. EXAM_PASS, FIELD_PRACTICE',
            maxLength: 200,
            isRequired: false,
            validator: GlobalValidator.validateEvidenceCodes,
          ),
          AppSpacing.heightMedium,
          ButtonFormat.primary(
            label: 'Guardar criterios',
            formKey: _formKey,
            isLoading: isLoading,
            onPressed: _submit,
          ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Cancelar',
            isLoading: isLoading,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// Formulario modal para aprobar o rechazar la promoción de un inscrito.
Future<void> showPromotionDecisionSheet(
  BuildContext context,
  WidgetRef ref, {
  required String enrollmentId,
  required String memberName,
}) {
  ref.read(trainingProvider.notifier).clearError();
  return BottomSheetFormat.content(
    _PromotionDecisionForm(enrollmentId: enrollmentId),
    title: 'Decisión de promoción · $memberName',
  ).show<void>(context);
}

class _PromotionDecisionForm extends ConsumerStatefulWidget {
  final String enrollmentId;

  const _PromotionDecisionForm({required this.enrollmentId});

  @override
  ConsumerState<_PromotionDecisionForm> createState() =>
      _PromotionDecisionFormState();
}

class _PromotionDecisionFormState
    extends ConsumerState<_PromotionDecisionForm> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  String? _outcome = 'APPROVED';

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _codeCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  String _normalizeEvidenceCode(String raw) =>
      raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');

  String? _validateEvidenceCode(String? value) {
    final requiredError = GlobalValidator.validateRequiredMaxLength(value, 60);
    if (requiredError != null) return requiredError;
    final normalized = _normalizeEvidenceCode(value!);
    if (!RegExp(r'^[A-Z0-9_-]+$').hasMatch(normalized)) {
      return 'Usa solo letras, números, guiones o guion bajo.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _outcome == null) {
      return;
    }

    final evCode = _normalizeEvidenceCode(_codeCtrl.text);
    final evRef = _refCtrl.text.trim();

    final decided = await ref
        .read(trainingProvider.notifier)
        .decidePromotion(
          enrollmentId: widget.enrollmentId,
          outcome: _outcome!,
          reason: _reasonCtrl.text.trim(),
          evidence: [
            {'code': evCode, 'reference': evRef},
          ],
        );

    if (decided != null && mounted) {
      SnackBarFormat().show(context, 'Decisión de promoción registrada.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final isLoading = state.isLoading;
    final errorMessage = state.errorMessage;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null && errorMessage.isNotEmpty) ...[
            TextFormat.bodySecondary(errorMessage, color: AppColor.error),
            AppSpacing.heightSmall,
          ],
          DropdownFormat<String>(
            value: _outcome,
            labelText: 'Resolución',
            items: const [
              DropdownMenuItem(value: 'APPROVED', child: Text('Aprobar')),
              DropdownMenuItem(value: 'REJECTED', child: Text('Rechazar')),
            ],
            onChanged: isLoading
                ? null
                : (value) => setState(() => _outcome = value),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _reasonCtrl,
            labelText: 'Motivo',
            hintText: 'Motivo de la decisión',
            maxLength: 1000,
            maxLines: 3,
            validator: (v) =>
                GlobalValidator.validateRequiredMaxLength(v, 1000),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _codeCtrl,
            labelText: 'Código de evidencia',
            hintText: 'Ej. EVAL_FINAL',
            maxLength: 60,
            validator: _validateEvidenceCode,
          ),
          AppSpacing.heightSmall,
          InputTextFormart(
            controller: _refCtrl,
            labelText: 'Referencia de evidencia',
            hintText: 'Ej. Acta #12 o URL',
            maxLength: 500,
            validator: (v) => GlobalValidator.validateRequiredMaxLength(v, 500),
          ),
          AppSpacing.heightMedium,
          ButtonFormat.primary(
            label: 'Enviar decisión',
            formKey: _formKey,
            isLoading: isLoading,
            onPressed: _submit,
          ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Cancelar',
            isLoading: isLoading,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// Formulario modal para acreditar experiencia previa de un participante.
Future<void> showExperienceRecognitionSheet(
  BuildContext context,
  WidgetRef ref, {
  required String membershipId,
  required String memberName,
}) {
  ref.read(trainingProvider.notifier).clearError();
  return BottomSheetFormat.content(
    _ExperienceRecognitionForm(membershipId: membershipId),
    title: 'Acreditación · $memberName',
  ).show<void>(context);
}

class _ExperienceRecognitionForm extends ConsumerStatefulWidget {
  final String membershipId;

  const _ExperienceRecognitionForm({required this.membershipId});

  @override
  ConsumerState<_ExperienceRecognitionForm> createState() =>
      _ExperienceRecognitionFormState();
}

class _ExperienceRecognitionFormState
    extends ConsumerState<_ExperienceRecognitionForm> {
  final _formKey = GlobalKey<FormState>();
  final _summaryCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  String? _outcome = 'APPROVED';

  @override
  void dispose() {
    _summaryCtrl.dispose();
    _reasonCtrl.dispose();
    _codeCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  String _normalizeEvidenceCode(String raw) =>
      raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');

  String? _validateEvidenceCode(String? value) {
    final requiredError = GlobalValidator.validateRequiredMaxLength(value, 60);
    if (requiredError != null) return requiredError;
    final normalized = _normalizeEvidenceCode(value!);
    if (!RegExp(r'^[A-Z0-9_-]+$').hasMatch(normalized)) {
      return 'Usa solo letras, números, guiones o guion bajo.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _outcome == null) {
      return;
    }

    final saved = await ref
        .read(trainingProvider.notifier)
        .decideExperienceRecognition(
          membershipId: widget.membershipId,
          outcome: _outcome!,
          reason: _reasonCtrl.text.trim(),
          experienceSummary: _summaryCtrl.text.trim(),
          evidence: [
            {
              'code': _normalizeEvidenceCode(_codeCtrl.text),
              'reference': _refCtrl.text.trim(),
            },
          ],
        );

    if (saved != null && mounted) {
      SnackBarFormat().show(context, 'Acreditación de experiencia registrada.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final isLoading = state.isLoading;
    final errorMessage = state.errorMessage;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null && errorMessage.isNotEmpty) ...[
            TextFormat.bodySecondary(errorMessage, color: AppColor.error),
            AppSpacing.heightSmall,
          ],
          DropdownFormat<String>(
            value: _outcome,
            labelText: 'Resolución',
            items: const [
              DropdownMenuItem(value: 'APPROVED', child: Text('Aprobar')),
              DropdownMenuItem(value: 'REJECTED', child: Text('Rechazar')),
            ],
            onChanged: isLoading
                ? null
                : (value) => setState(() => _outcome = value),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _summaryCtrl,
            labelText: 'Resumen de experiencia',
            hintText: 'Describe la experiencia acreditada',
            maxLength: 500,
            maxLines: 3,
            validator: (v) => GlobalValidator.validateRequiredMaxLength(v, 500),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _reasonCtrl,
            labelText: 'Motivo',
            hintText: 'Motivo de la resolución',
            maxLength: 1000,
            maxLines: 3,
            validator: (v) =>
                GlobalValidator.validateRequiredMaxLength(v, 1000),
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _codeCtrl,
            labelText: 'Código de evidencia',
            hintText: 'Ej. CONSTANCIA_PREVIA',
            maxLength: 60,
            validator: _validateEvidenceCode,
          ),
          AppSpacing.heightSmall,
          InputTextFormart(
            controller: _refCtrl,
            labelText: 'Referencia de evidencia',
            hintText: 'Ej. Folio o documento',
            maxLength: 500,
            validator: (v) => GlobalValidator.validateRequiredMaxLength(v, 500),
          ),
          AppSpacing.heightMedium,
          ButtonFormat.primary(
            label: 'Acreditar experiencia',
            formKey: _formKey,
            isLoading: isLoading,
            onPressed: _submit,
          ),
          AppSpacing.heightSmall,
          ButtonFormat.secondary(
            label: 'Cancelar',
            isLoading: isLoading,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// Consulta y muestra el historial de transiciones de condición en un BottomSheet.
Future<void> showMemberTransitionHistorySheet(
  BuildContext context,
  WidgetRef ref, {
  required String membershipId,
  required String memberName,
}) async {
  final history = await ref
      .read(trainingProvider.notifier)
      .getMemberTransitionHistory(membershipId: membershipId);
  if (history == null || !context.mounted) return;

  final events = (history['events'] as List?) ?? const [];
  final condition = history['memberCondition']?.toString() ?? '';

  await BottomSheetFormat.content(
    Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormat.body('Miembro: $memberName'),
        AppSpacing.heightSmall,
        if (condition.isNotEmpty) ...[
          StateFormat(
            code: 'Condición actual',
            status: condition,
            label: GlobalLabels.translate(condition),
            primaryStatus: 'COLPORTOR',
            secondaryStatus: 'SUSPENDED',
            tertiaryStatus: 'ASPIRANT',
          ),
          AppSpacing.heightMedium,
        ],
        if (events.isEmpty)
          TextFormat.bodySecondary('Sin cambios de condición registrados.')
        else
          for (final item in events.whereType<Map>()) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormat.body(
                    'Fecha: ${GlobalFormatDate.formatIsoDateTime(item['occurredAt'])}',
                  ),
                  AppSpacing.heightSmall,
                  TextFormat.body(
                    'Condición anterior: ${item['previousCondition'] == null ? 'Sin condición anterior' : GlobalLabels.translate(item['previousCondition'])}',
                  ),
                  AppSpacing.heightSmall,
                  TextFormat.body(
                    'Condición nueva: ${GlobalLabels.translate(item['newCondition'])}',
                  ),
                  AppSpacing.heightSmall,
                  TextFormat.body(
                    'Método: ${GlobalLabels.translate(item['transitionMethod'])}',
                  ),
                  if (item['reason'] is String &&
                      (item['reason'] as String).trim().isNotEmpty) ...[
                    AppSpacing.heightSmall,
                    TextFormat.body('Motivo: ${item['reason']}'),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: AppColor.glassStroke(context)),
          ],
        AppSpacing.heightSmall,
        ButtonFormat.secondary(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
    title: 'Historial de condición',
  ).show<void>(context);
}
