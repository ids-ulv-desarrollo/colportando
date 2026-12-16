import { useCallback, useEffect, useSyncExternalStore } from 'react';
import { useAuth } from '@/features/auth/presentation/hooks/useAuth';
import { WorkspaceRepositoryImpl } from '../../data/repositories/workspace_repository_impl';
import { resolveWebAccessScope } from '../../domain/entities/workspace';
import type { Workspace, WorkspaceCampaign } from '../../domain/entities/workspace';
import { WorkspaceUseCases } from '../../domain/usecases/workspace_usecases';

interface WorkspaceStoreState {
  accountId: string | null;
  data: Workspace | null;
  campaigns: WorkspaceCampaign[];
  selectedClubId: string;
  selectedCampaignId: string;
  isLoading: boolean;
  error: string | null;
}

const workspaceUseCases = WorkspaceUseCases(new WorkspaceRepositoryImpl());
const listeners = new Set<() => void>();

let state: WorkspaceStoreState = {
  accountId: null,
  data: null,
  campaigns: [],
  selectedClubId: '',
  selectedCampaignId: '',
  isLoading: false,
  error: null,
};

function setState(partial: Partial<WorkspaceStoreState>): void {
  state = { ...state, ...partial };
  listeners.forEach((listener) => listener());
}

function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

async function fetchCampaignsForClub(clubId: string): Promise<void> {
  if (!clubId) {
    setState({ campaigns: [], selectedCampaignId: '' });
    return;
  }
  try {
    const items = await workspaceUseCases.listClubCampaigns({ clubId });
    const preferred = items.find((item) => item.status.toUpperCase() === 'ACTIVE')?.campaignId ?? items[0]?.campaignId ?? '';
    const nextId = items.some((item) => item.campaignId === state.selectedCampaignId) ? state.selectedCampaignId : preferred;
    setState({ campaigns: items, selectedCampaignId: nextId });
  } catch {
    setState({ campaigns: [], selectedCampaignId: '' });
  }
}

async function fetchWorkspaceContext(accountId: string): Promise<void> {
  setState({ accountId, isLoading: true, error: null });
  try {
    const workspace = await workspaceUseCases.getContext();
    if (state.accountId !== accountId) return;
    const firstClubId = workspace.clubs[0]?.clubId ?? '';
    const nextClubId = workspace.clubs.some((club) => club.clubId === state.selectedClubId) ? state.selectedClubId : firstClubId;
    setState({ data: workspace, selectedClubId: nextClubId, isLoading: false });
    await fetchCampaignsForClub(nextClubId);
  } catch (err) {
    if (state.accountId !== accountId) return;
    setState({ error: err instanceof Error ? err.message : 'No fue posible cargar el espacio de trabajo.', isLoading: false });
  }
}

// Hook de espacio de trabajo compartido sin necesidad de React Context.
export function useWorkspace() {
  const { data: user } = useAuth();
  const snapshot = useSyncExternalStore(subscribe, () => state);
  const accountId = user?.accountId ?? null;

  useEffect(() => {
    if (!accountId) {
      if (state.accountId !== null || state.data !== null || state.error !== null) {
        setState({
          accountId: null,
          data: null,
          campaigns: [],
          selectedClubId: '',
          selectedCampaignId: '',
          isLoading: false,
          error: null,
        });
      }
      return;
    }
    if (state.accountId !== accountId && !state.isLoading) {
      void fetchWorkspaceContext(accountId);
    }
  }, [accountId]);

  const selectClub = useCallback((clubId: string) => {
    setState({ selectedClubId: clubId });
    void fetchCampaignsForClub(clubId);
  }, []);

  const selectCampaign = useCallback((campaignId: string) => {
    setState({ selectedCampaignId: campaignId });
  }, []);

  const refresh = useCallback(async () => {
    if (accountId) await fetchWorkspaceContext(accountId);
  }, [accountId]);

  const data = accountId && snapshot.accountId === accountId ? snapshot.data : null;
  const campaigns = accountId && snapshot.accountId === accountId ? snapshot.campaigns : [];
  const activeClub = data?.clubs.find((club) => club.clubId === snapshot.selectedClubId) ?? data?.clubs[0] ?? null;
  const activeCampaign = campaigns.find((c) => c.campaignId === snapshot.selectedCampaignId) ?? campaigns[0] ?? null;
  const accessScope = resolveWebAccessScope(data, activeClub);

  return {
    data,
    isLoading: Boolean(accountId) && (snapshot.isLoading || (snapshot.accountId !== accountId && !snapshot.error)),
    error: accountId ? snapshot.error : null,
    activeClub,
    activeCampaign,
    campaigns,
    accessScope,
    selectClub,
    selectCampaign,
    refresh,
  };
}
