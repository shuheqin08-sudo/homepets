export interface User {
  id: number;
  phone: string | null;
  nickname: string;
  role: 'admin' | 'child';
  avatar_url: string | null;
  family_id: number | null;
}

export interface Pet {
  id: number;
  name: string;
  pet_type: string;
  level: number;
  experience: number;
  image_url: string | null;
  owner_id: number;
  family_id: number;
  level_threshold: number;
  next_level_image: string | null;
}

export interface Task {
  id: number;
  title: string;
  description: string | null;
  points: number;
  family_id: number;
  is_active: boolean;
  created_at: string;
}

export interface TaskCompletion {
  id: number;
  task_id: number;
  member_id: number;
  status: 'pending' | 'approved' | 'rejected';
  created_at: string;
  reviewed_at: string | null;
  task_title?: string;
  member_nickname?: string;
}

export interface Family {
  id: number;
  name: string;
  owner_id: number;
  created_at: string;
  members: { id: number; nickname: string; role: string; avatar_url: string | null }[];
}
