import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ONBOARDING_KEY } from '../../core/constants';
import './Onboarding.css';

const pages = [
  { icon: '🐾', title: '宠物养成', desc: '为家庭成员选择专属宠物，通过完成任务喂养宠物升级' },
  { icon: '✅', title: '任务互动', desc: '管理员创建任务，家庭成员完成任务获得积分' },
  { icon: '👨‍👩‍👧‍👦', title: '家庭组', desc: '创建家庭组，添加孩子成员，一起互动成长' },
];

export default function Onboarding() {
  const [page, setPage] = useState(0);
  const navigate = useNavigate();

  const finish = () => {
    localStorage.setItem(ONBOARDING_KEY, 'true');
    navigate('/login');
  };

  return (
    <div className="onboarding">
      <div className="onboarding-icon">{pages[page].icon}</div>
      <h2>{pages[page].title}</h2>
      <p>{pages[page].desc}</p>
      <div className="dots">
        {pages.map((_, i) => (
          <span key={i} className={`dot ${i === page ? 'active' : ''}`} />
        ))}
      </div>
      <button className="btn-primary" onClick={page === pages.length - 1 ? finish : () => setPage(p => p + 1)}>
        {page === pages.length - 1 ? '开始使用' : '下一步'}
      </button>
      {page < pages.length - 1 && <button className="btn-text" onClick={finish}>跳过</button>}
    </div>
  );
}
