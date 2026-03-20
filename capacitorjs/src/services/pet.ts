import api from '../core/api';
import type { Pet } from '../core/types';

export async function createPet(name: string, petType: string, ownerId: number): Promise<Pet> {
  const { data } = await api.post<Pet>('/api/pets', { name, pet_type: petType, owner_id: ownerId });
  return data;
}

export async function listPets(familyId: number): Promise<Pet[]> {
  const { data } = await api.get<Pet[]>(`/api/families/${familyId}/pets`);
  return data;
}

export async function feedPet(petId: number, points: number): Promise<Pet> {
  const { data } = await api.post<Pet>(`/api/pets/${petId}/feed`, { points });
  return data;
}
