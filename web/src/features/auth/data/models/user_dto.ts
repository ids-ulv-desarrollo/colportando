import type { User } from '../../domain/entities/user';

export interface UserDto {
  accountId: string;
  email: string;
  status: string;
  sessionId: string;
}

export interface LoginResponseDto {
  accessToken: string;
  refreshToken: string;
}

export function mapUserDtoToEntity(dto: UserDto): User {
  return {
    accountId: dto.accountId,
    email: dto.email,
    status: dto.status,
    sessionId: dto.sessionId,
  };
}
