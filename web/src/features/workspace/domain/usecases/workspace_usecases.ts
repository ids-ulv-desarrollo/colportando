import type { ListClubCampaignsParams } from '../entities/workspace';
import type { IWorkspaceRepository } from '../repositories/workspace_repository';

// Casos de uso del espacio de trabajo activo con parámetros consistentes.
export function WorkspaceUseCases(repository: IWorkspaceRepository) {
  return {
    getContext: () => repository.getContext(),
    listClubCampaigns: (params: ListClubCampaignsParams) => repository.listClubCampaigns(params),
  };
}
