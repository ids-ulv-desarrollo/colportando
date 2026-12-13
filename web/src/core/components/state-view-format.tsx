import type { ReactNode } from 'react';
import { ButtonFormat } from './button-format';
import { ContainerFormat } from './container-format';
import styles from './state-view-format.module.css';

export interface StateViewFormatProps {
  title: string;
  description?: string;
  icon?: ReactNode;
  isError?: boolean;
  actionLabel?: string;
  onAction?: () => void;
}

// Bloque estándar para estados vacíos y errores HTTP con acción de reintento.
export function StateViewFormat({ title, description, icon, isError = false, actionLabel, onAction }: StateViewFormatProps) {
  return (
    <ContainerFormat className={styles.stateBox}>
      {icon && (
        <div className={`${styles.icon} ${isError ? styles.errorIcon : ''}`}>
          {icon}
        </div>
      )}
      <h3>{title}</h3>
      {description && <p className={styles.description}>{description}</p>}
      {actionLabel && onAction && (
        <ButtonFormat variant={isError ? 'primary' : 'secondary'} onClick={onAction}>
          {actionLabel}
        </ButtonFormat>
      )}
    </ContainerFormat>
  );
}
