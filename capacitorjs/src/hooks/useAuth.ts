import { useState, useEffect, useCallback } from 'react';
import type { User } from '../core/types';
import { TOKEN_KEY } from '../core/constants';
import * as authService from '../services/auth';

export function useAuth() {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const token = localStorage.getItem(TOKEN_KEY);
    if (token) {
      authService.getMe().then(setUser).catch(() => localStorage.removeItem(TOKEN_KEY)).finally(() => setLoading(false));
    } else {
      setLoading(false);
    }
  }, []);

  const login = useCallback(async (phone: string, password: string) => {
    await authService.login(phone, password);
    const me = await authService.getMe();
    setUser(me);
  }, []);

  const register = useCallback(async (phone: string, password: string, nickname: string) => {
    await authService.register(phone, password, nickname);
    await login(phone, password);
  }, [login]);

  const logoutFn = useCallback(() => {
    authService.logout();
    setUser(null);
  }, []);

  return { user, loading, login, register, logout: logoutFn, isAdmin: user?.role === 'admin' };
}
