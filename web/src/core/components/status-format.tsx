import styles from './status-format.module.css';

export type OperationalStatus =
  | 'active'
  | 'trial'
  | 'pending'
  | 'suspended'
  | 'planned'
  | 'closed'
  | 'draft';

const STATUS_LABELS: Record<OperationalStatus, string> = {
  active: 'Activo',
  trial: 'En prueba',
  pending: 'Pendiente',
  suspended: 'Suspendido',
  planned: 'Planificada',
  closed: 'Cerrada',
  draft: 'Borrador',
};

export interface StatusFormatProps {
  status: OperationalStatus;
  label?: string;
}

// Indicador minimalista con punto semántico y texto neutro exclusivo para estados operativos.
export function StatusFormat({ status, label }: StatusFormatProps) {
  return (
    <span className={styles.status}>
      <span className={`${styles.dot} ${styles[status]}`} aria-hidden="true" />
      <span>{label ?? STATUS_LABELS[status]}</span>
    </span>
  );
}
