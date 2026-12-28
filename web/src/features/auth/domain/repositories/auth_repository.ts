import type { AuthSession, LoginParams, PasswordResetConfirmParams, PasswordResetRequestParams, User } from '../entities/user';

// Contrato de autenticación desacoplado de la red.
export interface IAuthRepository {
  login(params: LoginParams): Promise<AuthSession>;
  logout(): Promise<void>;
  getMe(): Promise<User>;
  requestPasswordReset(params: PasswordResetRequestParams): Promise<void>;
  confirmPasswordReset(params: PasswordResetConfirmParams): Promise<void>;
}
