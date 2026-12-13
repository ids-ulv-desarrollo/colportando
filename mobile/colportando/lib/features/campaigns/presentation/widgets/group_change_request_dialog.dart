import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/dropdown_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_di.dart';
import 'package:colportando/features/campaigns/presentation/riverpod/campaign_riverpod.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Diálogo para que un participante solicite cambio hacia otro grupo de la campaña.
class GroupChangeRequestDialog extends ConsumerStatefulWidget {
  final ValueChanged<Map<String, dynamic>> onCreated;

  const GroupChangeRequestDialog({super.key, required this.onCreated});

  @override
  ConsumerState<GroupChangeRequestDialog> createState() =>
      _GroupChangeRequestDialogState();
}

class _GroupChangeRequestDialogState
    extends ConsumerState<GroupChangeRequestDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _reasonController = TextEditingController();

  bool _isLoadingGroups = true;
  String? _participationId;
  String? _currentGroupId;
  String _currentGroupName = '';
  String? _requestedGroupId;
  List<Map<String, String>> _destinationGroups = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAvailableGroups());
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  // Busca la participación actual del usuario en la campaña para obtener su grupo y participationId.
  Future<void> _loadAvailableGroups() async {
    final club = ref.read(workspaceProvider).workspace?.clubs.firstOrNull;
    final ownMembershipId = club?.membership?['membershipId']?.toString();
    if (club == null || ownMembershipId == null || ownMembershipId.isEmpty) {
      if (mounted) setState(() => _isLoadingGroups = false);
      return;
    }

    final campaignsResp = await ref
        .read(workspaceProvider.notifier)
        .listClubCampaigns(clubId: club.clubId);
    final campaigns = campaignsResp?['items'] is List
        ? List<Map<String, dynamic>>.from(campaignsResp!['items'])
        : <Map<String, dynamic>>[];

    final activeCampaigns = campaigns
        .where((c) => (c['status'] ?? '').toString().toUpperCase() == 'ACTIVE')
        .toList();
    final campaignsToSearch = activeCampaigns.isNotEmpty
        ? activeCampaigns
        : campaigns;

    String? foundParticipationId;
    String? foundGroupId;
    String foundGroupName = '';
    List<Map<String, dynamic>> foundCampaignGroups = [];
    final getOverview = ref.read(getGroupOverviewUsecaseProvider);

    for (final campaign in campaignsToSearch) {
      final campaignId = campaign['campaignId']?.toString() ?? '';
      if (campaignId.isEmpty) continue;

      final groupsResp = await ref
          .read(workspaceProvider.notifier)
          .listCampaignGroups(campaignId: campaignId);
      final groups = groupsResp?['items'] is List
          ? List<Map<String, dynamic>>.from(groupsResp!['items'])
          : <Map<String, dynamic>>[];

      for (final group in groups) {
        final gid = group['groupId']?.toString() ?? '';
        if (gid.isEmpty) continue;
        final result = await getOverview(groupId: gid);
        final overview = result.data;
        if (overview == null) continue;
        for (final participant in overview.participants) {
          if (participant.membershipId == ownMembershipId) {
            foundParticipationId = participant.participationId;
            foundGroupId = overview.groupId;
            foundGroupName = overview.name;
            foundCampaignGroups = groups;
            break;
          }
        }
        if (foundParticipationId != null) break;
      }
      if (foundParticipationId != null) break;
    }

    if (!mounted) return;
    setState(() {
      _participationId = foundParticipationId;
      _currentGroupId = foundGroupId;
      _currentGroupName = foundGroupName;
      _destinationGroups = [
        for (final g in foundCampaignGroups)
          if ((g['groupId']?.toString() ?? '') != foundGroupId)
            {
              'groupId': g['groupId']?.toString() ?? '',
              'name': g['name']?.toString() ?? 'Sin nombre',
            },
      ];
      _isLoadingGroups = false;
    });
  }

  Future<void> _submit() async {
    if (_participationId == null || _requestedGroupId == null) {
      SnackBarFormat().show(
        context,
        'No se encontró una participación activa en un grupo.',
        isError: true,
      );
      return;
    }

    final reason = _reasonController.text.trim();
    final result = await ref
        .read(campaignProvider.notifier)
        .requestGroupChange(
          participationId: _participationId!,
          requestedGroupId: _requestedGroupId!,
          reason: reason,
        );
    if (!mounted || result == null) return;

    final requestedName =
        _destinationGroups.firstWhere(
          (g) => g['groupId'] == _requestedGroupId,
          orElse: () => {'name': _requestedGroupId!},
        )['name'] ??
        '';

    // TEMPORAL: Se devuelve el registro creado para mostrarlo en sesión mientras Backend agrega el GET.
    widget.onCreated({
      'requestId': result['groupChangeRequestId']?.toString() ?? '',
      'appealId': null,
      'participationId': _participationId,
      'currentGroupId': _currentGroupId,
      'currentGroupName': _currentGroupName,
      'requestedGroupId': _requestedGroupId,
      'requestedGroupName': requestedName,
      'reason': reason,
      'resolution': null,
      'status': result['status']?.toString() ?? 'SUBMITTED',
      'userEmail': ref.read(workspaceProvider).workspace?.email ?? '',
    });
    SnackBarFormat().show(context, 'Solicitud enviada correctamente.');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingGroups) {
      return const Padding(
        padding: AppSpacing.paddingMedium,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_participationId == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormat.bodySecondary(
            'No estás inscrito en ningún grupo de la campaña activa.',
          ),
          AppSpacing.heightMedium,
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      );
    }
    if (_destinationGroups.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormat.bodySecondary(
            'No hay otros grupos disponibles visibles para solicitar cambio.',
          ),
          AppSpacing.heightMedium,
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormat.body('Grupo actual: $_currentGroupName'),
          AppSpacing.heightMedium,
          DropdownFormat<String>(
            labelText: 'Grupo destino',
            hintText: 'Selecciona el grupo',
            value: _requestedGroupId,
            validator: GlobalValidator.validateRequired,
            items: [
              for (final group in _destinationGroups)
                DropdownMenuItem(
                  value: group['groupId'],
                  child: Text(group['name'] ?? ''),
                ),
            ],
            onChanged: (value) {
              setState(() => _requestedGroupId = value);
            },
          ),
          AppSpacing.heightMedium,
          InputTextFormart(
            controller: _reasonController,
            labelText: 'Motivo',
            hintText: 'Explica el motivo del cambio',
            maxLength: 500,
            maxLines: 3,
            validator: GlobalValidator.validateRequired,
          ),
          AppSpacing.heightMedium,
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState?.validate() ?? false) {
                Navigator.pop(context);
                _submit();
              }
            },
            child: const Text('Enviar solicitud'),
          ),
          AppSpacing.heightSmall,
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}
