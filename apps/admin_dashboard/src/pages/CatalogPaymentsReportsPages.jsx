import React, { useEffect, useState } from 'react';
import { Download, Plus } from 'lucide-react';
import { ResponsiveContainer, BarChart, Bar, XAxis, YAxis, Tooltip, CartesianGrid } from 'recharts';
import api, { API_BASE_URL } from '../api/client';
import StatusBadge from '../components/StatusBadge';

export function FoodPage() {
  const [items, setItems] = useState([]);
  const [categories, setCategories] = useState([]);
  const [vendors, setVendors] = useState([]);
  const [cafeterias, setCafeterias] = useState([]);
  const [showModal, setShowModal] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [form, setForm] = useState({
    name: '',
    description: '',
    price: 120,
    categoryId: 'CAT-LN',
    vendorId: 'VEN001',
    cafeteriaId: 'CAF001',
    imageUrl: '',
    isVeg: true,
    prepTimeMinutes: 15,
    stock: 30,
  });

  const handleImageUpload = async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploading(true);
    try {
      const fd = new FormData();
      fd.append('image', file);
      fd.append('vendorId', form.vendorId);
      const res = await api.post('/uploads/food-image', fd, {
        headers: { 'Content-Type': 'multipart/form-data' },
      });
      const url = res.data.data.url;
      setForm((prev) => ({
        ...prev,
        imageUrl: url.startsWith('http') ? url : `${API_BASE_URL}${url}`,
      }));
    } finally {
      setUploading(false);
    }
  };

  const load = async () => {
    const [fRes, catRes, venRes, cafRes] = await Promise.all([
      api.get('/food-items'),
      api.get('/categories'),
      api.get('/vendors'),
      api.get('/cafeterias'),
    ]);
    setItems(fRes.data.data);
    setCategories(catRes.data.data);
    setVendors(venRes.data.data);
    setCafeterias(cafRes.data.data);
  };
  useEffect(() => {
    load();
  }, []);

  const handleCreate = async (e) => {
    e.preventDefault();
    await api.post('/food-items', {
      ...form,
      price: Number(form.price),
      prepTimeMinutes: Number(form.prepTimeMinutes),
      stock: Number(form.stock),
    });
    setShowModal(false);
    load();
  };

  const toggleAvail = async (item) => {
    await api.patch(`/food-items/${item.id}/availability`, { isAvailable: !item.isAvailable });
    load();
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 22 }}>Food & Categories Management</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Manage cafeteria menu items, pricing, availability, and live inventory counts.
          </p>
        </div>
        <button className="btn btn-primary" onClick={() => setShowModal(true)}>
          <Plus size={16} /> Add Food Item
        </button>
      </div>

      <div style={{ display: 'flex', gap: 10, marginBottom: 16, flexWrap: 'wrap' }}>
        {categories.map((c) => (
          <span key={c.id} className="badge badge-info" style={{ padding: '6px 14px' }}>
            {c.name}
          </span>
        ))}
      </div>

      <div className="card">
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Item</th>
                <th>Type</th>
                <th>Vendor</th>
                <th>Price</th>
                <th>Stock</th>
                <th>Availability</th>
                <th>Action</th>
              </tr>
            </thead>
            <tbody>
              {items.map((item) => (
                <tr key={item.id}>
                  <td>
                    <div style={{ fontWeight: 700 }}>{item.name}</div>
                    <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>{item.prepTimeMinutes} min prep</div>
                  </td>
                  <td>
                    <span className={`badge ${item.isVeg ? 'badge-success' : 'badge-danger'}`}>
                      {item.isVeg ? 'VEG' : 'NON-VEG'}
                    </span>
                  </td>
                  <td>{item.vendorId}</td>
                  <td>
                    <strong>₹{item.price}</strong>
                  </td>
                  <td>{item.stock}</td>
                  <td>
                    <StatusBadge value={item.isAvailable ? 'ACTIVE' : 'INACTIVE'} />
                  </td>
                  <td>
                    <button className="btn btn-secondary btn-sm" onClick={() => toggleAvail(item)}>
                      {item.isAvailable ? 'Disable' : 'Enable'}
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {showModal && (
        <div className="modal-backdrop" onClick={() => setShowModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <h3 style={{ marginTop: 0 }}>Add Food Item</h3>
            <form onSubmit={handleCreate} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <input
                className="input"
                placeholder="Food Name"
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                required
              />
              <textarea
                placeholder="Description"
                value={form.description}
                onChange={(e) => setForm({ ...form, description: e.target.value })}
              />
              <div style={{ display: 'flex', gap: 10 }}>
                <input
                  className="input"
                  type="number"
                  placeholder="Price"
                  value={form.price}
                  onChange={(e) => setForm({ ...form, price: e.target.value })}
                  required
                />
                <input
                  className="input"
                  type="number"
                  placeholder="Stock"
                  value={form.stock}
                  onChange={(e) => setForm({ ...form, stock: e.target.value })}
                  required
                />
              </div>
              <select value={form.categoryId} onChange={(e) => setForm({ ...form, categoryId: e.target.value })}>
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
              <select value={form.vendorId} onChange={(e) => setForm({ ...form, vendorId: e.target.value })}>
                {vendors.map((v) => (
                  <option key={v.id} value={v.id}>
                    {v.name}
                  </option>
                ))}
              </select>
              <select value={form.cafeteriaId} onChange={(e) => setForm({ ...form, cafeteriaId: e.target.value })}>
                {cafeterias.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 600, marginBottom: 4 }}>
                  Food Image (Firebase Storage / Upload)
                </label>
                <input type="file" accept="image/*" onChange={handleImageUpload} />
                {uploading && <div style={{ fontSize: 12, color: 'var(--accent)' }}>Uploading image...</div>}
                {form.imageUrl && (
                  <input
                    className="input"
                    style={{ marginTop: 6 }}
                    value={form.imageUrl}
                    onChange={(e) => setForm({ ...form, imageUrl: e.target.value })}
                    placeholder="Image URL"
                  />
                )}
              </div>
              <label style={{ fontSize: 13, display: 'flex', gap: 8, alignItems: 'center' }}>
                <input
                  type="checkbox"
                  checked={form.isVeg}
                  onChange={(e) => setForm({ ...form, isVeg: e.target.checked })}
                />
                Vegetarian Item
              </label>
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                <button type="button" className="btn btn-secondary" onClick={() => setShowModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary">
                  Save Item
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

export function PaymentsPage() {
  const [payments, setPayments] = useState([]);
  useEffect(() => {
    api.get('/admin/payments').then((res) => setPayments(res.data.data));
  }, []);

  return (
    <div>
      <h2 style={{ margin: '0 0 6px', fontSize: 22 }}>Payment Monitoring (Simulated Gateway)</h2>
      <p style={{ margin: '0 0 18px', fontSize: 13, color: 'var(--text-muted)' }}>
        Audit simulated payment transactions, refunds, and order references.
      </p>
      <div className="card">
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Transaction Ref</th>
                <th>Order ID</th>
                <th>Method</th>
                <th>Amount</th>
                <th>Status</th>
                <th>Date</th>
              </tr>
            </thead>
            <tbody>
              {payments.map((p) => (
                <tr key={p.id}>
                  <td style={{ fontWeight: 700 }}>{p.transactionRef}</td>
                  <td>{p.orderId || 'N/A'}</td>
                  <td>{p.method}</td>
                  <td>
                    <strong>₹{p.amount}</strong>
                  </td>
                  <td>
                    <StatusBadge value={p.status} />
                  </td>
                  <td>{new Date(p.createdAt).toLocaleString()}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export function ReportsPage() {
  const [report, setReport] = useState(null);
  useEffect(() => {
    api.get('/reports/overview').then((res) => setReport(res.data.data));
  }, []);

  const handleDownloadCsv = async () => {
    const token = localStorage.getItem('elior_admin_token');
    const res = await fetch(`${API_BASE_URL}/api/reports/export`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const blob = await res.blob();
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'elior-platos-orders-report.csv';
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 18 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 22 }}>Sales & Operations Reports</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Daily, vendor-wise, and cafeteria-wise analytics with CSV export.
          </p>
        </div>
        <button className="btn btn-primary" onClick={handleDownloadCsv}>
          <Download size={15} /> Export CSV Report
        </button>
      </div>

      <div className="grid-2" style={{ marginBottom: 20 }}>
        <div className="card">
          <h3 style={{ marginTop: 0, fontSize: 15.5 }}>Cafeteria-Wise Sales (₹)</h3>
          <div style={{ width: '100%', height: 260 }}>
            <ResponsiveContainer>
              <BarChart data={report?.cafeteriaWiseSales || []}>
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="name" tick={{ fontSize: 12 }} />
                <YAxis />
                <Tooltip />
                <Bar dataKey="sales" fill="#4f46e5" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="card">
          <h3 style={{ marginTop: 0, fontSize: 15.5 }}>Popular Food Items</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Food Item</th>
                  <th>Qty Sold</th>
                  <th>Revenue</th>
                </tr>
              </thead>
              <tbody>
                {(report?.popularFoodItems || []).map((f) => (
                  <tr key={f.name}>
                    <td style={{ fontWeight: 600 }}>{f.name}</td>
                    <td>{f.quantity}</td>
                    <td>₹{f.revenue}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  );
}

export function RolesAuditPage() {
  const [roles, setRoles] = useState([]);
  const [logs, setLogs] = useState([]);
  const [events, setEvents] = useState([]);
  const [editingRole, setEditingRole] = useState(null);
  const [permText, setPermText] = useState('');
  const [saving, setSaving] = useState(false);

  const loadAll = () => {
    Promise.all([
      api.get('/admin/roles'),
      api.get('/admin/audit-logs'),
      api.get('/admin/events'),
    ]).then(([rRes, aRes, eRes]) => {
      setRoles(rRes.data.data || []);
      setLogs(aRes.data.data || []);
      setEvents(eRes.data.data || []);
    });
  };

  useEffect(() => {
    loadAll();
  }, []);

  const openEdit = (role) => {
    setEditingRole(role);
    setPermText((role.permissions || []).join(', '));
  };

  const handleSavePerms = async (e) => {
    e.preventDefault();
    if (!editingRole) return;
    setSaving(true);
    try {
      const permissions = permText
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);
      await api.put(`/admin/roles/${editingRole.name}/permissions`, { permissions });
      setEditingRole(null);
      loadAll();
    } finally {
      setSaving(false);
    }
  };

  return (
    <div>
      <div style={{ marginBottom: 16 }}>
        <h2 style={{ margin: 0, fontSize: 22 }}>Super Admin Security, Roles & Audit Logs</h2>
        <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
          Exclusive Super Admin console to manage RBAC role permissions, security audit trails, and Pub/Sub event logs.
        </p>
      </div>

      <div className="grid-2" style={{ marginBottom: 20 }}>
        <div className="card">
          <h3 style={{ marginTop: 0 }}>Role & Permission Matrix</h3>
          {roles.map((r) => (
            <div key={r.id} style={{ padding: '12px 0', borderBottom: '1px solid #f1f5f9' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 }}>
                <div style={{ fontWeight: 700, color: 'var(--accent)' }}>{r.name}</div>
                <button className="btn btn-secondary btn-sm" onClick={() => openEdit(r)}>
                  Edit Permissions
                </button>
              </div>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                {(r.permissions || []).map((p) => (
                  <span key={p} className="badge badge-neutral">
                    {p}
                  </span>
                ))}
              </div>
            </div>
          ))}
        </div>

        <div className="card">
          <h3 style={{ marginTop: 0 }}>Recent Audit Logs</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Action</th>
                  <th>Actor</th>
                  <th>Entity</th>
                  <th>Time</th>
                </tr>
              </thead>
              <tbody>
                {logs.slice(0, 15).map((l) => (
                  <tr key={l.id}>
                    <td style={{ fontWeight: 600 }}>{l.action}</td>
                    <td>
                      {l.actorName} ({l.actorRole})
                    </td>
                    <td>
                      {l.entityType}/{l.entityId}
                    </td>
                    <td style={{ fontSize: 11.5 }}>{new Date(l.createdAt).toLocaleString()}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>

      <div className="card">
        <h3 style={{ marginTop: 0 }}>Recent Pub/Sub Event Bus Stream</h3>
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Event ID</th>
                <th>Type</th>
                <th>Order / Entity</th>
                <th>Timestamp</th>
              </tr>
            </thead>
            <tbody>
              {events.slice(0, 10).map((evt) => (
                <tr key={evt.eventId}>
                  <td style={{ fontWeight: 600 }}>{evt.eventId}</td>
                  <td><span className="badge badge-info">{evt.eventType}</span></td>
                  <td>{evt.orderId || evt.entityId || '-'}</td>
                  <td style={{ fontSize: 11.5 }}>{new Date(evt.timestamp).toLocaleString()}</td>
                </tr>
              ))}
              {events.length === 0 && (
                <tr>
                  <td colSpan={4} style={{ color: 'var(--text-muted)' }}>No recent events published yet.</td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {editingRole && (
        <div className="modal-backdrop" onClick={() => setEditingRole(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <h3 style={{ marginTop: 0 }}>Edit Permissions • {editingRole.name}</h3>
            <form onSubmit={handleSavePerms} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <label style={{ fontSize: 12.5, fontWeight: 600 }}>
                Comma-separated permissions:
              </label>
              <textarea
                rows={4}
                value={permText}
                onChange={(e) => setPermText(e.target.value)}
                required
              />
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                <button type="button" className="btn btn-secondary" onClick={() => setEditingRole(null)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? 'Saving...' : 'Save Permissions'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
