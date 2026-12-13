import { useCallback, useSyncExternalStore } from 'react';
import { authStorage } from '@/core/storage/auth_storage';
import { AuthRepositoryImpl } from '../../data/repositories/auth_repository_impl';
import type { LoginParams, PasswordResetConfirmParams, PasswordResetRequestParams, User } from '../../domain/entities/user';
import { AuthUseCases } from '../../domain/usecases/auth_usecases';

interface AuthStoreState {
  data: User | null;
  isLoading: boolean;
  isCheckingSession: boolean;
  error: string | null;
}

const authUseCases = AuthUseCases(new AuthRepositoryImpl());
const listeners = new Set<() => void>();
let initialized = false;

let state: AuthStoreState = {
  data: authStorage.getUser<User>(),
  isLoading: false,
  isCheckingSession: Boolean(authStorage.getAccessToken()),
  error: null,
};

function setState(partial: Partial<AuthStoreState>): void {
  state = { ...state, ...partial };
  listeners.forEach((listener) => listener());
}

function initAuthStore(): void {
  if (initialized) return;
  initialized = true;

  authStorage.onSessionExpired((message) => {
    setState({ data: null, error: message, isLoading: false, isCheckingSession: false });
  });

  if (authStorage.getAccessToken()) {
    authUseCases
      .getMe()
      .then((user) => setState({ data: user, isCheckingSession: false }))
      .catch(() => {
        authStorage.clearSession();
        setState({ data: null, isCheckingSession: false });
      });
  }
}

function subscribe(listener: () => void): () => void {
  initAuthStore();
  listeners.add(listener);
  return () => listeners.delete(listener);
}

// Hook de autenticación compartido sin necesidad de React Context.
export function useAuth() {
  const snapshot = useSyncExternalStore(subscribe, () => state);

  const login = useCallback(async (params: LoginParams): Promise<boolean> => {
    setState({ isLoading: true, error: null });
    try {
      const session = await authUseCases.login(params);
      setState({ isLoading: false });
      await new Promise((resolve) => setTimeout(resolve, 500));
      setState({ data: session.user ?? null });
      return true;
    } catch (err) {
      setState({ isLoading: false, error: err instanceof Error ? err.message : 'No fue posible iniciar sesión.' });
      return false;
    }
  }, []);

  const logout = useCallback(async (): Promise<void> => {
    setState({ isLoading: true, error: null });
    try {
      await authUseCases.logout();
      setState({ data: null });
    } catch (err) {
      setState({ error: err instanceof Error ? err.message : 'No fue posible cerrar sesión.' });
    } finally {
      setState({ isLoading: false });
    }
  }, []);

  const requestPasswordReset = useCallback(async (params: PasswordResetRequestParams): Promise<boolean> => {
    setState({ isLoading: true, error: null });
    try {
      await authUseCases.requestPasswordReset(params);
      return true;
    } catch (err) {
      setState({ error: err instanceof Error ? err.message : 'No fue posible enviar el código.' });
      return false;
    } finally {
      setState({ isLoading: false });
    }
  }, []);

  const confirmPasswordReset = useCallback(async (params: PasswordResetConfirmParams): Promise<boolean> => {
    setState({ isLoading: true, error: null });
    try {
      await authUseCases.confirmPasswordReset(params);
      return true;
    } catch (err) {
      setState({ error: err instanceof Error ? err.message : 'No fue posible restablecer la contraseña.' });
      return false;
    } finally {
      setState({ isLoading: false });
    }
  }, []);

  const clearError = useCallback(() => setState({ error: null }), []);

  return { ...snapshot, login, logout, requestPasswordReset, confirmPasswordReset, clearError };
}
