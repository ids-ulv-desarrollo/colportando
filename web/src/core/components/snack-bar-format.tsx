import { useEffect, useState } from 'react';
import styles from './snack-bar-format.module.css';

export interface SnackBarFormatProps {
  message: string;
  type?: 'success' | 'error' | 'info';
}

// Notificación flotante temporal para retroalimentación al usuario.
export function SnackBarFormat({ message, type = 'info' }: SnackBarFormatProps) {
  const [dismissedMessage, setDismissedMessage] = useState<string | null>(null);
  const visible = Boolean(message) && dismissedMessage !== message;

  useEffect(() => {
    if (!message) return;
    const timer = setTimeout(() => setDismissedMessage(message), 5000);
    return () => clearTimeout(timer);
  }, [message]);

  if (!visible) return null;

  return (
    <div
      className={`${styles.snackbar} ${styles[type]}`}
      role={type === 'error' ? 'alert' : 'status'}
    >
      <span>{message}</span>
      <button
        type="button"
        className={styles.closeBtn}
        onClick={() => setDismissedMessage(message)}
        aria-label="Cerrar"
      >
        ×
      </button>
    </div>
  );
}
