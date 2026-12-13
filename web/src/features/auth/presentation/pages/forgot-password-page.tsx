import { useState } from 'react';
import type { ClipboardEvent, FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ButtonFormat } from '@/core/components/button-format';
import { SnackBarFormat } from '@/core/components/snack-bar-format';
import { InputTextFormat } from '@/core/components/input-text-format';
import { APP_ROUTES } from '@/core/router/routes';
import { AppIcon } from '@/core/theme/app_icon';
import { AppValidators } from '@/core/utils/app_validators';
import { useAuth } from '../hooks/useAuth';
import styles from './login-page.module.css';

// Flujo de recuperación de contraseña conectado a los endpoints reales de auth.
export function ForgotPasswordPage() {
  const navigate = useNavigate();
  const { isLoading, error, requestPasswordReset, confirmPasswordReset, clearError } = useAuth();
  const [step, setStep] = useState<'request' | 'confirm'>('request');
  const [notice, setNotice] = useState('');
  const [isCodeSuccess, setIsCodeSuccess] = useState(false);
  const [form, setForm] = useState({ email: '', code: '', newPassword: '', confirmPassword: '' });
  const codeChars = Array.from({ length: 8 }, (_, idx) => form.code[idx] ?? '');

  const updateOtpDigit = (idx: number, raw: string) => {
    const clean = raw.replace(/\D/g, '');
    const next = [...codeChars];
    next[idx] = clean.slice(-1);
    setForm((prev) => ({ ...prev, code: next.join('') }));
  };

  const handleOtpPaste = (e: ClipboardEvent<HTMLInputElement>) => {
    const pasted = e.clipboardData.getData('text').replace(/\D/g, '').slice(0, 8);
    if (pasted.length <= 1) return;
    e.preventDefault();
    setForm((prev) => ({ ...prev, code: pasted }));
  };

  const handleRequest = async (e: FormEvent) => {
    e.preventDefault();
    clearError();
    setNotice('');
    const ok = await requestPasswordReset({ email: form.email.trim() });
    if (ok) {
      setNotice('Enviamos un código de verificación a tu correo.');
      setTimeout(() => setStep('confirm'), 650);
    }
  };

  const handleConfirm = async (e: FormEvent) => {
    e.preventDefault();
    clearError();
    setNotice('');
    if (AppValidators.validateEightDigitCode(form.code)) return;
    const ok = await confirmPasswordReset({ email: form.email.trim(), code: form.code.trim(), newPassword: form.newPassword });
    if (ok) {
      setIsCodeSuccess(true);
      setNotice('Contraseña actualizada. Redirigiendo al inicio de sesión...');
      setTimeout(() => navigate(APP_ROUTES.login, { replace: true }), 950);
    }
  };

  return (
    <div className={styles.page}>
      <div className={`${styles.splitLayout} page-enter`}>
        <div className={styles.hero}>
          <div className={styles.brandRow}>
            <img src="/logo.svg" alt="" className={styles.brandLogo} />
            <span className={styles.brandName}>Colportando</span>
          </div>
        </div>

        <div className={styles.card}>
          <h2 className={styles.cardTitle}>
            {step === 'request' ? 'Recuperar contraseña' : 'Restablecer contraseña'}
          </h2>
          <p className={styles.cardSubtitle}>
            {step === 'request'
              ? 'Ingresa tu correo para recibir el código de 8 dígitos.'
              : `Se envió un código a ${form.email.trim()}.`}
          </p>

          <form className={styles.form} onSubmit={step === 'request' ? handleRequest : handleConfirm}>
            <InputTextFormat
              type="email"
              appearance="dark"
              placeholder="Correo electrónico"
              prefixIcon={<AppIcon.email size={18} />}
              value={form.email}
              disabled={step === 'confirm'}
              onChange={(e) => setForm((prev) => ({ ...prev, email: e.target.value }))}
              validator={AppValidators.validateEmail}
              required
            />

            {step === 'confirm' && (
              <>
                <div className={`${styles.otpGrid} ${isCodeSuccess ? styles.otpGridSuccess : ''}`.trim()} onPaste={handleOtpPaste}>
                  {codeChars.map((char, idx) => (
                    <InputTextFormat
                      key={idx}
                      appearance="dark"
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
                  appearance="dark"
                  placeholder="Nueva contraseña (mínimo 12 caracteres)"
                  prefixIcon={<AppIcon.password size={18} />}
                  value={form.newPassword}
                  onChange={(e) => setForm((prev) => ({ ...prev, newPassword: e.target.value }))}
                  validator={AppValidators.validatePassword}
                  required
                />
                <InputTextFormat
                  type="password"
                  appearance="dark"
                  placeholder="Confirmar contraseña"
                  prefixIcon={<AppIcon.password size={18} />}
                  value={form.confirmPassword}
                  onChange={(e) => setForm((prev) => ({ ...prev, confirmPassword: e.target.value }))}
                  validator={(val) => AppValidators.validateConfirmPassword(val, form.newPassword)}
                  required
                />
              </>
            )}

            <ButtonFormat type="submit" variant="light" size="lg" fullWidth isLoading={isLoading} isError={Boolean(error)}>
              {step === 'request' ? 'Enviar código' : 'Guardar contraseña'}
            </ButtonFormat>

            <div className={styles.links}>
              <Link to={APP_ROUTES.login} className={styles.link}>
                Volver a iniciar sesión
              </Link>
            </div>
          </form>
        </div>
      </div>

      {error && <SnackBarFormat message={error} type="error" />}
      {notice && <SnackBarFormat message={notice} type="success" />}
    </div>
  );
}
