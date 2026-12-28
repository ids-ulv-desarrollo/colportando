// URL base del API: usa el proxy local en desarrollo y la URL de producción en build.
const DEFAULT_API_BASE_URL = import.meta.env.DEV
  ? '/api/v1'
  : 'https://colportando-app.apps.isdapps.uk/api/v1';

export const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL || DEFAULT_API_BASE_URL).replace(/\/+$/, '');
