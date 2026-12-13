import { useState } from 'react';
import type { FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { ButtonFormat } from '@/core/components/button-format';
import { SnackBarFormat } from '@/core/components/snack-bar-format';
import { InputTextFormat } from '@/core/components/input-text-format';
import { APP_ROUTES } from '@/core/router/routes';
import { AppIcon } from '@/core/theme/app_icon';
import { AppValidators } from '@/core/utils/app_validators';
import { useAuth } from '../hooks/useAuth';
import styles from './login-page.module.css';

// Pantalla de inicio de sesión fiel al diseño SAAS login de Figma.
export function LoginPage() {
  const { isLoading, error, login, clearError } = useAuth();
  const [form, setForm] = useState({ email: '', password: '' });

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    clearError();
    await login({ email: form.email.trim(), password: form.password });
  };

  return (
    <div className={styles.page}>
      <div className={`${styles.splitLayout} page-enter`}>
        <div className={styles.hero}>
          <div className={styles.brandRow}>
            <img src="/logo.svg" alt="" className={styles.brandLogo} />
            <span className={styles.brandName}>Colportando</span>
          </div>
          <h1 className={styles.heroTitle}>Tu centro de control comienza aquí</h1>
        </div>

        <div className={styles.card}>
          <h2 className={styles.cardTitle}>Iniciar sesión</h2>
          <p className={styles.cardSubtitle}>Ingresa tus credenciales para continuar.</p>

          <form className={styles.form} onSubmit={handleSubmit}>
            <InputTextFormat
              type="email"
              appearance="dark"
              placeholder="Correo electrónico"
              prefixIcon={<AppIcon.person size={18} />}
              value={form.email}
              onChange={(e) => setForm((prev) => ({ ...prev, email: e.target.value }))}
              validator={AppValidators.validateEmail}
              required
            />

            <InputTextFormat
              type="password"
              appearance="dark"
              placeholder="Contraseña"
              prefixIcon={<AppIcon.lockOutline size={18} />}
              value={form.password}
              onChange={(e) => setForm((prev) => ({ ...prev, password: e.target.value }))}
              validator={AppValidators.validatePassword}
              required
            />

            <ButtonFormat type="submit" variant="light" size="lg" fullWidth isLoading={isLoading} isError={Boolean(error)}>
              Acceso
            </ButtonFormat>

            <div className={styles.links}>
              <Link to={APP_ROUTES.forgotPassword} className={styles.link}>
                ¿Se te olvidó tu contraseña?
              </Link>
            </div>
          </form>
        </div>
      </div>

      {error && <SnackBarFormat message={error} type="error" />}
    </div>
  );
}
