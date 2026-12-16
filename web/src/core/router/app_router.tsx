import type { ReactNode } from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { useAuth } from '@/features/auth/presentation/hooks/useAuth';
import { AccountPage } from '@/features/auth/presentation/pages/account-page';
import { LoginPage } from '@/features/auth/presentation/pages/login-page';
import { RestrictedAccessPage } from '@/features/auth/presentation/pages/restricted-access-page';
import { useWorkspace } from '@/features/workspace/presentation/hooks/useWorkspace';
import { AppShell } from './app-shell';
import { APP_ROUTES } from './routes';
import { SectionShellPage } from './section-shell-page';

const FullScreenLoader = () => (
  <div className="route-loader" aria-label="Verificando sesión">
    <span />
    <span />
    <span />
  </div>
);

function resolveHomeRoute(accessScope: 'saas' | 'admin' | 'restricted'): string {
  if (accessScope === 'saas') return APP_ROUTES.saasDashboard;
  if (accessScope === 'admin') return APP_ROUTES.adminSupervision;
  return APP_ROUTES.restricted;
}

function GuestRoute({ children }: { children: ReactNode }) {
  const { data: user, isCheckingSession: authLoading } = useAuth();
  const { accessScope, isLoading: workspaceLoading, data: workspace } = useWorkspace();

  if (authLoading || (user && workspaceLoading && !workspace)) return <FullScreenLoader />;
  if (user) return <Navigate to={resolveHomeRoute(accessScope)} replace />;
  return <>{children}</>;
}

function ProtectedScopeRoute({ allowedScope, children }: { allowedScope: 'saas' | 'admin' | 'restricted'; children: ReactNode }) {
  const { data: user, isCheckingSession: authLoading } = useAuth();
  const { accessScope, isLoading: workspaceLoading, data: workspace } = useWorkspace();

  if (authLoading || (user && workspaceLoading && !workspace)) return <FullScreenLoader />;
  if (!user) return <Navigate to={APP_ROUTES.login} replace />;
  if (workspace && accessScope !== allowedScope) return <Navigate to={resolveHomeRoute(accessScope)} replace />;
  return <>{children}</>;
}

function RootRedirect() {
  const { data: user, isCheckingSession: authLoading } = useAuth();
  const { accessScope, isLoading: workspaceLoading, data: workspace } = useWorkspace();

  if (authLoading || (user && workspaceLoading && !workspace)) return <FullScreenLoader />;
  if (!user) return <Navigate to={APP_ROUTES.login} replace />;
  return <Navigate to={resolveHomeRoute(accessScope)} replace />;
}

