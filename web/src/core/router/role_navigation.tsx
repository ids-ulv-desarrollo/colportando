import type { SideBarItem } from '@/core/components/side-bar-format';
import { AppIcon } from '@/core/theme/app_icon';
import { getClubRoleCodes } from '@/features/workspace/domain/entities/workspace';
import type { WebAccessScope, WorkspaceClub } from '@/features/workspace/domain/entities/workspace';
import { APP_ROUTES } from './routes';

const SAAS_ITEMS: SideBarItem[] = [
  { path: APP_ROUTES.saasDashboard, label: 'Inicio', icon: <AppIcon.dashboard size={20} /> },
  { path: APP_ROUTES.saasClubs, label: 'Club', icon: <AppIcon.club size={20} /> },
  { path: APP_ROUTES.saasSubscriptions, label: 'Suscripción', icon: <AppIcon.credit size={20} /> },
  { path: APP_ROUTES.saasTrials, label: 'Prueba', icon: <AppIcon.trial size={20} /> },
  { path: APP_ROUTES.saasNotices, label: 'Avisos', icon: <AppIcon.notifications size={20} /> },
  { path: APP_ROUTES.saasAudit, label: 'Auditoría', icon: <AppIcon.audit size={20} /> },
  { path: APP_ROUTES.saasSettings, label: 'Configuración', icon: <AppIcon.settings size={20} /> },
];

const CLUB_ADMIN_ITEMS: SideBarItem[] = [
  { path: APP_ROUTES.adminSupervision, label: 'Supervisión', icon: <AppIcon.supervision size={18} /> },
  { path: APP_ROUTES.adminCampaigns, label: 'Campañas', icon: <AppIcon.campaign size={18} /> },
  { path: APP_ROUTES.adminTracking, label: 'Seguimiento', icon: <AppIcon.tracking size={18} /> },
  { path: APP_ROUTES.adminParticipants, label: 'Participantes', icon: <AppIcon.participants size={18} /> },
  { path: APP_ROUTES.adminTrainings, label: 'Capacitaciones', icon: <AppIcon.trainings size={18} /> },
  { path: APP_ROUTES.adminReports, label: 'Reportes', icon: <AppIcon.report size={18} /> },
  { path: APP_ROUTES.adminHistory, label: 'Historial', icon: <AppIcon.history size={18} /> },
];

const FINANCE_ITEMS: SideBarItem[] = [
  { path: APP_ROUTES.adminFinanceSummary, label: 'Resumen', icon: <AppIcon.dashboard size={18} /> },
  { path: APP_ROUTES.adminFinanceDeposits, label: 'Depósitos', icon: <AppIcon.deposits size={18} /> },
  { path: APP_ROUTES.adminFinanceBulletins, label: 'Boletines', icon: <AppIcon.document size={18} /> },
  { path: APP_ROUTES.adminFinanceBonuses, label: 'Bonificaciones', icon: <AppIcon.credit size={18} /> },
  { path: APP_ROUTES.adminFinanceRules, label: 'Reglas', icon: <AppIcon.settings size={18} /> },
];

// Construye los elementos de navegación lateral según el ámbito SaaS o administrativo del usuario.
export function getRoleNavigation(scope: WebAccessScope, activeClub: WorkspaceClub | null): { mode: 'rail' | 'expanded'; sectionTitle?: string; items: SideBarItem[] } {
  if (scope === 'saas') {
    return { mode: 'rail', items: SAAS_ITEMS };
  }

  const codes = getClubRoleCodes(activeClub);
  const isFinanceOnly =
    codes.some((code) => code === 'FINANCE' || code === 'FINANCE_ADMIN') &&
    !codes.some((code) => code === 'CLUB_ADMIN' || code === 'INSTITUTION_ADMIN');

  if (isFinanceOnly) {
    return {
      mode: 'expanded',
      sectionTitle: 'Finanzas',
      items: FINANCE_ITEMS,
    };
  }

  const isClubAdmin = codes.some((code) => code === 'CLUB_ADMIN' || code === 'INSTITUTION_ADMIN');
  const directivaPaths = new Set<string>([
    APP_ROUTES.adminSupervision,
    APP_ROUTES.adminCampaigns,
    APP_ROUTES.adminTracking,
    APP_ROUTES.adminParticipants,
    APP_ROUTES.adminTrainings,
    APP_ROUTES.adminReports,
  ]);
  const items = isClubAdmin
    ? CLUB_ADMIN_ITEMS
    : CLUB_ADMIN_ITEMS.filter((item) => directivaPaths.has(item.path));

  return {
    mode: 'expanded',
    sectionTitle: isClubAdmin ? 'Administración' : 'Directiva',
    items,
  };
}
