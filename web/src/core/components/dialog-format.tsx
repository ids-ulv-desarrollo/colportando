import { useEffect } from 'react';
import type { ReactNode } from 'react';
import { ButtonFormat } from './button-format';
import styles from './dialog-format.module.css';

export interface DialogFormatProps {
  open: boolean;
  title: string;
  message: string;
  confirmLabel?: string;
  cancelLabel?: string;
  danger?: boolean;
  isLoading?: boolean;
  icon?: ReactNode;
  onConfirm: () => void;
  onCancel: () => void;
}

// Modal central reservado únicamente para confirmar acciones críticas.
export function DialogFormat({ open, title, message, confirmLabel = 'Confirmar', cancelLabel = 'Cancelar', danger = false, isLoading = false, icon, onConfirm, onCancel }: DialogFormatProps) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !isLoading) onCancel();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, isLoading, onCancel]);

  if (!open) return null;

  return (
    <div
      className={styles.backdrop}
      onClick={() => !isLoading && onCancel()}
      role="dialog"
      aria-modal="true"
      aria-label={title}
    >
      <div className={styles.dialog} onClick={(e) => e.stopPropagation()}>
        <div className="col-gap">
          <div className={styles.header}>
            {icon && (
              <div className={`${styles.iconBox} ${danger ? styles.iconBoxDanger : ''}`}>
                {icon}
              </div>
            )}
            <h3>{title}</h3>
          </div>
          <p>{message}</p>
          <div className={styles.actions}>
            <ButtonFormat variant="outline" className={styles.cancelBtn} onClick={onCancel} disabled={isLoading}>
              {cancelLabel}
            </ButtonFormat>
            <ButtonFormat
              variant={danger ? 'danger' : 'primary'}
              className={styles.confirmBtn}
              onClick={onConfirm}
              isLoading={isLoading}
            >
              {confirmLabel}
            </ButtonFormat>
          </div>
        </div>
      </div>
    </div>
  );
}
