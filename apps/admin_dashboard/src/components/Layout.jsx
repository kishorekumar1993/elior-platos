import React, { useState } from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import {
  LayoutDashboard,
  Users,
  Store,
  Building2,
  UtensilsCrossed,
  ClipboardList,
  CreditCard,
  BarChart3,
  ShieldCheck,
  LogOut,
  Menu,
  X,
  Radio,
} from 'lucide-react';
import { useAuth } from '../context/AuthContext';

const NAV_ITEMS = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard, end: true },
  { to: '/orders', label: 'Order Monitoring', icon: ClipboardList },
  { to: '/cafeterias', label: 'Cafeterias', icon: Building2 },
  { to: '/vendors', label: 'Vendors', icon: Store },
  { to: '/employees', label: 'Employees', icon: Users },
  { to: '/food', label: 'Food & Categories', icon: UtensilsCrossed },
  { to: '/payments', label: 'Payments', icon: CreditCard },
  { to: '/reports', label: 'Reports & Analytics', icon: BarChart3 },
  { to: '/roles', label: 'Roles & Audit Logs', icon: ShieldCheck, superAdminOnly: true },
];

export default function Layout() {
  const { user, logout, liveEvents } = useAuth();
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const isSuperAdmin = user?.role === 'SUPER_ADMIN';
  const visibleNavItems = NAV_ITEMS.filter((item) => !item.superAdminOnly || isSuperAdmin);

  return (
    <div className="layout">
      <aside className={`sidebar ${sidebarOpen ? 'open' : ''}`}>
        <div className="brand" style={{ justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <div className="brand-badge">EP</div>
            <div>
              <div style={{ fontWeight: 800, fontSize: 15, letterSpacing: '0.02em' }}>ELIOR PLATOS</div>
              <div style={{ fontSize: 11, color: '#94a3b8' }}>Admin Control Center</div>
            </div>
          </div>
          <button
            className="mobile-menu-btn btn btn-sm"
            style={{ background: 'transparent', color: '#fff', border: 'none' }}
            onClick={() => setSidebarOpen(false)}
          >
            <X size={18} />
          </button>
        </div>

        <nav style={{ flex: 1 }}>
          {visibleNavItems.map(({ to, label, icon: Icon, end }) => (
            <NavLink
              key={to}
              to={to}
              end={end}
              onClick={() => setSidebarOpen(false)}
              className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`}
            >
              <Icon size={18} />
              <span>{label}</span>
            </NavLink>
          ))}
        </nav>

        <div style={{ borderTop: '1px solid rgba(255,255,255,0.08)', paddingTop: 14 }}>
          <div style={{ fontSize: 12.5, fontWeight: 600 }}>{user?.name}</div>
          <div style={{ fontSize: 11, color: '#94a3b8', marginBottom: 10 }}>
            {user?.role} • {user?.email}
          </div>
          <button
            className="btn btn-secondary"
            style={{ width: '100%', background: '#17233a', color: '#fff', borderColor: '#334155' }}
            onClick={logout}
          >
            <LogOut size={15} /> Sign Out
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <button className="btn btn-secondary btn-sm mobile-menu-btn" onClick={() => setSidebarOpen(true)}>
              <Menu size={18} />
            </button>
            <div>
              <div style={{ fontSize: 15, fontWeight: 700 }}>Corporate Cafeteria Operations</div>
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                Real-time Socket.IO & Firestore monitoring active
              </div>
            </div>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <div
              className={`badge ${isSuperAdmin ? 'badge-info' : 'badge-neutral'}`}
              style={{ gap: 6, padding: '6px 12px', fontWeight: 700 }}
            >
              <ShieldCheck size={13} />
              <span>{isSuperAdmin ? 'SUPER ADMIN • Full Control' : 'ADMIN • Operations'}</span>
            </div>
            <div className="badge badge-success" style={{ gap: 6, padding: '6px 12px' }}>
              <Radio size={13} />
              <span>Live Socket ({liveEvents.length} events)</span>
            </div>
          </div>
        </header>

        <main className="content">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
