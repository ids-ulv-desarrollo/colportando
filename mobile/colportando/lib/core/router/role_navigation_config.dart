import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/widgets/bottom_bar_format.dart';
import 'package:colportando/core/widgets/drawer_format.dart';
import 'package:colportando/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:colportando/features/acquisitions/presentation/screens/acquisitions_screen.dart';
import 'package:colportando/features/auth/presentation/screens/waiting_role_screen.dart';
// import 'package:colportando/features/campaigns/presentation/screens/agenda_screen.dart';
import 'package:colportando/features/campaigns/presentation/screens/appeals_screen.dart';
import 'package:colportando/features/campaigns/presentation/screens/campaigns_screen.dart';
import 'package:colportando/features/campaigns/presentation/screens/fields_screen.dart';
import 'package:colportando/features/credits/presentation/screens/credits_screen.dart';
import 'package:colportando/features/deposits/presentation/screens/deposits_screen.dart';
import 'package:colportando/features/participants/presentation/screens/participants_screen.dart';
import 'package:colportando/features/sales/presentation/screens/payments_screen.dart';
import 'package:colportando/features/sales/presentation/screens/sales_screen.dart';
import 'package:colportando/features/trainings/presentation/screens/trainings_screen.dart';
import 'package:colportando/features/workspace/domain/entities/workspace.dart';
import 'package:colportando/features/workspace/presentation/screens/club_roles_screen.dart';
import 'package:flutter/material.dart';

// Roles y condiciones reales devueltos por el backend en workspace/context.
enum AppRole {
  clubAdmin(isManagement: true),
  campaignManager(isManagement: true),
  trainingCoordinator(isManagement: true),
  associate(isManagement: false),
  colportor(isManagement: false),
  aspirant(isManagement: false);

  final bool isManagement;

  const AppRole({required this.isManagement});

  // Mapeo oficial de códigos de rol del backend.
  static const Map<String, AppRole> _byCode = {
    'CLUB_ADMIN': AppRole.clubAdmin,
    'INSTITUTION_ADMIN': AppRole.clubAdmin,
    'PLATFORM_ADMIN': AppRole.clubAdmin,
    'CAMPAIGN_MANAGER': AppRole.campaignManager,
    'TRAINING_COORDINATOR': AppRole.trainingCoordinator,
  };

  // Prioridad cuando una cuenta tiene más de un rol asignado.
  static const List<AppRole> _priority = [
    AppRole.clubAdmin,
    AppRole.campaignManager,
    AppRole.trainingCoordinator,
  ];

  // Convierte un código de rol del backend en un valor tipado de AppRole.
  static AppRole? fromCode(String? code) =>
      code == null ? null : _byCode[code.toUpperCase()];
}

// Opción individual que empareja icono, etiqueta y pantalla destino.
class _NavOption {
  final Widget icon;
  final String label;
  final Widget screen;

  const _NavOption({
    required this.icon,
    required this.label,
    required this.screen,
  });
}

// Configuración centralizada de navegación para barra inferior y drawer por rol.
class RoleNavigationConfig {
  final List<_NavOption> _bottom;
  final List<_NavOption> _drawer;

  const RoleNavigationConfig._({
    required List<_NavOption> bottom,
    required List<_NavOption> drawer,
  }) : _bottom = bottom,
       _drawer = drawer;

  List<BottomBarItem> get bottomItems => [
    for (final option in _bottom)
      BottomBarItem(icon: option.icon, label: option.label),
  ];

  List<Widget> get bottomScreens => [
    for (final option in _bottom) option.screen,
  ];

  List<DrawerItem> get drawerItems => [
    for (final option in _drawer)
      DrawerItem(icon: option.icon, label: option.label),
  ];

  List<Widget> get drawerScreens => [
    for (final option in _drawer) option.screen,
  ];

