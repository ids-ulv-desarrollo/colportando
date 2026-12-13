const ACCESS_TOKEN_KEY = 'colportando_access_token';
const REFRESH_TOKEN_KEY = 'colportando_refresh_token';
const USER_KEY = 'colportando_auth_user';
const SESSION_EXPIRED_EVENT = 'colportando_session_expired';

// Administra la persistencia de tokens y usuario en el navegador.
export const authStorage = {
  getAccessToken(): string | null {
    try {
      return localStorage.getItem(ACCESS_TOKEN_KEY);
    } catch {
      return null;
    }
  },

  getRefreshToken(): string | null {
    try {
      return localStorage.getItem(REFRESH_TOKEN_KEY);
    } catch {
      return null;
    }
  },

  setTokens(accessToken: string, refreshToken: string): void {
    try {
      localStorage.setItem(ACCESS_TOKEN_KEY, accessToken);
      localStorage.setItem(REFRESH_TOKEN_KEY, refreshToken);
    } catch {
      // Ignora el fallo cuando el almacenamiento está bloqueado.
    }
  },

  getUser<T>(): T | null {
    try {
      const raw = localStorage.getItem(USER_KEY);
      return raw ? (JSON.parse(raw) as T) : null;
    } catch {
      return null;
    }
  },

  setUser<T>(user: T): void {
    try {
      localStorage.setItem(USER_KEY, JSON.stringify(user));
    } catch {
      // Ignora el fallo cuando el almacenamiento está bloqueado.
    }
  },

  clearSession(): void {
    try {
      localStorage.removeItem(ACCESS_TOKEN_KEY);
      localStorage.removeItem(REFRESH_TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
    } catch {
      // Ignora el fallo cuando el almacenamiento está bloqueado.
    }
  },

  notifySessionExpired(message?: string): void {
    this.clearSession();
    if (typeof window !== 'undefined') {
      window.dispatchEvent(
        new CustomEvent(SESSION_EXPIRED_EVENT, {
          detail: {
            message: message || 'Tu sesión ha expirado. Inicia sesión nuevamente.',
          },
        }),
      );
    }
  },

  onSessionExpired(callback: (message: string) => void): () => void {
    if (typeof window === 'undefined') return () => {};
    const handler = (event: Event) => {
      const customEvent = event as CustomEvent<{ message?: string }>;
      callback(customEvent.detail?.message || 'Tu sesión ha expirado.');
    };
    window.addEventListener(SESSION_EXPIRED_EVENT, handler);
    return () => window.removeEventListener(SESSION_EXPIRED_EVENT, handler);
  },
};
