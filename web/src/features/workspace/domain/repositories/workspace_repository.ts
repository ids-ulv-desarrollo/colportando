import type { ListClubCampaignsParams, Workspace, WorkspaceCampaign } from '../entities/workspace';

// Contrato de espacio de trabajo para cargar contexto y campañas del club.
export interface IWorkspaceRepository {
  getContext(): Promise<Workspace>;
  listClubCampaigns(params: ListClubCampaignsParams): Promise<WorkspaceCampaign[]>;
}