  // Resuelve el rol efectivo del usuario a partir del club activo.
  static AppRole resolveRole(WorkspaceClub? club) {
    if (club == null) return AppRole.aspirant;

    final assignedRoles = {
      for (final role in club.roles) ?AppRole.fromCode(role['code'] as String?),
    };
    for (final candidate in AppRole._priority) {
      if (assignedRoles.contains(candidate)) return candidate;
    }

    if (club.associateGroupIds.isNotEmpty) return AppRole.associate;

    final condition = (club.membership?['condition'] as String?)?.toUpperCase();
    if (condition == 'COLPORTOR') return AppRole.colportor;

    return AppRole.aspirant;
  }

  // Indica si el usuario tiene algún rol administrativo en el club o institución.
  static bool isManagementRole(WorkspaceClub? club) =>
      resolveRole(club).isManagement;

  // Indica si el usuario puede administrar programas, sesiones y criterios de capacitación.
  static bool canManageTrainings(WorkspaceClub? club) {
    final role = resolveRole(club);
    return role == AppRole.clubAdmin || role == AppRole.trainingCoordinator;
  }

  // Indica si el usuario puede administrar libros, categorías y catálogos del club.
  static bool canManageCatalog(WorkspaceClub? club) {
    final role = resolveRole(club);
    return role == AppRole.clubAdmin || role == AppRole.campaignManager;
  }

  // Devuelve la configuración de barra inferior y drawer según el club activo.
  static RoleNavigationConfig fromClub(WorkspaceClub? club) {
    return switch (resolveRole(club)) {
      AppRole.clubAdmin => _clubAdmin,
      AppRole.campaignManager => _directiva,
      AppRole.trainingCoordinator => _trainingCoordinator,
      AppRole.associate => _associate,
      AppRole.colportor => _colportor,
      AppRole.aspirant => _aspirant,
    };
  }

  static const _clubAdmin = RoleNavigationConfig._(
    bottom: [
      _NavOption(
        icon: AppIcon.campana,
        label: 'Campañas',
        screen: CampaignsScreen(),
      ),
      _NavOption(
        icon: AppIcon.person,
        label: 'Participantes',
        screen: ParticipantsScreen(),
      ),
      _NavOption(
        icon: AppIcon.capacitaciones,
        label: 'Capacitaciones',
        screen: TrainingsScreen(),
      ),
    ],
    drawer: [
      _NavOption(
        icon: AppIcon.libro,
        label: 'Materiales',
        screen: CatalogScreen(),
      ),
      _NavOption(
        icon: AppIcon.lockOutline,
        label: 'Roles y accesos',
        screen: ClubRolesScreen(),
      ),
      _NavOption(
        icon: AppIcon.adquisiciones,
        label: 'Adquisiciones',
        screen: AcquisitionsScreen(),
      ),
      _NavOption(
        icon: AppIcon.apelaciones,
        label: 'Apelaciones',
        screen: AppealsScreen(),
      ),
    ],
  );

  static const _directiva = RoleNavigationConfig._(
    bottom: [
      _NavOption(
        icon: AppIcon.campana,
        label: 'Campañas',
        screen: CampaignsScreen(),
      ),
      // _NavOption(icon: AppIcon.grupos, label: 'Grupos', screen: GroupsScreen()),
      _NavOption(
        icon: AppIcon.person,
        label: 'Participantes',
        screen: ParticipantsScreen(),
      ),
      _NavOption(
        icon: AppIcon.capacitaciones,
        label: 'Capacitaciones',
        screen: TrainingsScreen(),
      ),
    ],
    drawer: [
      // _NavOption(
      //   icon: AppIcon.capacitaciones,
      //   label: 'Capacitaciones',
      //   screen: TrainingsScreen(),
      // ),
      // _NavOption(icon: AppIcon.campos, label: 'Campos', screen: FieldsScreen()),
      _NavOption(
        icon: AppIcon.apelaciones,
        label: 'Apelaciones',
        screen: AppealsScreen(),
      ),
      // _NavOption(
      //   icon: AppIcon.depositos,
      //   label: 'Depósitos',
      //   screen: DepositsScreen(),
      // ),
      _NavOption(
        icon: AppIcon.catalogo,
        label: 'Catálogo',
        screen: CatalogScreen(),
      ),
    ],
  );

