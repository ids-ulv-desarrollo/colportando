import type {
  Workspace,
  WorkspaceCampaign,
  WorkspaceClub,
  WorkspaceRole,
} from '../../domain/entities/workspace';

export interface WorkspaceClubDto {
  tenantId: string;
  institutionId: string;
  institutionName: string;
  clubId: string;
  clubName: string;
  membership?: Record<string, unknown> | null;
  roles?: WorkspaceRole[];
  permissions?: string[];
  associateGroupIds?: string[];
}

export interface WorkspaceDto {
  accountId: string;
  email: string;
  clubs?: WorkspaceClubDto[];
}

export interface WorkspaceCampaignItemDto {
  campaignId?: string;
  id?: string;
  name?: string;
  status?: string;
  startsOn?: string;
  endsOn?: string;
}

export interface WorkspaceCampaignsPageDto {
  items?: WorkspaceCampaignItemDto[];
}

function mapClubDtoToEntity(dto: WorkspaceClubDto): WorkspaceClub {
  return {
    tenantId: dto.tenantId,
    institutionId: dto.institutionId,
    institutionName: dto.institutionName,
    clubId: dto.clubId,
    clubName: dto.clubName,
    membership: dto.membership ?? null,
    roles: dto.roles ?? [],
    permissions: dto.permissions ?? [],
    associateGroupIds: dto.associateGroupIds ?? [],
  };
}

export function mapWorkspaceDtoToEntity(dto: WorkspaceDto): Workspace {
  return {
    accountId: dto.accountId,
    email: dto.email,
    clubs: (dto.clubs ?? []).map(mapClubDtoToEntity),
  };
}

export function mapCampaignsDtoToEntities(payload: WorkspaceCampaignsPageDto | WorkspaceCampaignItemDto[]): WorkspaceCampaign[] {
  const items = Array.isArray(payload) ? payload : payload.items ?? [];
  return items
    .map((item) => ({
      campaignId: item.campaignId ?? item.id ?? '',
      name: item.name ?? 'Campaña sin nombre',
      status: item.status ?? 'PLANNED',
      startsOn: item.startsOn,
      endsOn: item.endsOn,
    }))
    .filter((campaign) => Boolean(campaign.campaignId));
}
