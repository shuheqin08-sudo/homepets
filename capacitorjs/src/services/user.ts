import api from '../core/api';
import type { User } from '../core/types';

export async function getUser(userId: number): Promise<User> {
  const { data } = await api.get<User>(`/api/users/${userId}`);
  return data;
}

export async function updateUser(userId: number, updates: { nickname?: string; avatar_url?: string | null }): Promise<User> {
  const { data } = await api.put<User>(`/api/users/${userId}`, updates);
  return data;
}
