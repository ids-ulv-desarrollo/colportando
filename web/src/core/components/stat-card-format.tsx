import type { ReactNode } from 'react';
import { ContainerFormat } from './container-format';
import styles from './stat-card-format.module.css';

export interface StatCardFormatProps {
  title: string;
  value: string | number;
  subtitle?: string;
  icon?: ReactNode;
}

// Tarjeta KPI estándar para los tableros de SaaS, Supervisión y Finanzas.
export function StatCardFormat({ title, value, subtitle, icon }: StatCardFormatProps) {
  return (
    <ContainerFormat className={styles.card}>
      <div className={styles.top}>
        <span className={styles.title}>{title}</span>
        {icon && <span className={styles.icon}>{icon}</span>}
      </div>
      <div className={styles.value}>{value}</div>
      {subtitle && <div className={styles.subtitle}>{subtitle}</div>}
    </ContainerFormat>
  );
}
