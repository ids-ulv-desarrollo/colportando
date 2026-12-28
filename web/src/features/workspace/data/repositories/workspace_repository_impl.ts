import type { ListClubCampaignsParams, Workspace, WorkspaceCampaign } from '../../domain/entities/workspace';
import type { IWorkspaceRepository } from '../../domain/repositories/workspace_repository';
import { mapCampaignsDtoToEntities, mapWorkspaceDtoToEntity } from '../models/workspace_dto';
import { WorkspaceRemoteDataSource } from '../sources/workspace_remote_data_source';

// Implementación del repositorio de espacio de trabajo.
export class WorkspaceRepositoryImpl implements IWorkspaceRepository {
  private readonly remoteDataSource: WorkspaceRemoteDataSource;

  constructor(remoteDataSource = new WorkspaceRemoteDataSource()) {
    this.remoteDataSource = remoteDataSource;
  }

  async getContext(): Promise<Workspace> {
    const dto = await this.remoteDataSource.getContext();
    return mapWorkspaceDtoToEntity(dto);
  }

  async listClubCampaigns(params: ListClubCampaignsParams): Promise<WorkspaceCampaign[]> {
    const payload = await this.remoteDataSource.listClubCampaigns(params);
    return mapCampaignsDtoToEntities(payload);
  }
}
