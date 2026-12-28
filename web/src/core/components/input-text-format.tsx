import { useState } from 'react';
import type { ChangeEvent, FormEvent, InputHTMLAttributes, KeyboardEvent, ReactNode } from 'react';
import { AppIcon } from '../theme/app_icon';
import { ButtonFormat } from './button-format';
import styles from './input-text-format.module.css';

export interface InputTextFormatProps
  extends Omit<InputHTMLAttributes<HTMLInputElement>, 'onChange'> {
  label?: string;
  helperText?: string;
  prefixIcon?: ReactNode;
  appearance?: 'default' | 'dark';
  isSuccess?: boolean;
  multiline?: boolean;
  rows?: number;
  validator?: (value?: string | null) => string | null;
  onChange?: (e: ChangeEvent<HTMLInputElement | HTMLTextAreaElement>) => void;
}

// Campo de entrada reutilizable con validación, ícono prefijo y soporte para contraseña.
export function InputTextFormat({
  label, helperText, prefixIcon, appearance = 'default', isSuccess = false, multiline = false, rows = 4, validator, value = '', onChange, maxLength, className, type, ...rest
}: InputTextFormatProps) {
  const [error, setError] = useState<string | null>(null);
  const [showPassword, setShowPassword] = useState(false);
  const isPassword = type === 'password';
  const validationError = validator ? validator(String(value)) : null;

  const handleChange = (e: ChangeEvent<HTMLInputElement | HTMLTextAreaElement>) => {
    if (validator) setError(validator(e.target.value));
    onChange?.(e);
    if (!multiline && maxLength === 1 && e.target.value) {
      const inputs = Array.from(e.target.form?.querySelectorAll('input') || []);
      inputs[inputs.indexOf(e.target as HTMLInputElement) + 1]?.focus();
    }
  };

  const handleKeyDown = (e: KeyboardEvent<HTMLInputElement>) => {
    if (maxLength === 1 && e.key === 'Backspace' && !value) {
      const inputs = Array.from(e.currentTarget.form?.querySelectorAll('input') || []);
      inputs[inputs.indexOf(e.currentTarget) - 1]?.focus();
    }
    rest.onKeyDown?.(e);
  };

  const handleInvalid = (e: FormEvent<HTMLInputElement | HTMLTextAreaElement>) => {
    e.preventDefault();
    if (validator) setError(validationError);
  };

  return (
    <div className={`${styles.wrapper} ${appearance === 'dark' ? styles.dark : ''} ${isSuccess ? styles.isSuccess : ''} ${error ? styles.hasError : ''} ${className || ''}`.trim()}>
      {label && <label className={styles.label}>{label}</label>}
      <div className={styles.inputContainer}>
        {prefixIcon && !multiline && <span className={styles.prefix}>{prefixIcon}</span>}
        {multiline ? (
          <textarea
            ref={(el) => el?.setCustomValidity(validationError || '')}
            rows={rows}
            value={value}
            maxLength={maxLength}
            placeholder={rest.placeholder}
            required={rest.required}
            disabled={rest.disabled}
            onChange={handleChange}
            onInvalid={handleInvalid}
            className={`${styles.input} ${styles.textarea}`}
          />
        ) : (
          <>
            <input
              ref={(el) => el?.setCustomValidity(validationError || '')}
              type={isPassword && showPassword ? 'text' : type}
              value={value}
              maxLength={maxLength}
              onChange={handleChange}
              onInvalid={handleInvalid}
              onKeyDown={handleKeyDown}
              onFocus={(e) => {
                if (maxLength === 1) e.target.select();
                rest.onFocus?.(e);
              }}
              className={`${styles.input} ${maxLength === 1 ? styles.singleChar : ''}`.trim()}
              {...rest}
            />
            {isPassword && (
              <ButtonFormat
                type="button"
                variant="icon"
                onClick={() => setShowPassword((prev) => !prev)}
                tabIndex={-1}
                aria-label="Mostrar u ocultar contraseña"
              >
                {showPassword ? <AppIcon.visibilityOff size={18} /> : <AppIcon.visibility size={18} />}
              </ButtonFormat>
            )}
          </>
        )}
      </div>
      {error ? (
        <p className={styles.errorText}>{error}</p>
      ) : (
        helperText && <p className={styles.helperText}>{helperText}</p>
      )}
    </div>
  );
}
