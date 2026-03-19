import { useEffect, useState } from 'react';
import { useAuthContext } from '../../hooks/AuthContext';
import { listPets } from '../../services/pet';
import type { Pet } from '../../core/types';
import './Home.css';

export default function Home() {
  const { user } = useAuthContext();
  const [pets, setPets] = useState<Pet[]>([]);

  useEffect(() => {
    if (user?.family_id) {
      listPets(user.family_id).then(setPets).catch(() => {});
    }
  }, [user?.family_id]);

  if (!user?.family_id) {
    return (
      <div className="empty-state">
        <span className="empty-icon">🐾</span>
        <h3>还没有家庭组</h3>
        <p>请在"家庭"页面创建或加入家庭组</p>
      </div>
    );
  }

  return (
    <div className="home">
      <h2>家庭宠物</h2>
      {pets.length === 0 ? (
        <div className="empty-state">
          <span className="empty-icon">🐾</span>
          <p>暂无宠物，管理员可以添加</p>
        </div>
      ) : (
        <div className="pet-grid">
          {pets.map(pet => (
            <div key={pet.id} className="pet-card">
              <div className="pet-avatar">{getPetEmoji(pet.pet_type)}</div>
              <h4>{pet.name}</h4>
              <span className="pet-level">Lv.{pet.level}</span>
              <div className="progress-bar">
                <div className="progress-fill" style={{ width: `${Math.min(100, (pet.experience / pet.level_threshold) * 100)}%` }} />
              </div>
              <span className="pet-exp">{pet.experience}/{pet.level_threshold}</span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function getPetEmoji(type: string): string {
  const map: Record<string, string> = { cat: '🐱', dog: '🐶', rabbit: '🐰' };
  return map[type] || '🐾';
}
