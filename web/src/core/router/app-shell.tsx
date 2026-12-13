import { Suspense, useState } from 'react';
import { Outlet, useLocation, useNavigate } from 'react-router-dom';
import { BottomBarFormat } from '@/core/components/bottom-bar-format';
import { DialogFormat } from '@/core/components/dialog-format';
import { SelectFormat } from '@/core/components/select-format';
import { SideBarFormat } from '@/core/components/side-bar-format';
import { SnackBarFormat } from '@/core/components/snack-bar-format';
import { StateViewFormat } from '@/core/components/state-view-format';
import { AppIcon } from '@/core/theme/app_icon';
import { useAuth } from '@/features/auth/presentation/hooks/useAuth';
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

// Marco principal compartido para los portales SaaS y Administrativo.
export function AppShell({ scope }: { scope: 'saas' | 'admin' }) {
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const { data: user, logout } = useAuth();
  const { activeClub, activeCampaign, campaigns, data: workspace, isLoading, error, selectClub, selectCampaign, refresh } = useWorkspace();
  const [confirmLogout, setConfirmLogout] = useState(false);
  const [mobileDrawerOpen, setMobileDrawerOpen] = useState(false);

  const navConfig = getRoleNavigation(scope, activeClub);
  const clubOptions = (workspace?.clubs ?? []).map((club) => ({ value: club.clubId, label: `${club.clubName} · ${club.institutionName}` }));
  const campaignOptions = campaigns.map((campaign) => ({ value: campaign.campaignId, label: campaign.name }));

  const selectors =
    scope === 'admin' ? (
      <>
        {clubOptions.length > 0 && (
          <SelectFormat
            compact
            searchable={clubOptions.length > 4}
            placeholder="Seleccionar club"
            options={clubOptions}
            value={activeClub?.clubId ?? ''}
            onChange={selectClub}
          />
        )}
        {campaignOptions.length > 0 && (
          <SelectFormat
            compact
            searchable={campaignOptions.length > 4}
            placeholder="Todas las campañas"
            options={campaignOptions}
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
        sectionTitle={navConfig.sectionTitle}
        headerSlot={selectors}
        onBrandClick={() => navigate(scope === 'saas' ? APP_ROUTES.saasDashboard : APP_ROUTES.adminSupervision)}
        onLogout={() => setConfirmLogout(true)}
      />

      {mobileDrawerOpen && (
        <SideBarFormat
          isDrawer
          mode="expanded"
          items={navConfig.items}
          sectionTitle={navConfig.sectionTitle}
          headerSlot={selectors}
          onCloseDrawer={() => setMobileDrawerOpen(false)}
          onBrandClick={() => navigate(scope === 'saas' ? APP_ROUTES.saasDashboard : APP_ROUTES.adminSupervision)}
          onLogout={() => setConfirmLogout(true)}
        />
      )}

      <BottomBarFormat items={navConfig.items} />

      <main className={styles.content}>
        <div className={styles.topbar}>
          <button
            type="button"
            className={styles.mobileMenuBtn}
            onClick={() => setMobileDrawerOpen(true)}
            aria-label="Abrir menú"
            title="Menú"
          >
            <AppIcon.menu size={20} />
          </button>
          <span className={styles.accountMeta}>{user?.email}</span>
        </div>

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
            <div key={pathname} className="page-enter">
              <Outlet />
            </div>
          </Suspense>
        )}
      </main>

      <DialogFormat
        open={confirmLogout}
        title="Cerrar sesión"
        message="¿Deseas salir del portal web de Colportando?"
        confirmLabel="Confirmar"
        danger
        onCancel={() => setConfirmLogout(false)}
        onConfirm={async () => {
          setConfirmLogout(false);
          await logout();
        }}
      />

      {error && <SnackBarFormat message={error} type="error" />}
    </div>
  );
}
