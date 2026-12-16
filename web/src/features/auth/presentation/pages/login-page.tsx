import { useState } from 'react';
import type { ClipboardEvent, FormEvent } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { ButtonFormat } from '@/core/components/button-format';
import { SnackBarFormat } from '@/core/components/snack-bar-format';
import { InputTextFormat } from '@/core/components/input-text-format';
import { PasswordStrengthFormat } from '@/core/components/password-strength-format';
import { APP_ROUTES } from '@/core/router/routes';
import { AppIcon } from '@/core/theme/app_icon';
import { AppValidators } from '@/core/utils/app_validators';
import { useAuth } from '../hooks/useAuth';
import styles from './login-page.module.css';

type AuthView = 'login' | 'request' | 'confirm';

// Pantalla de autenticación con tarjeta glass giratoria 3D en cada cambio de paso.
export function LoginPage({ initialFace = 'login' }: { initialFace?: 'login' | 'forgot' }) {
  const navigate = useNavigate();
  const location = useLocation();
  const locationState = location.state as { fromProfile?: boolean; email?: string } | null;
  const fromProfile = Boolean(locationState?.fromProfile);
  const { isLoading, error, login, logout, requestPasswordReset, confirmPasswordReset, clearError } = useAuth();
  const [turns, setTurns] = useState(initialFace === 'forgot' ? 1 : 0);
  const [faces, setFaces] = useState<[AuthView, AuthView]>(initialFace === 'forgot' ? ['login', 'request'] : ['login', 'request']);
  const [notice, setNotice] = useState('');
  const [isCodeSuccess, setIsCodeSuccess] = useState(false);
  const [loginForm, setLoginForm] = useState({ email: '', password: '' });
  const [resetForm, setResetForm] = useState({
    email: fromProfile ? (locationState?.email ?? '') : '',
    code: '',
    newPassword: '',
    confirmPassword: '',
  });
  const codeChars = Array.from({ length: 8 }, (_, idx) => resetForm.code[idx] ?? '');
  const activeSide = turns % 2;
  const activeView = faces[activeSide];

  const flipTo = (nextView: AuthView) => {
    clearError();
    setNotice('');
    const nextSide = (turns + 1) % 2;
    setFaces((prev) => (nextSide === 0 ? [nextView, prev[1]] : [prev[0], nextView]));
    setTurns((t) => t + 1);
  };

  const handleLogin = async (e: FormEvent) => {
    e.preventDefault();
    clearError();
    await login({ email: loginForm.email.trim(), password: loginForm.password });
  };

  const updateOtpDigit = (idx: number, raw: string) => {
    const clean = raw.replace(/\D/g, '');
    const next = [...codeChars];
    next[idx] = clean.slice(-1);
    setResetForm((prev) => ({ ...prev, code: next.join('') }));
  };

  const handleOtpPaste = (e: ClipboardEvent<HTMLInputElement>) => {
    const pasted = e.clipboardData.getData('text').replace(/\D/g, '').slice(0, 8);
    if (pasted.length <= 1) return;
    e.preventDefault();
    setResetForm((prev) => ({ ...prev, code: pasted }));
  };

  const handleRequestReset = async (e: FormEvent) => {
    e.preventDefault();
    clearError();
    setNotice('');
    const ok = await requestPasswordReset({ email: resetForm.email.trim() });
    if (ok) {
      setNotice('Enviamos un código de verificación a tu correo.');
      setTimeout(() => flipTo('confirm'), 550);
    }
  };

  const handleConfirmReset = async (e: FormEvent) => {
    e.preventDefault();
    clearError();
    setNotice('');
    if (AppValidators.validateEightDigitCode(resetForm.code)) return;
    const ok = await confirmPasswordReset({ email: resetForm.email.trim(), code: resetForm.code.trim(), newPassword: resetForm.newPassword });
    if (ok) {
      if (fromProfile) await logout();
      setIsCodeSuccess(true);
      setNotice('Contraseña actualizada. Inicia sesión con tu nueva contraseña.');
      setTimeout(() => {
        setIsCodeSuccess(false);
        setResetForm({ email: resetForm.email, code: '', newPassword: '', confirmPassword: '' });
        if (fromProfile) navigate(APP_ROUTES.login, { replace: true });
        else flipTo('login');
      }, 950);
    }
  };

  const renderFace = (view: AuthView) => {
    if (view === 'login') {
      return (
        <>
          <h2 className={styles.cardTitle}>Iniciar sesión</h2>
          <p className={styles.cardSubtitle}>Ingresa tus credenciales para continuar.</p>
          <form className={styles.form} onSubmit={handleLogin}>
            <InputTextFormat
              type="email"
              placeholder="Correo electrónico"
              prefixIcon={<AppIcon.person size={18} />}
              value={loginForm.email}
              onChange={(e) => setLoginForm((prev) => ({ ...prev, email: e.target.value }))}
              validator={AppValidators.validateEmail}
              required
            />
            <InputTextFormat
              type="password"
              placeholder="Contraseña"
              prefixIcon={<AppIcon.lockOutline size={18} />}
              value={loginForm.password}
              onChange={(e) => setLoginForm((prev) => ({ ...prev, password: e.target.value }))}
              validator={AppValidators.validatePassword}
              required
            />
            <ButtonFormat type="submit" variant="primary" size="lg" fullWidth isLoading={isLoading} isError={Boolean(error)}>
              Acceso
            </ButtonFormat>
            <div className={styles.links}>
              <button type="button" onClick={() => flipTo('request')} className={styles.link}>
                ¿Se te olvidó tu contraseña?
              </button>
            </div>
          </form>
        </>
      );
    }

    return (
      <>
        <h2 className={styles.cardTitle}>{view === 'request' ? 'Recuperar contraseña' : 'Restablecer contraseña'}</h2>
        <p className={styles.cardSubtitle}>
          {view === 'request'
            ? 'Ingresa tu correo para recibir el código de 8 dígitos.'
            : `Se envió un código a ${resetForm.email.trim()}.`}
        </p>
        <form className={styles.form} onSubmit={view === 'request' ? handleRequestReset : handleConfirmReset} autoComplete="off">
          {view === 'request' && (
            <InputTextFormat
              type="email"
              name="recovery-email"
              autoComplete="email"
              placeholder="Correo electrónico"
              prefixIcon={<AppIcon.email size={18} />}
              value={resetForm.email}
              onChange={(e) => setResetForm((prev) => ({ ...prev, email: e.target.value }))}
              validator={AppValidators.validateEmail}
              required
            />
          )}
          {view === 'confirm' && (
            <>
              <div className={`${styles.otpGrid} ${isCodeSuccess ? styles.otpGridSuccess : ''}`.trim()} onPaste={handleOtpPaste}>
                {codeChars.map((char, idx) => (
                  <InputTextFormat
                    key={idx}
                    isSuccess={isCodeSuccess}
                    inputMode="numeric"
                    autoComplete={idx === 0 ? 'one-time-code' : 'off'}
                    maxLength={1}
                    aria-label={`Dígito ${idx + 1}`}
                    value={char}
                    onChange={(e) => updateOtpDigit(idx, e.target.value)}
                    required
                  />
                ))}
              </div>
              <InputTextFormat
                type="password"
                name="new-password"
                autoComplete="new-password"
                placeholder="Nueva contraseña (mínimo 12 caracteres)"
                prefixIcon={<AppIcon.password size={18} />}
                value={resetForm.newPassword}
                onChange={(e) => setResetForm((prev) => ({ ...prev, newPassword: e.target.value }))}
                validator={AppValidators.validatePassword}
                required
              />
              <PasswordStrengthFormat password={resetForm.newPassword} />
              <InputTextFormat
                type="password"
                name="confirm-new-password"
                autoComplete="new-password"
                placeholder="Confirmar contraseña"
                prefixIcon={<AppIcon.password size={18} />}
                value={resetForm.confirmPassword}
                onChange={(e) => setResetForm((prev) => ({ ...prev, confirmPassword: e.target.value }))}
                validator={(val) => AppValidators.validateConfirmPassword(val, resetForm.newPassword)}
                required
              />
            </>
          )}
          <ButtonFormat type="submit" variant="primary" size="lg" fullWidth isLoading={isLoading} isError={Boolean(error)}>
            {view === 'request' ? 'Enviar código' : 'Restablecer contraseña'}
          </ButtonFormat>
          <div className={styles.links}>
            <button
              type="button"
              onClick={() => {
                if (view === 'confirm') flipTo('request');
                else if (fromProfile) navigate(-1);
                else flipTo('login');
              }}
              className={styles.link}
            >
              {view === 'confirm' ? 'Cambiar correo' : fromProfile ? 'Volver al perfil' : 'Volver a iniciar sesión'}
            </button>
          </div>
        </form>
      </>
    );
  };

  return (
    <div className={styles.page}>
      <div className={`${styles.splitLayout} page-enter`}>
        <div className={styles.hero}>
          <div className={styles.brandRow}>
            <img src="/logo.svg" alt="" className={styles.brandLogo} />
            <span className={styles.brandName}>Colportando</span>
          </div>
          <div className={`${styles.heroCollapse} ${activeView === 'login' ? styles.heroCollapseOpen : ''}`} aria-hidden={activeView !== 'login'}>
            <h1 className={styles.heroTitle}>Tu centro de control comienza aquí</h1>
          </div>
        </div>

        <div className={styles.cardScene}>
          <div className={styles.cardFlipper} style={{ transform: `rotateY(${turns * 180}deg)` }}>
            <div className={`${styles.card} ${activeSide !== 0 ? styles.cardHidden : ''}`}>{renderFace(faces[0])}</div>
            <div className={`${styles.card} ${styles.cardBack} ${activeSide !== 1 ? styles.cardHidden : ''}`}>{renderFace(faces[1])}</div>
          </div>
        </div>
      </div>

      {error && <SnackBarFormat message={error} type="error" />}
      {notice && !error && <SnackBarFormat message={notice} type="success" />}
    </div>
  );
}