// Enrutador principal con separación entre portal SaaS y portal administrativo.
export function AppRouter() {
  return (
    <BrowserRouter>
      <Routes>
        <Route path={APP_ROUTES.login} element={<GuestRoute><LoginPage initialFace="login" /></GuestRoute>} />
        <Route path={APP_ROUTES.forgotPassword} element={<LoginPage initialFace="forgot" />} />
        <Route path={APP_ROUTES.restricted} element={<ProtectedScopeRoute allowedScope="restricted"><RestrictedAccessPage /></ProtectedScopeRoute>} />

        <Route path={APP_ROUTES.saasRoot} element={<ProtectedScopeRoute allowedScope="saas"><AppShell scope="saas" /></ProtectedScopeRoute>}>
          <Route index element={<Navigate to={APP_ROUTES.saasDashboard} replace />} />
          <Route path="dashboard" element={<SectionShellPage breadcrumb="SaaS / Inicio" title="Dashboard" description="Vista general de clubes, suscripciones y actividad de la plataforma." requiresClubContext={false} />} />
          <Route path="clubs" element={<SectionShellPage breadcrumb="SaaS / Clubes" title="Clubes" description="Gestión de tenants, clubes registrados y estado de suscripción." requiresClubContext={false} />} />
          <Route path="subscriptions" element={<SectionShellPage breadcrumb="SaaS / Suscripción" title="Suscripciones" description="Administración de planes, promociones y modalidades vigentes." requiresClubContext={false} />} />
          <Route path="trials" element={<SectionShellPage breadcrumb="SaaS / Prueba" title="Prueba gratuita" description="Políticas de vigencia, prórrogas y recordatorios de vencimiento." requiresClubContext={false} />} />
          <Route path="notices" element={<SectionShellPage breadcrumb="SaaS / Avisos" title="Avisos y notificaciones" description="Comunicados globales y centro de notificaciones de la plataforma." requiresClubContext={false} />} />
          <Route path="audit" element={<SectionShellPage breadcrumb="SaaS / Auditoría" title="Auditoría" description="Bitácora de cambios y acciones realizadas en la plataforma SaaS." requiresClubContext={false} />} />
          <Route path="settings" element={<SectionShellPage breadcrumb="SaaS / Configuración" title="Configuración" description="Parámetros generales, perfil del operador y seguridad de la cuenta." requiresClubContext={false} />} />
          <Route path="account" element={<AccountPage />} />
        </Route>

        <Route path={APP_ROUTES.adminRoot} element={<ProtectedScopeRoute allowedScope="admin"><AppShell scope="admin" /></ProtectedScopeRoute>}>
          <Route index element={<Navigate to={APP_ROUTES.adminSupervision} replace />} />
          <Route path="supervision" element={<SectionShellPage breadcrumb="Administración / Supervisión del club" title="Supervisión del club" description="Resumen operativo de participaciones, grupos y seguimiento de la campaña." />} />
          <Route path="campaigns" element={<SectionShellPage breadcrumb="Administración / Campañas" title="Campañas" description="Planificación, estado y consulta de campañas operativas del club." />} />
          <Route path="tracking" element={<SectionShellPage breadcrumb="Directiva / Seguimiento" title="Seguimiento" description="Control de inscripciones, asignación a grupos, campos y solicitudes de cambio." />} />
          <Route path="participants" element={<SectionShellPage breadcrumb="Directiva / Participantes" title="Participantes" description="Miembros del club, invitaciones y participaciones activas en campaña." />} />
          <Route path="trainings" element={<SectionShellPage breadcrumb="Directiva / Capacitaciones" title="Capacitaciones" description="Programas, versiones, sesiones y criterios de promoción." />} />
          <Route path="reports" element={<SectionShellPage breadcrumb="Administración / Reportes" title="Reportes" description="Vista previa y generación de reportes operativos de campaña." />} />
          <Route path="history" element={<SectionShellPage breadcrumb="Directiva / Historial" title="Historial" description="Registro histórico de movimientos, transiciones y resoluciones del club." />} />
          <Route path="finance" element={<SectionShellPage breadcrumb="Finanzas / Resumen" title="Resumen financiero" description="Consolidado de depósitos validados, pendientes y bonificaciones." />} />
          <Route path="finance/deposits" element={<SectionShellPage breadcrumb="Finanzas / Depósitos" title="Depósitos" description="Validación y seguimiento de depósitos por grupo y participante." />} />
          <Route path="finance/bulletins" element={<SectionShellPage breadcrumb="Finanzas / Boletines" title="Boletines financieros" description="Emisión y cierre de boletines financieros por campaña." />} />
          <Route path="finance/bonuses" element={<SectionShellPage breadcrumb="Finanzas / Bonificaciones" title="Bonificaciones" description="Cálculo, aprobación y pago de bonificaciones." />} />
          <Route path="finance/rules" element={<SectionShellPage breadcrumb="Finanzas / Reglas de bonificación" title="Reglas de bonificación" description="Configuración y versiones de reglas de bonificación." />} />
          <Route path="account" element={<AccountPage />} />
        </Route>

        <Route path="/" element={<RootRedirect />} />
        <Route path="*" element={<RootRedirect />} />
      </Routes>
    </BrowserRouter >
  );
}
