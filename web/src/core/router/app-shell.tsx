import { Suspense, useState } from 'react';
import { Outlet, useLocation, useNavigate } from 'react-router-dom';
import { BottomBarFormat } from '@/core/components/bottom-bar-format';
import { SelectFormat } from '@/core/components/select-format';
import { SideBarFormat } from '@/core/components/side-bar-format';
import { StateViewFormat } from '@/core/components/state-view-format';
import { AppIcon } from '@/core/theme/app_icon';
import { useWorkspace } from '@/features/workspace/presentation/hooks/useWorkspace';
import styles from './app-shell.module.css';
import { getRoleNavigation } from './role_navigation';
import { APP_ROUTES } from './routes';

const RouteLoader = () => (
  <div className="route-loader" aria-label="Cargando sección">
    <span />
    <span />
    <span />
  </div>
);

const SECONDARY_TITLES: Record<string, string> = {
  [APP_ROUTES.account]: 'Perfil',
  '/saas/account': 'Perfil',
};

// Marco principal compartido para los portales SaaS y Administrativo.
export function AppShell({ scope }: { scope: 'saas' | 'admin' }) {
  const navigate = useNavigate();
  const location = useLocation();
  const { activeClub, activeCampaign, campaigns, data: workspace, isLoading, error, selectClub, selectCampaign, refresh } = useWorkspace();
  const [mobileDrawerOpen, setMobileDrawerOpen] = useState(false);

  const navConfig = getRoleNavigation(scope, activeClub);
  const clubs = workspace?.clubs ?? [];
  const footerItems = [{ path: scope === 'saas' ? '/saas/account' : APP_ROUTES.account, label: 'Perfil', icon: <AppIcon.person size={18} /> }];
  const activeNavItem = navConfig.items.find((item) => location.pathname === item.path);
  const isPrimary = navConfig.items.slice(0, 4).some((item) => location.pathname === item.path);
  const pageTitle = activeNavItem?.label ?? SECONDARY_TITLES[location.pathname] ?? 'Colportando';

  const selectors =
    scope === 'admin' && clubs.length > 0 ? (
      <>
        <SelectFormat
          compact
          searchable={false}
          placeholder="Club"
          options={clubs.map((c) => ({ value: c.clubId, label: `${c.clubName} · ${c.institutionName}` }))}
          value={activeClub?.clubId ?? ''}
          onChange={selectClub}
        />
        {campaigns.length > 0 && (
          <SelectFormat
            compact
            searchable={false}
            placeholder="Campaña"
            options={campaigns.map((cp) => ({ value: cp.campaignId, label: cp.name }))}
            value={activeCampaign?.campaignId ?? ''}
            onChange={selectCampaign}
          />
        )}
      </>
    ) : undefined;

  return (
    <div className={styles.shell}>
      <SideBarFormat
        mode={navConfig.mode}
        items={navConfig.items}
        footerItems={footerItems}
        sectionTitle={navConfig.sectionTitle}
        headerSlot={selectors}
        onBrandClick={() => navigate(scope === 'saas' ? APP_ROUTES.saasDashboard : APP_ROUTES.adminSupervision)}
      />

      {mobileDrawerOpen && (
        <SideBarFormat
          isDrawer
          mode="expanded"
          items={navConfig.items}
          footerItems={footerItems}
          sectionTitle={navConfig.sectionTitle}
          headerSlot={selectors}
          onCloseDrawer={() => setMobileDrawerOpen(false)}
          onBrandClick={() => navigate(scope === 'saas' ? APP_ROUTES.saasDashboard : APP_ROUTES.adminSupervision)}
        />
      )}

      {isPrimary && <BottomBarFormat items={navConfig.items} />}

      <main className={styles.content}>
        <header className={styles.topbar}>
          <button
            type="button"
            className={styles.mobileMenuBtn}
            onClick={() => setMobileDrawerOpen(true)}
            aria-label="Abrir menú"
            title="Menú"
          >
            <AppIcon.menu size={20} />
          </button>
          <h2 className={styles.topbarTitle}>{pageTitle}</h2>
        </header>

        {error ? (
          <StateViewFormat
            isError
            icon={<AppIcon.shield size={22} />}
            title="No se pudo cargar el espacio de trabajo"
            description={error}
            actionLabel="Reintentar"
            onAction={refresh}
          />
        ) : isLoading && !workspace ? (
          <RouteLoader />
        ) : (
          <Suspense fallback={<RouteLoader />}>
            <Outlet />
          </Suspense>
        )}
      </main>
    </div>
  );
}
