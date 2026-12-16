// Traducciones centralizadas de estados, condiciones y términos de backend a español.
const STATUS_LABELS: Record<string, string> = {
  ACTIVE: 'Activo',
  INACTIVE: 'Inactivo',
  CLOSED: 'Cerrado',
  ARCHIVED: 'Archivado',
  CANCELLED: 'Cancelado',
  OPEN: 'Abierta',
  DRAFT: 'Borrador',
  PLANNED: 'Próxima',
  PENDING: 'Pendiente',
  ENROLLED: 'Inscrito',
  WITHDRAWN: 'Retirado',
  ASPIRANT: 'Aspirante',
  COLPORTOR: 'Colportor',
  SUSPENDED: 'Suspendido',
  ENDED: 'Finalizado',
  APPROVED: 'Aprobado',
  REJECTED: 'Rechazado',
  PRESENT: 'Presente',
  ABSENT: 'Ausente',
  EXCUSED: 'Justificado',
  ELIGIBLE: 'Aprobable',
  NOT_ELIGIBLE: 'No aprobable',
  NOT_EVALUATED: 'Promoción no evaluada',
  INITIAL_REGISTRATION: 'Registro inicial',
  TRAINING_COMPLETION: 'Finalización de capacitación',
  PRIOR_EXPERIENCE_RECOGNITION: 'Reconocimiento de experiencia previa',
  ADMIN_CORRECTION: 'Corrección administrativa',
  CLUB_ADMIN: 'Administrador del club',
  CAMPAIGN_MANAGER: 'Gestor de campañas',
  TRAINING_COORDINATOR: 'Coordinador de capacitación',
  ASSOCIATE: 'Asociado',
  SUPER_ADMIN: 'Superadministrador',
  INSTITUTION_ADMIN: 'Administrador de la institución',
};

export const GlobalLabels = {
  currencySymbol(currency: string): string {
    switch (currency.trim().toUpperCase()) {
      case 'MXN':
      case 'USD':
      case 'COP':
        return '$';
      case 'EUR':
        return '€';
      case 'GTQ':
        return 'Q';
      default:
        return currency;
    }
  },

  translate(value: unknown, fallback = 'Sin dato'): string {
    const raw = typeof value === 'string' ? value.trim() : String(value ?? '').trim();
    if (!raw) return fallback;
    return STATUS_LABELS[raw.toUpperCase()] ?? raw;
  },

  statusColor(status: unknown): string {
    const s = typeof status === 'string' ? status.toUpperCase() : '';
    if (s === 'ACTIVE' || s === 'APPROVED' || s === 'OPEN' || s === 'ELIGIBLE') return 'var(--color-primary)';
    if (s === 'PENDING' || s === 'PLANNED' || s === 'DRAFT') return 'var(--color-warning)';
    if (s === 'SUSPENDED' || s === 'REJECTED' || s === 'WITHDRAWN' || s === 'CANCELLED') return 'var(--color-error)';
    return 'var(--color-text-secondary)';
  },
};
