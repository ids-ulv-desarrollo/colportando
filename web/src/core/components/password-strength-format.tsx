import styles from './password-strength-format.module.css';

interface StrengthInfo {
  percent: number;
  color: string;
  label: string;
}

function evaluateStrength(text: string): StrengthInfo | null {
  if (!text) return null;
  if (text.length < 12) return { percent: 33, color: 'var(--color-error)', label: 'Débil' };

  const hasLetters = /[a-zA-Z]/.test(text);
  const hasNumbers = /\d/.test(text);
  const hasSpecial = /[\W_]/.test(text);

  if (hasLetters && hasNumbers && hasSpecial) {
    return { percent: 100, color: 'var(--color-primary)', label: 'Fuerte' };
  }
  return { percent: 66, color: 'var(--color-warning)', label: 'Media' };
}

// Indicador dinámico de seguridad de contraseña alineado con PasswordStrengthFormat de móvil.
export function PasswordStrengthFormat({ password }: { password: string }) {
  const strength = evaluateStrength(password);
  if (!strength) return null;

  return (
    <div className={styles.row} aria-live="polite">
      <div className={styles.track}>
        <div
          className={styles.fill}
          style={{ width: `${strength.percent}%`, backgroundColor: strength.color }}
        />
      </div>
      <span className={styles.label} style={{ color: strength.color }}>
        {strength.label}
      </span>
    </div>
  );
}
