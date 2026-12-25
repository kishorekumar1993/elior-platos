import React, { useEffect, useState } from 'react';
import {
  Plus,
  CheckCircle2,
  XCircle,
  Power,
  Lock,
  Search,
  Store,
  TrendingUp,
  Clock,
  Eye,
  LayoutGrid,
  List,
  RefreshCw,
  Mail,
  Phone,
  Building2,
} from 'lucide-react';
import api from '../api/client';
import StatusBadge from '../components/StatusBadge';
import { useAuth } from '../context/AuthContext';

export function CafeteriasPage() {
  const { user } = useAuth();
  const isSuperAdmin = user?.role === 'SUPER_ADMIN';
  const [cafeterias, setCafeterias] = useState([]);
  const [showModal, setShowModal] = useState(false);
  const [form, setForm] = useState({ name: '', officeLocation: '', building: '', operatingHours: '08:00 - 20:00' });

  const load = async () => {
    const res = await api.get('/admin/cafeterias');
    setCafeterias(res.data.data);
  };
  useEffect(() => {
    load();
  }, []);

  const handleCreate = async (e) => {
    e.preventDefault();
    await api.post('/cafeterias', form);
    setShowModal(false);
    setForm({ name: '', officeLocation: '', building: '', operatingHours: '08:00 - 20:00' });
    load();
  };

  const toggleActive = async (caf) => {
    await api.patch(`/cafeterias/${caf.id}`, { isActive: !caf.isActive });
    load();
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 22 }}>Cafeteria Management</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Configure office cafeterias, operating hours, pickup slots, and vendor mappings.
          </p>
        </div>
        {isSuperAdmin ? (
          <button className="btn btn-primary" onClick={() => setShowModal(true)}>
            <Plus size={16} /> Add Cafeteria
          </button>
        ) : (
          <span className="badge badge-neutral" style={{ padding: '7px 12px', gap: 6 }}>
            <Lock size={13} /> Super Admin Only to Create
          </span>
        )}
      </div>

      <div className="card">
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>ID</th>
                <th>Name</th>
                <th>Office Location</th>
                <th>Hours</th>
                <th>Vendors</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {cafeterias.map((c) => (
                <tr key={c.id}>
                  <td style={{ fontWeight: 700 }}>{c.id}</td>
                  <td>{c.name}</td>
                  <td>{c.officeLocation}</td>
                  <td>{c.operatingHours}</td>
                  <td>{(c.vendorIds || []).join(', ') || 'None'}</td>
                  <td>
                    <StatusBadge value={c.isActive ? 'ACTIVE' : 'INACTIVE'} />
                  </td>
                  <td>
                    <button className="btn btn-secondary btn-sm" onClick={() => toggleActive(c)}>
                      <Power size={13} /> {c.isActive ? 'Deactivate' : 'Activate'}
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
            <h3 style={{ marginTop: 0 }}>Create Cafeteria</h3>
            <form onSubmit={handleCreate} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <input
                className="input"
                placeholder="Cafeteria Name"
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                required
              />
              <input
                className="input"
                placeholder="Office Location"
                value={form.officeLocation}
                onChange={(e) => setForm({ ...form, officeLocation: e.target.value })}
                required
              />
              <input
                className="input"
                placeholder="Building / Floor"
                value={form.building}
                onChange={(e) => setForm({ ...form, building: e.target.value })}
              />
              <input
                className="input"
                placeholder="Operating Hours"
                value={form.operatingHours}
                onChange={(e) => setForm({ ...form, operatingHours: e.target.value })}
              />
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                <button type="button" className="btn btn-secondary" onClick={() => setShowModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary">
                  Save Cafeteria
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

export function VendorsPage() {
  const [vendors, setVendors] = useState([]);
  const [cafeterias, setCafeterias] = useState([]);
  const [orders, setOrders] = useState([]);
  const [foodItems, setFoodItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [cafFilter, setCafFilter] = useState('ALL');
  const [statusFilter, setStatusFilter] = useState('ALL');
  const [viewMode, setViewMode] = useState('GRID'); // GRID | TABLE
  const [showModal, setShowModal] = useState(false);
  const [selectedVendor, setSelectedVendor] = useState(null);
  const [form, setForm] = useState({ name: '', businessName: '', email: '', phone: '', cafeteriaId: 'CAF001' });

  const load = async () => {
    setLoading(true);
    try {
      const [vRes, cRes, oRes, fRes] = await Promise.all([
        api.get('/admin/vendors'),
        api.get('/admin/cafeterias'),
        api.get('/admin/orders'),
        api.get('/food-items'),
      ]);
      setVendors(vRes.data.data || []);
      setCafeterias(cRes.data.data || []);
      setOrders(oRes.data.data || []);
      setFoodItems(fRes.data.data || []);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    load();
  }, []);

  const cafeteriaMap = Object.fromEntries(cafeterias.map((c) => [c.id, c.name]));

  const getVendorMetrics = (vendorId) => {
    const vOrders = orders.filter((o) => o.vendorId === vendorId);
    const vSales = vOrders
      .filter((o) => o.paymentStatus === 'SUCCESS' && !['REJECTED', 'CANCELLED'].contains?.(o.status) && !['REJECTED', 'CANCELLED'].includes(o.status))
      .reduce((sum, o) => sum + Number(o.totalAmount || 0), 0);
    const vItems = foodItems.filter((f) => f.vendorId === vendorId).length;
    return {
      orderCount: vOrders.length,
      completedCount: vOrders.filter((o) => o.status === 'COMPLETED').length,
      sales: vSales,
      itemCount: vItems,
    };
  };

  const totalRevenue = vendors.reduce((sum, v) => sum + getVendorMetrics(v.id).sales, 0);
  const approvedCount = vendors.filter((v) => v.approvalStatus === 'APPROVED' && v.status === 'ACTIVE').length;
  const pendingCount = vendors.filter((v) => v.approvalStatus === 'PENDING').length;

  const filteredVendors = vendors.filter((v) => {
    if (cafFilter !== 'ALL' && v.cafeteriaId !== cafFilter) return false;
    if (statusFilter === 'APPROVED' && v.approvalStatus !== 'APPROVED') return false;
    if (statusFilter === 'PENDING' && v.approvalStatus !== 'PENDING') return false;
    if (statusFilter === 'REJECTED' && v.approvalStatus !== 'REJECTED') return false;
    if (statusFilter === 'INACTIVE' && v.status !== 'INACTIVE') return false;
    if (search.trim()) {
      const q = search.trim().toLowerCase();
      return (
        v.name?.toLowerCase().includes(q) ||
        v.businessName?.toLowerCase().includes(q) ||
        v.id?.toLowerCase().includes(q) ||
        v.email?.toLowerCase().includes(q)
      );
    }
    return true;
  });

  const handleCreate = async (e) => {
    e.preventDefault();
    await api.post('/vendors', form);
    setShowModal(false);
    setForm({ name: '', businessName: '', email: '', phone: '', cafeteriaId: cafeterias[0]?.id || 'CAF001' });
    load();
  };

  const toggleVendorStatus = async (v) => {
    const nextStatus = v.status === 'ACTIVE' ? 'INACTIVE' : 'ACTIVE';
    await api.patch(`/vendors/${v.id}`, { status: nextStatus });
    if (selectedVendor?.id === v.id) {
      setSelectedVendor({ ...v, status: nextStatus });
    }
    load();
  };

  const handleApprove = async (v) => {
    await api.post(`/vendors/${v.id}/approve`);
    if (selectedVendor?.id === v.id) {
      setSelectedVendor({ ...v, approvalStatus: 'APPROVED', status: 'ACTIVE' });
    }
    load();
  };

  const handleReject = async (v) => {
    await api.post(`/vendors/${v.id}/reject`);
    if (selectedVendor?.id === v.id) {
      setSelectedVendor({ ...v, approvalStatus: 'REJECTED', status: 'INACTIVE' });
    }
    load();
  };

  return (
    <div>
      {/* Page Header */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 18, flexWrap: 'wrap', gap: 12 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 23, fontWeight: 800 }}>Vendor Kitchen Management</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Onboard cafeteria kitchens, monitor live sales performance, approve applications, and control access.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button className="btn btn-secondary" onClick={load}>
            <RefreshCw size={15} /> Refresh
          </button>
          <button className="btn btn-primary" onClick={() => setShowModal(true)}>
            <Plus size={16} /> Onboard Vendor
          </button>
        </div>
      </div>

      {/* KPI Summary Cards */}
      <div className="kpi-grid" style={{ marginBottom: 18 }}>
        <div className="card" style={{ borderLeft: '4px solid var(--indigo)', padding: 16 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted)', textTransform: 'uppercase' }}>Total Kitchens</span>
            <Store size={18} color="var(--indigo)" />
          </div>
          <div style={{ fontSize: 26, fontWeight: 800, marginTop: 6 }}>{vendors.length}</div>
        </div>

        <div className="card" style={{ borderLeft: '4px solid var(--teal)', padding: 16 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted)', textTransform: 'uppercase' }}>Active & Approved</span>
            <CheckCircle2 size={18} color="var(--teal)" />
          </div>
          <div style={{ fontSize: 26, fontWeight: 800, marginTop: 6, color: 'var(--teal)' }}>{approvedCount}</div>
        </div>

        <div className="card" style={{ borderLeft: '4px solid var(--warning)', padding: 16 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted)', textTransform: 'uppercase' }}>Pending Review</span>
            <Clock size={18} color="var(--warning)" />
          </div>
          <div style={{ fontSize: 26, fontWeight: 800, marginTop: 6, color: 'var(--warning)' }}>{pendingCount}</div>
        </div>

        <div className="card" style={{ borderLeft: '4px solid var(--accent)', padding: 16 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted)', textTransform: 'uppercase' }}>Total Vendor Sales</span>
            <TrendingUp size={18} color="var(--accent)" />
          </div>
          <div style={{ fontSize: 26, fontWeight: 800, marginTop: 6, color: 'var(--accent)' }}>
            ₹{totalRevenue.toLocaleString()}
          </div>
        </div>
      </div>

      {/* Filter & Search Toolbar */}
      <div className="card" style={{ padding: 14, marginBottom: 18 }}>
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 12, alignItems: 'center', justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, alignItems: 'center', flex: 1 }}>
            <div style={{ position: 'relative', minWidth: 240, flex: '1 1 240px', maxWidth: 340 }}>
              <Search size={15} color="#64748b" style={{ position: 'absolute', left: 12, top: '50%', transform: 'translateY(-50%)' }} />
              <input
                className="input"
                style={{ paddingLeft: 36 }}
                placeholder="Search vendor name, ID or email..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
              />
            </div>

            <select
              value={cafFilter}
              onChange={(e) => setCafFilter(e.target.value)}
              style={{ width: 'auto', minWidth: 180 }}
            >
              <option value="ALL">All Cafeterias</option>
              {cafeterias.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name}
                </option>
              ))}
            </select>

            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              {['ALL', 'APPROVED', 'PENDING', 'REJECTED', 'INACTIVE'].map((st) => (
                <button
                  key={st}
                  type="button"
                  className={`btn btn-sm ${statusFilter === st ? 'btn-primary' : 'btn-secondary'}`}
                  onClick={() => setStatusFilter(st)}
                >
                  {st === 'ALL' ? 'All' : st.charAt(0) + st.slice(1).toLowerCase()}
                </button>
              ))}
            </div>
          </div>

          <div style={{ display: 'flex', gap: 4, background: '#f1f5f9', padding: 4, borderRadius: 10 }}>
            <button
              type="button"
              className={`btn btn-sm ${viewMode === 'GRID' ? 'btn-primary' : 'btn-secondary'}`}
              style={{ border: 'none' }}
              onClick={() => setViewMode('GRID')}
            >
              <LayoutGrid size={14} /> Cards
            </button>
            <button
              type="button"
              className={`btn btn-sm ${viewMode === 'TABLE' ? 'btn-primary' : 'btn-secondary'}`}
              style={{ border: 'none' }}
              onClick={() => setViewMode('TABLE')}
            >
              <List size={14} /> Table
            </button>
          </div>
        </div>
      </div>

      {loading && vendors.length === 0 ? (
        <div className="card">Loading vendor kitchens...</div>
      ) : filteredVendors.length === 0 ? (
        <div className="card" style={{ textAlign: 'center', padding: 40, color: 'var(--text-muted)' }}>
          No vendors match your current search or filter.
        </div>
      ) : viewMode === 'GRID' ? (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(340px, 1fr))', gap: 18 }}>
          {filteredVendors.map((v) => {
            const metrics = getVendorMetrics(v.id);
            const isApproved = v.approvalStatus === 'APPROVED';
            const isActive = v.status === 'ACTIVE';

            return (
              <div
                key={v.id}
                className="card"
                style={{
                  padding: 0,
                  overflow: 'hidden',
                  display: 'flex',
                  flexDirection: 'column',
                  borderTop: `4px solid ${isApproved && isActive ? 'var(--teal)' : v.approvalStatus === 'PENDING' ? 'var(--warning)' : 'var(--danger)'}`,
                }}
              >
                <div style={{ padding: 18, flex: 1 }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12, marginBottom: 12 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                      <div
                        style={{
                          width: 46,
                          height: 46,
                          borderRadius: 12,
                          background: 'var(--indigo-soft)',
                          color: 'var(--indigo)',
                          display: 'grid',
                          placeItems: 'center',
                          fontWeight: 800,
                          fontSize: 16,
                          flexShrink: 0,
                        }}
                      >
                        {(v.name || 'V').slice(0, 2).toUpperCase()}
                      </div>
                      <div>
                        <div style={{ fontWeight: 800, fontSize: 16 }}>{v.name}</div>
                        <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                          {v.id} • {v.businessName}
                        </div>
                      </div>
                    </div>
                    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: 4 }}>
                      <StatusBadge value={v.approvalStatus} />
                      <StatusBadge value={v.status} />
                    </div>
                  </div>

                  <div style={{ display: 'flex', flexDirection: 'column', gap: 6, fontSize: 12.5, color: 'var(--text-muted)', marginBottom: 14 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <Building2 size={14} color="var(--indigo)" />
                      <span style={{ color: 'var(--text)', fontWeight: 600 }}>
                        {cafeteriaMap[v.cafeteriaId] || v.cafeteriaId}
                      </span>
                    </div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <Mail size={14} />
                      <span>{v.email}</span>
                    </div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <Phone size={14} />
                      <span>{v.phone || 'Not provided'}</span>
                    </div>
                  </div>

                  {/* Mini Metrics Strip */}
                  <div
                    style={{
                      display: 'grid',
                      gridTemplateColumns: 'repeat(3, 1fr)',
                      gap: 8,
                      background: '#f8fafc',
                      padding: 10,
                      borderRadius: 12,
                      border: '1px solid var(--border)',
                    }}
                  >
                    <div>
                      <div style={{ fontSize: 10.5, color: 'var(--text-muted)', fontWeight: 600 }}>ORDERS</div>
                      <div style={{ fontSize: 15, fontWeight: 800 }}>{metrics.orderCount}</div>
                    </div>
                    <div>
                      <div style={{ fontSize: 10.5, color: 'var(--text-muted)', fontWeight: 600 }}>DISHES</div>
                      <div style={{ fontSize: 15, fontWeight: 800 }}>{metrics.itemCount}</div>
                    </div>
                    <div>
                      <div style={{ fontSize: 10.5, color: 'var(--text-muted)', fontWeight: 600 }}>SALES</div>
                      <div style={{ fontSize: 15, fontWeight: 800, color: 'var(--teal)' }}>₹{metrics.sales}</div>
                    </div>
                  </div>
                </div>

                {/* Card Footer Actions */}
                <div
                  style={{
                    padding: '12px 18px',
                    background: '#f8fafc',
                    borderTop: '1px solid var(--border)',
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    gap: 8,
                    flexWrap: 'wrap',
                  }}
                >
                  <button className="btn btn-secondary btn-sm" onClick={() => setSelectedVendor(v)}>
                    <Eye size={13} /> Details
                  </button>
                  <div style={{ display: 'flex', gap: 6 }}>
                    {v.approvalStatus !== 'APPROVED' && (
                      <button className="btn btn-success btn-sm" onClick={() => handleApprove(v)}>
                        <CheckCircle2 size={13} /> Approve
                      </button>
                    )}
                    {v.approvalStatus !== 'REJECTED' && (
                      <button className="btn btn-danger btn-sm" onClick={() => handleReject(v)}>
                        <XCircle size={13} /> Reject
                      </button>
                    )}
                    <button className="btn btn-secondary btn-sm" onClick={() => toggleVendorStatus(v)}>
                      <Power size={13} /> {isActive ? 'Disable' : 'Enable'}
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      ) : (
        <div className="card">
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Vendor</th>
                  <th>Contact</th>
                  <th>Cafeteria</th>
                  <th>Orders / Sales</th>
                  <th>Approval</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {filteredVendors.map((v) => {
                  const metrics = getVendorMetrics(v.id);
                  return (
                    <tr key={v.id}>
                      <td>
                        <div style={{ fontWeight: 700 }}>{v.name}</div>
                        <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>
                          {v.id} • {v.businessName}
                        </div>
                      </td>
                      <td>
                        <div>{v.email}</div>
                        <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>{v.phone}</div>
                      </td>
                      <td>{cafeteriaMap[v.cafeteriaId] || v.cafeteriaId}</td>
                      <td>
                        <div style={{ fontWeight: 700 }}>₹{metrics.sales.toLocaleString()}</div>
                        <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>
                          {metrics.orderCount} orders • {metrics.itemCount} items
                        </div>
                      </td>
                      <td>
                        <StatusBadge value={v.approvalStatus} />
                      </td>
                      <td>
                        <StatusBadge value={v.status} />
                      </td>
                      <td>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          <button className="btn btn-secondary btn-sm" onClick={() => setSelectedVendor(v)}>
                            <Eye size={13} /> Details
                          </button>
                          <button className="btn btn-success btn-sm" onClick={() => handleApprove(v)}>
                            <CheckCircle2 size={13} /> Approve
                          </button>
                          <button className="btn btn-danger btn-sm" onClick={() => handleReject(v)}>
                            <XCircle size={13} /> Reject
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Vendor Detail Modal */}
      {selectedVendor && (
        <div className="modal-backdrop" onClick={() => setSelectedVendor(null)}>
          <div className="modal" style={{ maxWidth: 520 }} onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 14 }}>
              <div>
                <h3 style={{ margin: 0 }}>{selectedVendor.name}</h3>
                <div style={{ fontSize: 12.5, color: 'var(--text-muted)' }}>
                  {selectedVendor.id} • {selectedVendor.businessName}
                </div>
              </div>
              <div style={{ display: 'flex', gap: 6 }}>
                <StatusBadge value={selectedVendor.approvalStatus} />
                <StatusBadge value={selectedVendor.status} />
              </div>
            </div>

            {(() => {
              const m = getVendorMetrics(selectedVendor.id);
              return (
                <div className="kpi-grid" style={{ gridTemplateColumns: 'repeat(3, 1fr)', marginBottom: 16 }}>
                  <div className="card" style={{ padding: 12 }}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>Total Orders</div>
                    <div style={{ fontSize: 20, fontWeight: 800 }}>{m.orderCount}</div>
                  </div>
                  <div className="card" style={{ padding: 12 }}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>Completed</div>
                    <div style={{ fontSize: 20, fontWeight: 800, color: 'var(--teal)' }}>{m.completedCount}</div>
                  </div>
                  <div className="card" style={{ padding: 12 }}>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>Revenue</div>
                    <div style={{ fontSize: 20, fontWeight: 800, color: 'var(--accent)' }}>₹{m.sales}</div>
                  </div>
                </div>
              );
            })()}

            <div style={{ display: 'grid', gap: 8, fontSize: 13.5, marginBottom: 18 }}>
              <div><strong>Email:</strong> {selectedVendor.email}</div>
              <div><strong>Phone:</strong> {selectedVendor.phone || '-'}</div>
              <div><strong>Assigned Cafeteria:</strong> {cafeteriaMap[selectedVendor.cafeteriaId] || selectedVendor.cafeteriaId}</div>
            </div>

            <div style={{ display: 'flex', gap: 8, justifyContent: 'flex-end', flexWrap: 'wrap' }}>
              <button className="btn btn-success btn-sm" onClick={() => handleApprove(selectedVendor)}>
                <CheckCircle2 size={14} /> Approve
              </button>
              <button className="btn btn-danger btn-sm" onClick={() => handleReject(selectedVendor)}>
                <XCircle size={14} /> Reject
              </button>
              <button className="btn btn-secondary btn-sm" onClick={() => toggleVendorStatus(selectedVendor)}>
                <Power size={14} /> {selectedVendor.status === 'ACTIVE' ? 'Deactivate' : 'Activate'}
              </button>
              <button className="btn btn-primary btn-sm" onClick={() => setSelectedVendor(null)}>
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {showModal && (
        <div className="modal-backdrop" onClick={() => setShowModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <h3 style={{ marginTop: 0 }}>Onboard New Vendor</h3>
            <form onSubmit={handleCreate} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <input
                className="input"
                placeholder="Kitchen / Counter Name"
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                required
              />
              <input
                className="input"
                placeholder="Legal Business Name"
                value={form.businessName}
                onChange={(e) => setForm({ ...form, businessName: e.target.value })}
                required
              />
              <input
                className="input"
                type="email"
                placeholder="Vendor Email"
                value={form.email}
                onChange={(e) => setForm({ ...form, email: e.target.value })}
                required
              />
              <input
                className="input"
                placeholder="Phone"
                value={form.phone}
                onChange={(e) => setForm({ ...form, phone: e.target.value })}
                required
              />
              <select
                value={form.cafeteriaId}
                onChange={(e) => setForm({ ...form, cafeteriaId: e.target.value })}
              >
                {cafeterias.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                <button type="button" className="btn btn-secondary" onClick={() => setShowModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary">
                  Create Vendor
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

export function EmployeesPage() {
  const [employees, setEmployees] = useState([]);
  const [cafeterias, setCafeterias] = useState([]);
  const [search, setSearch] = useState('');
  const [showModal, setShowModal] = useState(false);
  const [form, setForm] = useState({
    name: '',
    email: '',
    employeeId: '',
    department: 'Engineering',
    officeLocation: 'Bangalore Tech Park - Block A',
    cafeteriaId: 'CAF001',
  });

  const load = async () => {
    const [eRes, cRes] = await Promise.all([
      api.get(`/admin/employees?search=${encodeURIComponent(search)}`),
      api.get('/admin/cafeterias'),
    ]);
    setEmployees(eRes.data.data);
    setCafeterias(cRes.data.data);
  };
  useEffect(() => {
    load();
  }, []);

  const handleCreate = async (e) => {
    e.preventDefault();
    await api.post('/admin/employees', form);
    setShowModal(false);
    setForm({
      name: '',
      email: '',
      employeeId: '',
      department: 'Engineering',
      officeLocation: 'Bangalore Tech Park - Block A',
      cafeteriaId: 'CAF001',
    });
    load();
  };

  const toggleStatus = async (emp) => {
    const next = emp.status === 'ACTIVE' ? 'INACTIVE' : 'ACTIVE';
    await api.patch(`/users/${emp.id}`, { status: next });
    load();
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 22 }}>Employee Management</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Manage employee accounts, office locations, departments, and account status.
          </p>
        </div>
        <button className="btn btn-primary" onClick={() => setShowModal(true)}>
          <Plus size={16} /> Add Employee
        </button>
      </div>

      <div className="card" style={{ marginBottom: 16, display: 'flex', gap: 10 }}>
        <input
          className="input"
          placeholder="Search employee by name, email or ID..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
        <button className="btn btn-secondary" onClick={load}>
          Filter
        </button>
      </div>

      <div className="card">
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Emp ID</th>
                <th>Name</th>
                <th>Email</th>
                <th>Department</th>
                <th>Office / Cafeteria</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {employees.map((e) => (
                <tr key={e.id}>
                  <td style={{ fontWeight: 700 }}>{e.employeeId}</td>
                  <td>{e.name}</td>
                  <td>{e.email}</td>
                  <td>{e.department}</td>
                  <td>
                    {e.officeLocation} ({e.cafeteriaId})
                  </td>
                  <td>
                    <StatusBadge value={e.status} />
                  </td>
                  <td>
                    <button className="btn btn-secondary btn-sm" onClick={() => toggleStatus(e)}>
                      {e.status === 'ACTIVE' ? 'Deactivate' : 'Activate'}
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
            <h3 style={{ marginTop: 0 }}>Add Corporate Employee</h3>
            <form onSubmit={handleCreate} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <input
                className="input"
                placeholder="Full Name"
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                required
              />
              <input
                className="input"
                type="email"
                placeholder="Corporate Email"
                value={form.email}
                onChange={(e) => setForm({ ...form, email: e.target.value })}
                required
              />
              <input
                className="input"
                placeholder="Employee ID (e.g., EMP1009)"
                value={form.employeeId}
                onChange={(e) => setForm({ ...form, employeeId: e.target.value })}
                required
              />
              <input
                className="input"
                placeholder="Department"
                value={form.department}
                onChange={(e) => setForm({ ...form, department: e.target.value })}
              />
              <select
                value={form.cafeteriaId}
                onChange={(e) => setForm({ ...form, cafeteriaId: e.target.value })}
              >
                {cafeterias.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}
                  </option>
                ))}
              </select>
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                <button type="button" className="btn btn-secondary" onClick={() => setShowModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary">
                  Create Employee
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
