import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Lock, Mail, ShieldAlert } from 'lucide-react';
import api from '../api/client';
import { useAuth } from '../context/AuthContext';

export default function LoginPage() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const [identifier, setIdentifier] = useState('admin@elior.com');
  const [password, setPassword] = useState('Admin@123');
  const [error, setError] = useState('');
  const [info, setInfo] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setInfo('');
    setLoading(true);
    try {
      await login(identifier, password);
      navigate('/');
    } catch (err) {
      setError(err.response?.data?.message || 'Sign in failed');
    } finally {
      setLoading(false);
    }
  };

  const handleForgot = async () => {
    setError('');
    setInfo('');
    try {
      const res = await api.post('/auth/forgot-password', { identifier });
      setInfo(res.data.data.message);
    } catch (err) {
      setError(err.response?.data?.message || 'Enter your admin email first');
    }
  };

  const quickFill = async (email, pwd) => {
    setIdentifier(email);
    setPassword(pwd);
    setError('');
    setLoading(true);
    try {
      await login(email, pwd);
      navigate('/');
    } catch (err) {
      setError(err.response?.data?.message || 'Sign in failed');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div
      style={{
        minHeight: '100vh',
        background: 'linear-gradient(135deg, #0b1120 0%, #17233a 100%)',
        display: 'grid',
        placeItems: 'center',
        padding: 20,
      }}
    >
      <div className="card" style={{ width: '100%', maxWidth: 440, padding: 32 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 22 }}>
          <div className="brand-badge" style={{ width: 44, height: 44, fontSize: 18 }}>
            EP
          </div>
          <div>
            <h1 style={{ margin: 0, fontSize: 22, fontWeight: 800 }}>ELIOR PLATOS</h1>
            <div style={{ fontSize: 13, color: 'var(--text-muted)' }}>Admin Governance & Operations Portal</div>
          </div>
        </div>

        {error && (
          <div
            className="badge badge-danger"
            style={{ width: '100%', padding: '10px 12px', borderRadius: 10, marginBottom: 14, gap: 8 }}
          >
            <ShieldAlert size={15} /> {error}
          </div>
        )}
        {info && (
          <div
            className="badge badge-success"
            style={{ width: '100%', padding: '10px 12px', borderRadius: 10, marginBottom: 14 }}
          >
            {info}
          </div>
        )}

        <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
          <div>
            <label style={{ display: 'block', fontSize: 12.5, fontWeight: 600, marginBottom: 6 }}>
              Admin Email or ID
            </label>
            <div style={{ position: 'relative' }}>
              <input
                className="input"
                type="text"
                value={identifier}
                onChange={(e) => setIdentifier(e.target.value)}
                placeholder="admin@elior.com"
                required
              />
            </div>
          </div>

          <div>
            <label style={{ display: 'block', fontSize: 12.5, fontWeight: 600, marginBottom: 6 }}>Password</label>
            <input
              className="input"
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Enter password"
              required
            />
          </div>

          <button className="btn btn-primary" type="submit" disabled={loading} style={{ padding: '11px 16px' }}>
            <Lock size={15} /> {loading ? 'Signing in...' : 'Sign In to Admin Dashboard'}
          </button>
        </form>

        <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 14 }}>
          <button type="button" className="btn btn-secondary btn-sm" onClick={handleForgot}>
            <Mail size={13} /> Forgot Password
          </button>
        </div>

        <div style={{ marginTop: 22, paddingTop: 16, borderTop: '1px solid var(--border)' }}>
          <div style={{ fontSize: 11.5, fontWeight: 600, color: 'var(--text-muted)', marginBottom: 8 }}>
            DEMO QUICK ACCESS (ASSESSMENT)
          </div>
          <div style={{ display: 'flex', gap: 8 }}>
            <button
              type="button"
              className="btn btn-secondary btn-sm"
              style={{ flex: 1 }}
              onClick={() => quickFill('admin@elior.com', 'Admin@123')}
            >
              Demo Admin
            </button>
            <button
              type="button"
              className="btn btn-secondary btn-sm"
              style={{ flex: 1 }}
              onClick={() => quickFill('superadmin@elior.com', 'Admin@123')}
            >
              Demo Super Admin
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
