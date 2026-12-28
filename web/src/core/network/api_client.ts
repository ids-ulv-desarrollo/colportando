import { API_BASE_URL } from '../config/env';
import { authStorage } from '../storage/auth_storage';

export interface RequestOptions extends Omit<RequestInit, 'body'> {
  body?: unknown;
  token?: string | null;
}

interface ErrorBody {
  message?: string;
  msg?: string;
  error?: string | { message?: string; code?: string };
  errors?: Array<{ message?: string }>;
  data?: unknown;
}

let refreshInProgress: Promise<string | null> | null = null;

function resolveUrl(endpoint: string): string {
  if (/^https?:\/\//i.test(endpoint)) return endpoint;
  const normalized = endpoint.startsWith('/') ? endpoint : `/${endpoint}`;
  return `${API_BASE_URL}${normalized}`;
}

function buildHeaders(method: string, customToken?: string | null, customHeaders?: Record<string, string>): Record<string, string> {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  const token = customToken !== undefined ? customToken : authStorage.getAccessToken();
  if (token) headers.Authorization = `Bearer ${token}`;
  if (method === 'POST' || method === 'PUT') headers['idempotency-key'] = crypto.randomUUID();
  return { ...headers, ...customHeaders };
}

function extractErrorMessage(data: ErrorBody | null, res: Response): string {
  const err = data?.error;
  const nestedError: string | undefined = typeof err === 'string' ? err : err?.message;
  const fallback = `Error ${res.status}: ${res.statusText || 'No fue posible completar la operación.'}`;
  return data?.errors?.[0]?.message || data?.message || data?.msg || nestedError || fallback;
}

// Renueva el accessToken una sola vez ante respuestas 401 concurrentes.
async function performRefresh(): Promise<string | null> {
  const refreshToken = authStorage.getRefreshToken();
  if (!refreshToken) {
    authStorage.notifySessionExpired();
    return null;
  }

  try {
    const res = await fetch(resolveUrl('/auth/refresh'), { method: 'POST', headers: buildHeaders('POST', null), body: JSON.stringify({ refreshToken }) });
    const text = await res.text();
    const parsed = text ? (JSON.parse(text) as ErrorBody) : null;
    const payload = (parsed?.data ?? parsed) as { accessToken?: string; refreshToken?: string } | null;

    if (!res.ok || !payload?.accessToken || !payload?.refreshToken) {
      authStorage.notifySessionExpired(extractErrorMessage(parsed, res));
      return null;
    }

    authStorage.setTokens(payload.accessToken, payload.refreshToken);
    return payload.accessToken;
  } catch {
    return null;
  }
}

async function parseResponse<T>(res: Response): Promise<T> {
  const text = await res.text();
  let parsed: (ErrorBody & Record<string, unknown>) | null = null;

  try {
    parsed = text ? (JSON.parse(text) as ErrorBody & Record<string, unknown>) : null;
  } catch {
    if (!res.ok) throw new Error(`Error ${res.status}: ${res.statusText}`);
  }

  if (!res.ok) throw new Error(extractErrorMessage(parsed, res));
  if (parsed && 'data' in parsed && parsed.data !== undefined) return parsed.data as T;
  return parsed as T;
}

// Cliente HTTP centralizado compatible con Bearer token, idempotencia y rotación de sesión.
export async function request<T>(method: string, endpoint: string, options?: RequestOptions): Promise<T> {
  const url = resolveUrl(endpoint);
  const customHeaders = (options?.headers as Record<string, string>) || {};
  const encodedBody = options?.body !== undefined ? JSON.stringify(options.body) : undefined;
  const activeToken = options?.token !== undefined ? options.token : authStorage.getAccessToken();

  let res = await fetch(url, { ...options, method, headers: buildHeaders(method, activeToken, customHeaders), body: encodedBody });

  const canRefresh = res.status === 401 && Boolean(activeToken) && !endpoint.includes('/auth/refresh') && !endpoint.includes('/auth/login');
  if (canRefresh) {
    refreshInProgress ??= performRefresh().finally(() => { refreshInProgress = null; });
    const newToken = await refreshInProgress;
    if (newToken) {
      res = await fetch(url, { ...options, method, headers: buildHeaders(method, newToken, customHeaders), body: encodedBody });
    }
  }

  return parseResponse<T>(res);
}

export const apiClient = {
  request,
  get: <T>(endpoint: string, options?: Omit<RequestOptions, 'body'>): Promise<T> => request<T>('GET', endpoint, options),
  post: <T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T> => request<T>('POST', endpoint, { ...options, body }),
  put: <T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T> => request<T>('PUT', endpoint, { ...options, body }),
  patch: <T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T> => request<T>('PATCH', endpoint, { ...options, body }),
  delete: <T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T> => request<T>('DELETE', endpoint, { ...options, body }),
};
