import { useEffect, useState } from 'react';
import { useAuthContext } from '../../hooks/AuthContext';
import { listTasks, createTask, deleteTask, submitCompletion, listCompletions, reviewCompletion } from '../../services/task';
import type { Task, TaskCompletion } from '../../core/types';
import './Tasks.css';

export default function TasksPage() {
  const { user, isAdmin } = useAuthContext();
  const [tasks, setTasks] = useState<Task[]>([]);
  const [pending, setPending] = useState<TaskCompletion[]>([]);
  const [showCreate, setShowCreate] = useState(false);
  const [title, setTitle] = useState('');
  const [points, setPoints] = useState('10');

  const load = async () => {
    if (!user?.family_id) return;
    try {
      const [t, p] = await Promise.all([
        listTasks(user.family_id),
        isAdmin ? listCompletions(user.family_id, 'pending') : Promise.resolve([]),
      ]);
      setTasks(t);
      setPending(p);
    } catch {}
  };

  useEffect(() => { load(); }, [user?.family_id, isAdmin]);

  const handleCreate = async () => {
    if (!title.trim()) return;
    try {
      await createTask(title.trim(), null, parseInt(points) || 10);
      setTitle('');
      setShowCreate(false);
      await load();
    } catch { alert('创建失败'); }
  };

  const handleDelete = async (id: number) => {
    if (!confirm('确定删除此任务？')) return;
    try { await deleteTask(id); await load(); } catch { alert('删除失败'); }
  };

  const handleSubmit = async (taskId: number) => {
    try { await submitCompletion(taskId); alert('提交成功，等待管理员审核'); } catch { alert('提交失败'); }
  };

  const handleReview = async (compId: number, status: 'approved' | 'rejected') => {
    try { await reviewCompletion(compId, status); await load(); } catch { alert('操作失败'); }
  };

  if (!user?.family_id) {
    return (
      <div className="tasks-page">
        <h2>任务</h2>
        <div className="empty-state"><p>请先加入家庭组</p></div>
      </div>
    );
  }

  return (
    <div className="tasks-page">
      <h2>任务</h2>

      {isAdmin && pending.length > 0 && (
        <section>
          <h3>待审核 ({pending.length})</h3>
          {pending.map(c => (
            <div key={c.id} className="completion-item">
              <span>{c.member_nickname || `成员${c.member_id}`} 完成了任务 #{c.task_id}</span>
              <div className="completion-actions">
                <button className="btn-approve" onClick={() => handleReview(c.id, 'approved')}>通过</button>
                <button className="btn-reject" onClick={() => handleReview(c.id, 'rejected')}>拒绝</button>
              </div>
            </div>
          ))}
        </section>
      )}

      <section>
        <div className="section-header">
          <h3>任务列表</h3>
          {isAdmin && <button className="btn-sm" onClick={() => setShowCreate(!showCreate)}>+ 新任务</button>}
        </div>

        {showCreate && (
          <div className="create-task">
            <input placeholder="任务名称" value={title} onChange={e => setTitle(e.target.value)} />
            <input type="number" placeholder="积分" value={points} onChange={e => setPoints(e.target.value)} min="1" />
            <button className="btn-primary" onClick={handleCreate}>创建</button>
          </div>
        )}

        {tasks.length === 0 ? (
          <p className="text-muted">暂无任务</p>
        ) : (
          tasks.map(task => (
            <div key={task.id} className="task-item">
              <div className="task-info">
                <span className="task-title">{task.title}</span>
                <span className="task-points">+{task.points}分</span>
              </div>
              <div className="task-actions">
                {!isAdmin && <button className="btn-sm" onClick={() => handleSubmit(task.id)}>完成</button>}
                {isAdmin && <button className="btn-danger-sm" onClick={() => handleDelete(task.id)}>删除</button>}
              </div>
            </div>
          ))
        )}
      </section>
    </div>
  );
}
