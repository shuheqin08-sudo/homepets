import { useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuthContext } from '../../hooks/AuthContext';
import './Auth.css';

export default function Register() {
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');
  const [nickname, setNickname] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const { register } = useAuthContext();
  const navigate = useNavigate();

  const onSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (!nickname) return setError('请输入昵称');
    if (phone.length < 11) return setError('请输入有效手机号');
    if (password.length < 6) return setError('密码至少6位');
    setLoading(true);
    setError('');
    try {
      await register(phone, password, nickname);
      navigate('/home');
    } catch {
      setError('注册失败，该手机号可能已注册');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="auth-page">
      <h2>注册</h2>
      <form onSubmit={onSubmit}>
        <input type="text" placeholder="昵称" value={nickname} onChange={e => setNickname(e.target.value)} />
        <input type="tel" placeholder="手机号" value={phone} onChange={e => setPhone(e.target.value)} />
        <input type="password" placeholder="密码" value={password} onChange={e => setPassword(e.target.value)} />
        {error && <p className="error">{error}</p>}
        <button className="btn-primary" type="submit" disabled={loading}>{loading ? '注册中...' : '注册'}</button>
      </form>
      <Link to="/login" className="btn-text">已有账号？去登录</Link>
    </div>
  );
}