  static const _trainingCoordinator = RoleNavigationConfig._(
    bottom: [
      _NavOption(
        icon: AppIcon.capacitaciones,
        label: 'Capacitación',
        screen: TrainingsScreen(),
      ),
      _NavOption(
        icon: AppIcon.person,
        label: 'Participantes',
        screen: ParticipantsScreen(),
      ),
      // _NavOption(
      //   icon: AppIcon.calendar,
      //   label: 'Agenda',
      //   screen: AgendaScreen(),
      // ),
    ],
    drawer: [
      _NavOption(
        icon: AppIcon.campana,
        label: 'Campañas',
        screen: CampaignsScreen(),
      ),
      _NavOption(
        icon: AppIcon.catalogo,
        label: 'Catálogo',
        screen: CatalogScreen(),
      ),
    ],
  );

  static const _associate = RoleNavigationConfig._(
    bottom: [
      _NavOption(
        icon: AppIcon.person,
        label: 'Colportores',
        screen: ParticipantsScreen(),
      ),
      _NavOption(icon: AppIcon.campos, label: 'Campos', screen: FieldsScreen()),
      _NavOption(
        icon: AppIcon.adquisiciones,
        label: 'Pedidos',
        screen: AcquisitionsScreen(),
      ),
    ],
    drawer: [
      _NavOption(
        icon: AppIcon.campana,
        label: 'Campañas',
        screen: CampaignsScreen(),
      ),
      _NavOption(
        icon: AppIcon.catalogo,
        label: 'Catálogo',
        screen: CatalogScreen(),
      ),
      // _NavOption(
      //   icon: AppIcon.depositos,
      //   label: 'Depósitos',
      //   screen: DepositsScreen(),
      // ),
      // _NavOption(
      //   icon: AppIcon.credito,
      //   label: 'Créditos',
      //   screen: CreditsScreen(),
      // ),
      // TEMPORAL (pruebas): Comentar esta línea cuando Backend habilite participationId para Colportor.
      _NavOption(
        icon: AppIcon.apelaciones,
        label: 'Apelaciones',
        screen: AppealsScreen(),
      ),
    ],
  );

  static const _colportor = RoleNavigationConfig._(
    bottom: [
      _NavOption(icon: AppIcon.ventas, label: 'Ventas', screen: SalesScreen()),
      _NavOption(icon: AppIcon.pagos, label: 'Pagos', screen: PaymentsScreen()),
      _NavOption(
        icon: AppIcon.catalogo,
        label: 'Catálogo',
        screen: CatalogScreen(),
      ),
      _NavOption(
        icon: AppIcon.adquisiciones,
        label: 'Pedidos',
        screen: AcquisitionsScreen(),
      ),
    ],
    drawer: [
      _NavOption(
        icon: AppIcon.campana,
        label: 'Campañas',
        screen: CampaignsScreen(),
      ),
      _NavOption(
        icon: AppIcon.depositos,
        label: 'Depósitos',
        screen: DepositsScreen(),
      ),
      _NavOption(
        icon: AppIcon.credito,
        label: 'Créditos',
        screen: CreditsScreen(),
      ),
      _NavOption(
        icon: AppIcon.capacitaciones,
        label: 'Capacitaciones',
        screen: TrainingsScreen(),
      ),
      _NavOption(
        icon: AppIcon.apelaciones,
        label: 'Apelaciones',
        screen: AppealsScreen(),
      ),
    ],
  );

  static const _aspirant = RoleNavigationConfig._(
    bottom: [
      _NavOption(
        icon: AppIcon.home,
        label: 'Inicio',
        screen: WaitingRoleScreen(),
      ),
      _NavOption(
        icon: AppIcon.capacitaciones,
        label: 'Capacitación',
        screen: TrainingsScreen(),
      ),
      _NavOption(
        icon: AppIcon.catalogo,
        label: 'Catálogo',
        screen: CatalogScreen(),
      ),
    ],
    drawer: [],
  );
}
