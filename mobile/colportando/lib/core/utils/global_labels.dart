// Traducciones centralizadas de estados, condiciones y términos de backend a español.
class GlobalLabels {
  const GlobalLabels._();

  static String currencySymbol(String currency) =>
      switch (currency.trim().toUpperCase()) {
        'MXN' || 'USD' || 'COP' => r'$',
        'EUR' => '€',
        'GTQ' => 'Q',
        final code => code,
      };

  static const Map<String, String> _statusLabels = {
    'ACTIVE': 'Activo',
    'INACTIVE': 'Inactivo',
    'CLOSED': 'Cerrado',
    'ARCHIVED': 'Archivado',
    'CANCELLED': 'Cancelado',
    'OPEN': 'Abierta',
    'DRAFT': 'Borrador',
    'PLANNED': 'Próxima',
    'PENDING': 'Pendiente',
    'ENROLLED': 'Inscrito',
    'WITHDRAWN': 'Retirado',
    'ASPIRANT': 'Aspirante',
    'COLPORTOR': 'Colportor',
    'SUSPENDED': 'Suspendido',
    'APPROVED': 'Aprobado',
    'REJECTED': 'Rechazado',
    'PRESENT': 'Presente',
    'ABSENT': 'Ausente',
    'EXCUSED': 'Justificado',
    'ELIGIBLE': 'Aprobable',
    'NOT_ELIGIBLE': 'No aprobable',
    'NOT_EVALUATED': 'Promoción no evaluada',
    'INITIAL_REGISTRATION': 'Registro inicial',
    'TRAINING_COMPLETION': 'Finalización de capacitación',
    'PRIOR_EXPERIENCE_RECOGNITION': 'Reconocimiento de experiencia previa',
    'ADMIN_CORRECTION': 'Corrección administrativa',
    'CLUB_ADMIN': 'Administrador del club',
    'CAMPAIGN_MANAGER': 'Gestor de campañas',
    'TRAINING_COORDINATOR': 'Coordinador de capacitación',
    'ASSOCIATE': 'Asociado',
    'SUPER_ADMIN': 'Superadministrador',
    'INSTITUTION_ADMIN': 'Administrador de la institución',
  };

  // Devuelve la traducción en español de un valor del servidor o el valor original si no existe.
  static String translate(Object? value, {String fallback = 'Sin dato'}) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return fallback;
    return _statusLabels[raw.toUpperCase()] ?? raw;
  }
}
