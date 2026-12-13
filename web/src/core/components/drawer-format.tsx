import { useEffect } from 'react';
import type { ReactNode } from 'react';
import { AppIcon } from '../theme/app_icon';
import { ButtonFormat } from './button-format';
import styles from './drawer-format.module.css';

export interface DrawerFormatProps {
  open: boolean;
  title: string;
  onClose: () => void;
  children: ReactNode;
}

// Panel lateral deslizable reservado para formularios, detalles y filtros extensos.
export function DrawerFormat({ open, title, onClose, children }: DrawerFormatProps) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  if (!open) return null;

  return (
    <div
      className={styles.backdrop}
      onClick={onClose}
      role="dialog"
      aria-modal="true"
      aria-label={title}
    >
      <div className={styles.panel} onClick={(e) => e.stopPropagation()}>
        <div className={styles.header}>
          <h3>{title}</h3>
          <ButtonFormat type="button" variant="icon" onClick={onClose} aria-label="Cerrar panel">
            <AppIcon.cancel size={18} />
          </ButtonFormat>
        </div>
        <div className={styles.body}>{children}</div>
      </div>
    </div>
  );
}
