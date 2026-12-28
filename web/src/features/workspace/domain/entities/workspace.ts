// Entidades puras del espacio de trabajo y resolución de acceso web.
export interface WorkspaceRole {
  code?: string;
  name?: string;
  accessAssignmentId?: string;
}

export interface WorkspaceClub {
  tenantId: string;
  institutionId: string;
  institutionName: string;
  clubId: string;
  clubName: string;
  membership: Record<string, unknown> | null;
  roles: WorkspaceRole[];
  permissions: string[];
  associateGroupIds: string[];
}

export interface WorkspaceCampaign {
  campaignId: string;
  name: string;
  status: string;
  startsOn?: string;
  endsOn?: string;
}

export interface Workspace {
  accountId: string;
  email: string;
  clubs: WorkspaceClub[];
}

export interface ListClubCampaignsParams {
  clubId: string;
}

export type WebAccessScope = 'saas' | 'admin' | 'restricted';

const SAAS_ROLE_CODES = new Set(['PLATFORM_ADMIN', 'SAAS_ADMIN', 'SUPER_ADMIN']);
const ADMIN_ROLE_CODES = new Set([
  'CLUB_ADMIN',
  'INSTITUTION_ADMIN',
  'CAMPAIGN_MANAGER',
  'TRAINING_COORDINATOR',
  'FINANCE_ADMIN',
  'FINANCE',
]);

// Extrae los códigos de rol normalizados de un club.
export function getClubRoleCodes(club: WorkspaceClub | null | undefined): string[] {
  if (!club) return [];
  return club.roles.map((role) => (role.code || role.name || '').toUpperCase().trim()).filter(Boolean);
}

// Determina el ámbito web autorizado para la cuenta (SaaS, administración o restringido).
export function resolveWebAccessScope(workspace: Workspace | null | undefined, activeClub?: WorkspaceClub | null): WebAccessScope {
  if (!workspace) return 'restricted';

  const allRoleCodes = workspace.clubs.flatMap((club) => getClubRoleCodes(club));
  if (allRoleCodes.some((code) => SAAS_ROLE_CODES.has(code))) return 'saas';

  const targetCodes = activeClub ? getClubRoleCodes(activeClub) : allRoleCodes;
  return targetCodes.some((code) => ADMIN_ROLE_CODES.has(code)) ? 'admin' : 'restricted';
}
