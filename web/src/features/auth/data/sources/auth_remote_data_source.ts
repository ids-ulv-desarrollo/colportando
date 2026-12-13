import { apiClient } from '@/core/network/api_client';
import type { LoginParams, PasswordResetConfirmParams, PasswordResetRequestParams } from '../../domain/entities/user';
import type { LoginResponseDto, UserDto } from '../models/user_dto';

// Fuente remota conectada a los endpoints de autenticación del backend.
export class AuthRemoteDataSource {
  login({ email, password }: LoginParams): Promise<LoginResponseDto> {
    return apiClient.post<LoginResponseDto>('/auth/login', { email, password, clientName: 'Web' }, { token: null });
  }

  logout(refreshToken: string): Promise<void> {
    return apiClient.post<void>('/auth/logout', { refreshToken }, { token: null });
  }

  getMe(): Promise<UserDto> {
    return apiClient.get<UserDto>('/auth/me');
  }

  requestPasswordReset({ email }: PasswordResetRequestParams): Promise<void> {
    return apiClient.post<void>('/auth/password-reset/request', { email }, { token: null });
  }

  confirmPasswordReset({ email, code, newPassword }: PasswordResetConfirmParams): Promise<void> {
    return apiClient.post<void>('/auth/password-reset/confirm', { email, code, newPassword }, { token: null });
  }
}
