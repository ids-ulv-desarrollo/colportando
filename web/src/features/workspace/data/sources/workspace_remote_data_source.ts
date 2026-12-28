import { apiClient } from '@/core/network/api_client';
import type { ListClubCampaignsParams } from '../../domain/entities/workspace';
import type { WorkspaceCampaignItemDto, WorkspaceCampaignsPageDto, WorkspaceDto } from '../models/workspace_dto';

// Fuente remota de contexto y campañas del club.
export class WorkspaceRemoteDataSource {
  getContext(): Promise<WorkspaceDto> {
    return apiClient.get<WorkspaceDto>('/workspace/context');
  }

  listClubCampaigns({ clubId }: ListClubCampaignsParams): Promise<WorkspaceCampaignsPageDto | WorkspaceCampaignItemDto[]> {
    return apiClient.get<WorkspaceCampaignsPageDto | WorkspaceCampaignItemDto[]>(`/workspace/clubs/${clubId}/campaigns`);
  }
}
