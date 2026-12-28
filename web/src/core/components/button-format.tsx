import { useEffect, useRef, useState } from 'react';
import type { ButtonHTMLAttributes } from 'react';
import styles from './button-format.module.css';

export type ButtonFormatVariant = 'primary' | 'secondary' | 'outline' | 'ghost' | 'icon' | 'danger' | 'light';
export type ButtonFormatSize = 'normal' | 'lg';

export interface ButtonFormatProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonFormatVariant;
  size?: ButtonFormatSize;
  fullWidth?: boolean;
  isLoading?: boolean;
  isError?: boolean;
}

// Botón reutilizable que anima éxito (check) o error (shake) al terminar isLoading.
export function ButtonFormat({ children, variant = 'primary', size = 'normal', fullWidth = false, isLoading = false, isError = false, className, disabled, ...rest }: ButtonFormatProps) {
  const [feedback, setFeedback] = useState<'idle' | 'success' | 'error'>('idle');
  const prevLoadingRef = useRef(isLoading);
  const triggeredRef = useRef(false);

  useEffect(() => {
    const finished = prevLoadingRef.current && !isLoading;
    prevLoadingRef.current = isLoading;
    if (!finished || !triggeredRef.current) return;
    triggeredRef.current = false;
    const next = isError ? 'error' : 'success';
    const startTimer = setTimeout(() => setFeedback(next), 0);
    const resetTimer = setTimeout(() => setFeedback('idle'), next === 'error' ? 380 : 750);
    return () => {
      clearTimeout(startTimer);
      clearTimeout(resetTimer);
    };
  }, [isLoading, isError]);

  const classNames = [
    styles.button,
    styles[variant],
    size === 'lg' ? styles.lg : '',
    fullWidth ? styles.fullWidth : '',
    isLoading ? styles.loading : '',
    feedback === 'success' ? styles.successState : '',
    feedback === 'error' ? styles.errorState : '',
    className || '',
  ]
    .filter(Boolean)
    .join(' ');

  return (
    <button
      className={classNames}
      disabled={disabled || isLoading}
      {...rest}
      onClick={(e) => {
        triggeredRef.current = true;
        rest.onClick?.(e);
      }}
    >
      {isLoading ? (
        <span className={styles.spinner} aria-label="Cargando" />
      ) : feedback === 'success' ? (
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.8" strokeLinecap="round" strokeLinejoin="round" aria-label="Listo">
          <polyline points="20 6 9 17 4 12" />
        </svg>
      ) : (
        children
      )}
    </button>
  );
}
