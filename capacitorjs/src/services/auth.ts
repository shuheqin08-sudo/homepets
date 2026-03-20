import api from '../core/api';
import type { User } from '../core/types';

export async function register(phone: string, password: string, nickname: string): Promise<User> {
  const { data } = await api.post<User>('/api/auth/register', { phone, password, nickname });
  return data;
}

export async function login(phone: string, password: string): Promise<string> {
  const { data } = await api.post<{ access_token: string }>('/api/auth/login', { phone, password });
  localStorage.setItem('access_token', data.access_token);
  return data.access_token;
}

export async function getMe(): Promise<User> {
  const { data } = await api.get<User>('/api/auth/me');
  return data;
}

export function logout(): void {
  localStorage.removeItem('access_token');
}
