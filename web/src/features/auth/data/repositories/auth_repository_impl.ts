import { authStorage } from '@/core/storage/auth_storage';
import type { AuthSession, LoginParams, PasswordResetConfirmParams, PasswordResetRequestParams, User } from '../../domain/entities/user';
import type { IAuthRepository } from '../../domain/repositories/auth_repository';
import { mapUserDtoToEntity } from '../models/user_dto';
import { AuthRemoteDataSource } from '../sources/auth_remote_data_source';

// Implementación del repositorio de autenticación con almacenamiento de sesión.
export class AuthRepositoryImpl implements IAuthRepository {
  private readonly remoteDataSource: AuthRemoteDataSource;

  constructor(remoteDataSource = new AuthRemoteDataSource()) {
    this.remoteDataSource = remoteDataSource;
  }

  async login(params: LoginParams): Promise<AuthSession> {
    const tokens = await this.remoteDataSource.login(params);
    authStorage.setTokens(tokens.accessToken, tokens.refreshToken);
    const userDto = await this.remoteDataSource.getMe();
    const user = mapUserDtoToEntity(userDto);
    authStorage.setUser(user);
    return { accessToken: tokens.accessToken, refreshToken: tokens.refreshToken, user };
  }

  async logout(): Promise<void> {
    const refreshToken = authStorage.getRefreshToken();
    try {
      if (refreshToken) await this.remoteDataSource.logout(refreshToken);
    } finally {
      authStorage.clearSession();
    }
  }

  async getMe(): Promise<User> {
    const dto = await this.remoteDataSource.getMe();
    const user = mapUserDtoToEntity(dto);
    authStorage.setUser(user);
    return user;
  }

  requestPasswordReset(params: PasswordResetRequestParams): Promise<void> {
    return this.remoteDataSource.requestPasswordReset(params);
  }

  confirmPasswordReset(params: PasswordResetConfirmParams): Promise<void> {
    return this.remoteDataSource.confirmPasswordReset(params);
  }
}
