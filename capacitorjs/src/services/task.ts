import api from '../core/api';
import type { Task, TaskCompletion } from '../core/types';

export async function createTask(title: string, description: string | null, points: number): Promise<Task> {
  const { data } = await api.post<Task>('/api/tasks', { title, description, points });
  return data;
}

export async function listTasks(familyId: number): Promise<Task[]> {
  const { data } = await api.get<Task[]>(`/api/families/${familyId}/tasks`);
  return data;
}

export async function updateTask(taskId: number, updates: Partial<Task>): Promise<Task> {
  const { data } = await api.put<Task>(`/api/tasks/${taskId}`, updates);
  return data;
}

export async function deleteTask(taskId: number): Promise<void> {
  await api.delete(`/api/tasks/${taskId}`);
}

export async function submitCompletion(taskId: number): Promise<TaskCompletion> {
  const { data} = await api.post<TaskCompletion>(`/api/tasks/${taskId}/completions`);
  return data;
}

export async function listCompletions(familyId: number, status: string = 'pending'): Promise<TaskCompletion[]> {
  const { data } = await api.get<TaskCompletion[]>(`/api/families/${familyId}/completions`, { params: { status } });
  return data;
}

export async function reviewCompletion(completionId: number, status: 'approved' | 'rejected'): Promise<TaskCompletion> {
  const { data } = await api.put<TaskCompletion>(`/api/completions/${completionId}/review`, { status });
  return data;
}
