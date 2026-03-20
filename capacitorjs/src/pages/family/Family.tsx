import { useEffect, useState } from 'react';
import { useAuthContext } from '../../hooks/AuthContext';
import { getFamily, createFamily, addMember, deleteMember } from '../../services/family';
import { createPet, listPets } from '../../services/pet';
import type { Family, Pet } from '../../core/types';
import './Family.css';

export default function FamilyPage() {
  const { user, isAdmin } = useAuthContext();
  const [family, setFamily] = useState<Family | null>(null);
  const [pets, setPets] = useState<Pet[]>([]);
  const [newName, setNewName] = useState('');
  const [memberName, setMemberName] = useState('');
  const [creating, setCreating] = useState(false);

  const load = async () => {
    if (!user?.family_id) return;
    try {
      const [f, p] = await Promise.all([getFamily(user.family_id), listPets(user.family_id)]);
      setFamily(f);
      setPets(p);
    } catch {}
  };

  useEffect(() => { load(); }, [user?.family_id]);

  const handleCreateFamily = async () => {
    if (!newName.trim()) return;
    setCreating(true);
    try {
      const f = await createFamily(newName.trim());
      setFamily(f);
      setNewName('');
    } catch { alert('创建失败'); }
    finally { setCreating(false); }
  };

  const handleAddMember = async () => {
    if (!memberName.trim() || !family) return;
    try {
      await addMember(family.id, memberName.trim());
      setMemberName('');
      await load();
    } catch { alert('添加失败'); }
  };

  const handleDeleteMember = async (memberId: number) => {
    if (!family || !confirm('确定删除该成员？')) return;
    try {
      await deleteMember(family.id, memberId);
      await load();
    } catch { alert('删除失败'); }
  };

  const handleAddPet = async (ownerId: number) => {
    const name = prompt('宠物昵称：');
    const type = prompt('宠物类型（cat/dog/rabbit）：');
    if (!name || !type) return;
    try {
      await createPet(name, type, ownerId);
      await load();
    } catch { alert('添加宠物失败'); }
  };

  if (!user?.family_id && !family) {
    return (
      <div className="family-page">
        <h2>家庭管理</h2>
        <div className="empty-state">
          <span className="empty-icon">👨‍👩‍👧‍👦</span>
          <h3>还没有家庭组</h3>
        </div>
        {isAdmin && (
          <div className="create-family">
            <input placeholder="家庭组名称" value={newName} onChange={e => setNewName(e.target.value)} />
            <button className="btn-primary" onClick={handleCreateFamily} disabled={creating}>
              {creating ? '创建中...' : '创建家庭组'}
            </button>
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="family-page">
      <h2>{family?.name || '家庭管理'}</h2>

      <section>
        <h3>家庭成员</h3>
        {family?.members.map(m => (
          <div key={m.id} className="member-item">
            <span className="member-avatar">{m.role === 'admin' ? '👤' : '🧒'}</span>
            <span className="member-name">{m.nickname} {m.role === 'admin' && '(管理员)'}</span>
            <div className="member-actions">
              {isAdmin && m.id !== user?.id && (
                <button className="btn-danger-sm" onClick={() => handleDeleteMember(m.id)}>删除</button>
              )}
              {isAdmin && (
                <button className="btn-sm" onClick={() => handleAddPet(m.id)}>+宠物</button>
              )}
            </div>
          </div>
        ))}
        {isAdmin && (
          <div className="add-member">
            <input placeholder="新成员昵称" value={memberName} onChange={e => setMemberName(e.target.value)} />
            <button className="btn-primary" onClick={handleAddMember}>添加成员</button>
          </div>
        )}
      </section>

      <section>
        <h3>家庭宠物</h3>
        {pets.length === 0 ? <p className="text-muted">暂无宠物</p> : (
          <div className="pet-list">
            {pets.map(p => (
              <div key={p.id} className="pet-item">
                <span>{getPetEmoji(p.pet_type)}</span>
                <span>{p.name}</span>
                <span className="pet-level">Lv.{p.level}</span>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
}

function getPetEmoji(type: string): string {
  const map: Record<string, string> = { cat: '🐱', dog: '🐶', rabbit: '🐰' };
  return map[type] || '🐾';
}
