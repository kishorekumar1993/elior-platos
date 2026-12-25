import React, { useEffect, useState } from 'react';
import {
  ResponsiveContainer,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
  PieChart,
  Pie,
  Cell,
  Legend,
} from 'recharts';
import { RefreshCw, TrendingUp, Users, Store, Building2, Utensils, ShoppingBag } from 'lucide-react';
import api from '../api/client';
import { useAuth } from '../context/AuthContext';
import StatusBadge from '../components/StatusBadge';

const COLORS = ['#ea580c', '#4f46e5', '#0d9488', '#d97706', '#dc2626', '#64748b'];

export default function DashboardPage() {
  const { liveEvents } = useAuth();
  const [report, setReport] = useState(null);
  const [recentOrders, setRecentOrders] = useState([]);
  const [loading, setLoading] = useState(true);

  const loadData = async () => {
    setLoading(true);
    try {
      const [repRes, ordRes] = await Promise.all([api.get('/reports/overview'), api.get('/admin/orders')]);
      setReport(repRes.data.data);
      setRecentOrders(ordRes.data.data.slice(0, 6));
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadData();
  }, [liveEvents.length]);

  if (loading && !report) {
    return <div className="card">Loading enterprise analytics...</div>;
  }

  const kpis = report?.kpis || {};
  const statusData = Object.entries(report?.statusCounts || {})
    .filter(([, count]) => count > 0)
    .map(([name, value]) => ({ name, value }));

  const statCards = [
    { label: 'Total Sales', value: `₹${(kpis.totalSales || 0).toLocaleString()}`, icon: TrendingUp, color: '#ea580c' },
    { label: 'Orders Today', value: kpis.ordersToday || 0, icon: ShoppingBag, color: '#4f46e5' },
    { label: 'Pending / Active', value: kpis.pendingOrders || 0, icon: RefreshCw, color: '#d97706' },
    { label: 'Completed Orders', value: kpis.completedOrders || 0, icon: ShoppingBag, color: '#0d9488' },
    { label: 'Rejected Orders', value: kpis.rejectedOrders || 0, icon: ShoppingBag, color: '#dc2626' },
    { label: 'Employees', value: kpis.totalEmployees || 0, icon: Users, color: '#0f172a' },
    { label: 'Active Vendors', value: kpis.activeVendors || 0, icon: Store, color: '#0d9488' },
    { label: 'Cafeterias / Items', value: `${kpis.totalCafeterias || 0} / ${kpis.totalFoodItems || 0}`, icon: Building2, color: '#4f46e5' },
  ];

  return (
    <div>
      {/* Executive Hero Header */}
      <div
        style={{
          background: 'linear-gradient(135deg, #0f172a 0%, #1e1b4b 60%, #312e81 100%)',
          color: '#fff',
          borderRadius: 20,
          padding: '22px 26px',
          marginBottom: 20,
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          flexWrap: 'wrap',
          gap: 16,
          boxShadow: '0 12px 30px rgba(15, 23, 42, 0.16)',
        }}
      >
        <div>
          <div style={{ fontSize: 11.5, fontWeight: 700, color: '#a5b4fc', letterSpacing: '0.06em', textTransform: 'uppercase' }}>
            ELIOR PLATOS • LIVE TELEMETRY
          </div>
          <h2 style={{ margin: '4px 0 4px', fontSize: 24, fontWeight: 800 }}>Executive Cafeteria Overview</h2>
          <p style={{ margin: 0, fontSize: 13, color: '#cbd5e1' }}>
            Real-time operational metrics across {kpis.totalCafeterias || 0} cafeterias, {kpis.activeVendors || 0} active vendors & employee orders.
          </p>
        </div>
        <button
          className="btn"
          style={{ background: 'rgba(255,255,255,0.14)', color: '#fff', borderColor: 'rgba(255,255,255,0.22)' }}
          onClick={loadData}
        >
          <RefreshCw size={15} /> Refresh Data
        </button>
      </div>

      <div className="kpi-grid">
        {statCards.map((c) => {
          const Icon = c.icon;
          return (
            <div key={c.label} className="card" style={{ borderLeft: `4px solid ${c.color}`, padding: 18 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <span style={{ fontSize: 12, color: 'var(--text-muted)', fontWeight: 700, textTransform: 'uppercase' }}>{c.label}</span>
                <div
                  style={{
                    width: 32,
                    height: 32,
                    borderRadius: 9,
                    background: `${c.color}18`,
                    display: 'grid',
                    placeItems: 'center',
                  }}
                >
                  <Icon size={16} color={c.color} />
                </div>
              </div>
              <div style={{ fontSize: 25, fontWeight: 800, marginTop: 10, color: 'var(--text)' }}>{c.value}</div>
            </div>
          );
        })}
      </div>

      <div className="grid-2" style={{ marginBottom: 20 }}>
        <div className="card">
          <h3 style={{ margin: '0 0 14px', fontSize: 15.5 }}>Vendor-Wise Sales (₹)</h3>
          <div style={{ width: '100%', height: 260 }}>
            <ResponsiveContainer>
              <BarChart data={report?.vendorWiseSales || []}>
                <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" />
                <XAxis dataKey="name" tick={{ fontSize: 12 }} />
                <YAxis tick={{ fontSize: 12 }} />
                <Tooltip />
                <Bar dataKey="sales" fill="#ea580c" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="card">
          <h3 style={{ margin: '0 0 14px', fontSize: 15.5 }}>Order Status Distribution</h3>
          <div style={{ width: '100%', height: 260 }}>
            {statusData.length === 0 ? (
              <div style={{ height: '100%', display: 'grid', placeItems: 'center', color: 'var(--text-muted)', fontSize: 13 }}>
                No order status data yet.
              </div>
            ) : (
              <ResponsiveContainer>
                <PieChart>
                  <Pie data={statusData} dataKey="value" nameKey="name" cx="50%" cy="46%" innerRadius={48} outerRadius={82} paddingAngle={3}>
                    {statusData.map((entry, idx) => (
                      <Cell key={entry.name} fill={COLORS[idx % COLORS.length]} />
                    ))}
                  </Pie>
                  <Tooltip />
                  <Legend verticalAlign="bottom" height={36} />
                </PieChart>
              </ResponsiveContainer>
            )}
          </div>
        </div>
      </div>

      <div className="grid-2">
        <div className="card">
          <h3 style={{ margin: '0 0 14px', fontSize: 15.5 }}>Recent Orders</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Order ID</th>
                  <th>Employee</th>
                  <th>Vendor</th>
                  <th>Total</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {recentOrders.map((o) => (
                  <tr key={o.id}>
                    <td style={{ fontWeight: 700 }}>{o.id}</td>
                    <td>{o.employeeName}</td>
                    <td>{o.vendorName}</td>
                    <td>₹{o.totalAmount}</td>
                    <td>
                      <StatusBadge value={o.status} />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        <div className="card">
          <h3 style={{ margin: '0 0 14px', fontSize: 15.5 }}>Live Socket.IO Feed & Popular Food</h3>
          {liveEvents.length > 0 ? (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8, marginBottom: 16 }}>
              {liveEvents.slice(0, 4).map((ev, idx) => (
                <div
                  key={`${ev.event}-${idx}`}
                  style={{
                    padding: '8px 12px',
                    borderRadius: 8,
                    background: 'var(--accent-soft)',
                    fontSize: 12.5,
                    display: 'flex',
                    justifyContent: 'space-between',
                  }}
                >
                  <span>
                    <strong>{ev.event}</strong> — {ev.orderId || ev.foodItemId} ({ev.status || 'updated'})
                  </span>
                  <span style={{ color: 'var(--text-muted)' }}>{ev.receivedAt}</span>
                </div>
              ))}
            </div>
          ) : (
            <div style={{ fontSize: 13, color: 'var(--text-muted)', marginBottom: 14 }}>
              Listening for real-time order and inventory events...
            </div>
          )}

          <div style={{ fontSize: 13, fontWeight: 700, marginBottom: 8 }}>Top Selling Items</div>
          {(report?.popularFoodItems || []).slice(0, 4).map((p) => (
            <div
              key={p.name}
              style={{
                display: 'flex',
                justifyContent: 'space-between',
                padding: '6px 0',
                borderBottom: '1px solid #f1f5f9',
                fontSize: 13,
              }}
            >
              <span>
                <Utensils size={12} style={{ marginRight: 6 }} />
                {p.name}
              </span>
              <strong>
                {p.quantity} sold (₹{p.revenue})
              </strong>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
