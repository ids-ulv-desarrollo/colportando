import { ButtonFormat } from '@/core/components/button-format';
import { StateViewFormat } from '@/core/components/state-view-format';
import { AppIcon } from '@/core/theme/app_icon';
import { useAuth } from '../hooks/useAuth';
import styles from './login-page.module.css';

// Vista de bloqueo cuando la cuenta autenticada no tiene rol SaaS ni administrativo.
export function RestrictedAccessPage() {
  const { data: user, logout, isLoading } = useAuth();

  return (
    <div className={styles.page}>
      <div className={`${styles.restrictedWrap} page-enter`}>
        <StateViewFormat
          icon={<AppIcon.noAccounts size={24} />}
          title="Acceso solo para administración"
          description={`La cuenta ${user?.email ?? ''} no tiene permisos de administración SaaS ni de directiva en un club. Usa la aplicación móvil de Colportando para tu rol operativo.`}
        />
        <div className="row-end">
          <ButtonFormat variant="light" onClick={logout} isLoading={isLoading}>
            <AppIcon.logout size={18} />
            Cerrar sesión
          </ButtonFormat>
        </div>
      </div>
    </div>
  );
}
