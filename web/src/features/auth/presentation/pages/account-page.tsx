import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ContainerFormat } from '@/core/components/container-format';
import { DialogFormat } from '@/core/components/dialog-format';
import { APP_ROUTES } from '@/core/router/routes';
import { AppIcon } from '@/core/theme/app_icon';
import { useThemeMode } from '@/core/theme/use-theme-mode';
import type { ThemeMode } from '@/core/theme/use-theme-mode';
import { GlobalLabels } from '@/core/utils/global_labels';
import { getClubRoleCodes } from '@/features/workspace/domain/entities/workspace';
import { useWorkspace } from '@/features/workspace/presentation/hooks/useWorkspace';
import { useAuth } from '../hooks/useAuth';
import styles from './account-page.module.css';

const getInitials = (email?: string | null) => {
  const clean = (email ?? '').trim();
  if (!clean) return 'U';
  const local = clean.split('@')[0] ?? clean;
  const parts = local.split(/[._\s-]+/).filter(Boolean);
  if (parts.length >= 2) return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
  return local.slice(0, 2).toUpperCase();
};

const THEME_OPTIONS: { value: ThemeMode; label: string; icon: typeof AppIcon.systemTheme }[] = [
  { value: 'system', label: 'Sistema', icon: AppIcon.systemTheme },
  { value: 'light', label: 'Claro', icon: AppIcon.sun },
  { value: 'dark', label: 'Oscuro', icon: AppIcon.moon },
];

// Vista de perfil responsiva con resumen de cuenta, clubes, apariencia y acciones.
export function AccountPage() {
  const navigate = useNavigate();
  const { data: user, logout, isLoading } = useAuth();
  const { data: workspace } = useWorkspace();
  const { themeMode, setThemeMode } = useThemeMode();
  const [confirmLogout, setConfirmLogout] = useState(false);

  const clubs = workspace?.clubs ?? [];

  return (
    <section className={styles.profilePage}>
      <div className={styles.profileGrid}>
        <div className={styles.column}>
          <ContainerFormat className={styles.profileHero}>
            <div className={styles.avatar}>{getInitials(user?.email)}</div>
            <h3 className={styles.emailText}>{user?.email ?? 'Usuario'}</h3>
            {user?.status && (
              <span className={styles.statusChip}>
                <span className={styles.dot} style={{ backgroundColor: GlobalLabels.statusColor(user.status) }} />
                Cuenta: {GlobalLabels.translate(user.status)}
              </span>
            )}
          </ContainerFormat>

          <span className={styles.sectionTitle}>Clubes y membresías</span>

          {clubs.length === 0 ? (
            <ContainerFormat>
              <p className={styles.emptyText}>Sin clubes disponibles</p>
            </ContainerFormat>
          ) : (
            clubs.map((club) => {
              const roles = getClubRoleCodes(club);
              return (
                <ContainerFormat key={club.clubId} className={styles.clubCard}>
                  <div>
                    <h3 className={styles.clubTitle}>{club.clubName}</h3>
                    <p className={styles.clubInstitution}>{club.institutionName}</p>
                  </div>
                  <div className={styles.statusRow}>
                    <span className={styles.dot} style={{ backgroundColor: GlobalLabels.statusColor(club.membership?.status) }} />
                    <span>Membresía: {GlobalLabels.translate(club.membership?.status)} · {GlobalLabels.translate(club.membership?.condition)}</span>
                  </div>
                  <p className={styles.rolesText}>
                    Roles: {roles.length > 0 ? roles.map((r) => GlobalLabels.translate(r)).join(', ') : 'Sin roles asignados'}
                  </p>
                </ContainerFormat>
              );
            })
          )}
        </div>

        <div className={styles.column}>
          <span className={styles.sectionTitle}>Apariencia</span>

          <ContainerFormat className={styles.themeCard}>
            <div className={styles.themeSegmented} role="radiogroup" aria-label="Tema de la aplicación">
              {THEME_OPTIONS.map((opt) => {
                const Icon = opt.icon;
                const active = themeMode === opt.value;
                return (
                  <button
                    key={opt.value}
                    type="button"
                    role="radio"
                    aria-checked={active}
                    className={`${styles.themeOption} ${active ? styles.themeOptionActive : ''}`}
                    onClick={(e) => setThemeMode(opt.value, e)}
                  >
                    <Icon size={16} />
                    <span>{opt.label}</span>
                  </button>
                );
              })}
            </div>
          </ContainerFormat>

          <span className={styles.sectionTitle}>Configuración de cuenta</span>

          <ContainerFormat className={styles.actionsCard}>
            <button
              type="button"
              className={styles.actionRow}
              onClick={() => navigate(APP_ROUTES.forgotPassword, { state: { fromProfile: true, email: user?.email } })}
            >
              <span className={styles.actionIcon}><AppIcon.lockOutline size={18} /></span>
              <span className={styles.actionText}>
                <strong>Cambiar contraseña</strong>
                <span>Solicita un código para actualizar tu clave</span>
              </span>
              <AppIcon.arrowRight size={18} />
            </button>
          </ContainerFormat>

          <ContainerFormat className={styles.actionsCard}>
            <button type="button" className={styles.actionRow} onClick={() => setConfirmLogout(true)}>
              <span className={styles.actionIcon}><AppIcon.logout size={18} /></span>
              <span className={styles.actionText}>
                <strong>Cerrar sesión</strong>
                <span>Finaliza la sesión actual en este dispositivo</span>
              </span>
              <AppIcon.arrowRight size={18} />
            </button>
          </ContainerFormat>
        </div>
      </div>

      <DialogFormat
        open={confirmLogout}
        title="Cerrar sesión"
        message="¿Seguro que deseas cerrar tu sesión en este dispositivo?"
        confirmLabel="Cerrar sesión"
        danger
        isLoading={isLoading}
        onCancel={() => setConfirmLogout(false)}
        onConfirm={async () => {
          setConfirmLogout(false);
          await logout();
        }}
      />
    </section>
  );
}
