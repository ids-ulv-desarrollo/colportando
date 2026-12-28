import type { LoginParams, PasswordResetConfirmParams, PasswordResetRequestParams } from '../entities/user';
import type { IAuthRepository } from '../repositories/auth_repository';

// Casos de uso de autenticación con los mismos parámetros en toda la feature.
export function AuthUseCases(repository: IAuthRepository) {
  return {
    login: (params: LoginParams) => repository.login(params),
    logout: () => repository.logout(),
    getMe: () => repository.getMe(),
    requestPasswordReset: (params: PasswordResetRequestParams) => repository.requestPasswordReset(params),
    confirmPasswordReset: (params: PasswordResetConfirmParams) => repository.confirmPasswordReset(params),
  };
}
