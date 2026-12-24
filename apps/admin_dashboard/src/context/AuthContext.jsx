import React, { createContext, useContext, useState, useEffect } from 'react';
import { io } from 'socket.io-client';
import api, { API_BASE_URL } from '../api/client';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => {
    try {
      const saved = localStorage.getItem('elior_admin_user');
      return saved ? JSON.parse(saved) : null;
    } catch {
      return null;
    }
  });
  const [token, setToken] = useState(() => localStorage.getItem('elior_admin_token'));
  const [liveEvents, setLiveEvents] = useState([]);

  useEffect(() => {
    if (!token) return undefined;
    const socket = io(API_BASE_URL, {
      auth: { token },
      transports: ['websocket', 'polling'],
    });

    const handleEvent = (payload) => {
      setLiveEvents((prev) => [{ ...payload, receivedAt: new Date().toLocaleTimeString() }, ...prev.slice(0, 19)]);
    };

    [
      'order.created',
      'order.accepted',
      'order.rejected',
      'order.preparing',
      'order.ready',
      'order.completed',
      'order.cancelled',
      'food.availability_updated',
    ].forEach((ev) => socket.on(ev, handleEvent));

    return () => {
      socket.disconnect();
    };
  }, [token]);

  const login = async (identifier, password) => {
    const res = await api.post('/auth/login', { identifier, password, portal: 'ADMIN' });
    const { token: newToken, user: newUser } = res.data.data;
    localStorage.setItem('elior_admin_token', newToken);
    localStorage.setItem('elior_admin_user', JSON.stringify(newUser));
    setToken(newToken);
    setUser(newUser);
    return newUser;
  };

  const logout = () => {
    localStorage.removeItem('elior_admin_token');
    localStorage.removeItem('elior_admin_user');
    setToken(null);
    setUser(null);
    setLiveEvents([]);
  };

  return (
    <AuthContext.Provider value={{ user, token, login, logout, liveEvents, isAuthenticated: Boolean(token && user) }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  return useContext(AuthContext);
}
