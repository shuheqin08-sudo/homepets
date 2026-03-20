import { useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuthContext } from '../../hooks/AuthContext';
import './Auth.css';

export default function Login() {
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const { login } = useAuthContext();
  const navigate = useNavigate();

  const onSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (phone.length < 11) return setError('请输入有效手机号');
    if (password.length < 6) return setError('密码至少6位');
    setLoading(true);
    setError('');
    try {
      await login(phone, password);
      navigate('/home');
    } catch {
      setError('登录失败，请检查手机号和密码');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="auth-page">
      <div className="auth-header">
        <span className="auth-icon">🐾</span>
        <h1>HomePets</h1>
        <p>家庭宠物养成系统</p>
      </div>
      <form onSubmit={onSubmit}>
        <input type="tel" placeholder="手机号" value={phone} onChange={e => setPhone(e.target.value)} />
        <input type="password" placeholder="密码" value={password} onChange={e => setPassword(e.target.value)} />
        {error && <p className="error">{error}</p>}
        <button className="btn-primary" type="submit" disabled={loading}>{loading ? '登录中...' : '登录'}</button>
      </form>
      <Link to="/register" className="btn-text">没有账号？去注册</Link>
    </div>
  );
}
