import api from '../core/api';
import type { Family } from '../core/types';

export async function createFamily(name: string): Promise<Family> {
  const { data } = await api.post<Family>('/api/families', { name });
  return data;
}

export async function getFamily(familyId: number): Promise<Family> {
  const { data } = await api.get<Family>(`/api/families/${familyId}`);
  return data;
}

export async function addMember(familyId: number, nickname: string): Promise<{ id: number; nickname: string; role: string }> {
  const { data } = await api.post(`/api/families/${familyId}/members`, { nickname });
  return data;
}

export async function deleteMember(familyId: number, memberId: number): Promise<void> {
  await api.delete(`/api/families/${familyId}/members/${memberId}`);
}

export async function listMembers(familyId: number): Promise<{ id: number; nickname: string; role: string; avatar_url: string | null }[]> {
  const { data } = await api.get(`/api/families/${familyId}/members`);
  return data;
}
