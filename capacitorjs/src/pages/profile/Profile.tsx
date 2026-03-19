import { useNavigate } from 'react-router-dom';
import { useAuthContext } from '../../hooks/AuthContext';
import './Profile.css';

export default function Profile() {
  const { user, logout } = useAuthContext();
  const navigate = useNavigate();

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  return (
    <div className="profile-page">
      <div className="profile-header">
        <div className="avatar">{user?.nickname?.substring(0, 1) || '?'}</div>
        <div>
          <h2>{user?.nickname}</h2>
          <span className="role-badge">{user?.role === 'admin' ? '管理员' : '成员'}</span>
        </div>
      </div>

      <div className="profile-menu">
        <div className="menu-item">
          <span>📱</span>
          <span>手机号</span>
          <span className="menu-value">{user?.phone || '未绑定'}</span>
        </div>
        <div className="menu-item">
          <span>⚙️</span>
          <span>设置</span>
          <span className="menu-arrow">›</span>
        </div>
        <div className="menu-item logout" onClick={handleLogout}>
          <span>🚪</span>
          <span>退出登录</span>
        </div>
      </div>
    </div>
  );
}
