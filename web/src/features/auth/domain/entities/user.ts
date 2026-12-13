// Entidades y contratos de parámetros puros para autenticación.
export interface User {
  accountId: string;
  email: string;
  status: string;
  sessionId: string;
}

export interface AuthSession {
  accessToken: string;
  refreshToken: string;
  user?: User;
}

export interface LoginParams {
  email: string;
  password: string;
}

export interface PasswordResetRequestParams {
  email: string;
}

export interface PasswordResetConfirmParams {
  email: string;
  code: string;
  newPassword: string;
}
