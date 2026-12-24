import React, { useEffect, useState } from 'react';
import { Eye, Search, X } from 'lucide-react';
import api from '../api/client';
import { useAuth } from '../context/AuthContext';
import StatusBadge from '../components/StatusBadge';

export default function OrdersPage() {
  const { liveEvents } = useAuth();
  const [orders, setOrders] = useState([]);
  const [vendors, setVendors] = useState([]);
  const [cafeterias, setCafeterias] = useState([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [vendorFilter, setVendorFilter] = useState('');
  const [cafeteriaFilter, setCafeteriaFilter] = useState('');
  const [selectedOrder, setSelectedOrder] = useState(null);

  const load = async () => {
    const params = new URLSearchParams();
    if (search) params.set('search', search);
    if (statusFilter) params.set('status', statusFilter);
    if (vendorFilter) params.set('vendorId', vendorFilter);
    if (cafeteriaFilter) params.set('cafeteriaId', cafeteriaFilter);

    const [ordRes, venRes, cafRes] = await Promise.all([
      api.get(`/admin/orders?${params.toString()}`),
      api.get('/admin/vendors'),
      api.get('/admin/cafeterias'),
    ]);
    setOrders(ordRes.data.data);
    setVendors(venRes.data.data);
    setCafeterias(cafRes.data.data);
  };

  useEffect(() => {
    load();
  }, [statusFilter, vendorFilter, cafeteriaFilter, liveEvents.length]);

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 22 }}>Real-Time Order Monitoring</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Track every order across cafeterias, vendors, payment state, and full status timeline.
          </p>
        </div>
      </div>

      <div className="card" style={{ marginBottom: 16, display: 'flex', gap: 12, flexWrap: 'wrap' }}>
        <div style={{ flex: '2 1 220px', display: 'flex', gap: 8 }}>
          <input
            className="input"
            placeholder="Search order ID, employee or vendor..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
          />
          <button className="btn btn-primary" onClick={load}>
            <Search size={15} /> Search
          </button>
        </div>
        <select style={{ flex: '1 1 160px' }} value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
          <option value="">All Statuses</option>
          {['NEW', 'ACCEPTED', 'PREPARING', 'READY FOR PICKUP', 'COMPLETED', 'REJECTED', 'CANCELLED'].map((s) => (
            <option key={s} value={s}>
              {s}
            </option>
          ))}
        </select>
        <select style={{ flex: '1 1 160px' }} value={vendorFilter} onChange={(e) => setVendorFilter(e.target.value)}>
          <option value="">All Vendors</option>
          {vendors.map((v) => (
            <option key={v.id} value={v.id}>
              {v.name}
            </option>
          ))}
        </select>
        <select style={{ flex: '1 1 160px' }} value={cafeteriaFilter} onChange={(e) => setCafeteriaFilter(e.target.value)}>
          <option value="">All Cafeterias</option>
          {cafeterias.map((c) => (
            <option key={c.id} value={c.id}>
              {c.name}
            </option>
          ))}
        </select>
      </div>

      <div className="card">
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Order ID</th>
                <th>Employee</th>
                <th>Cafeteria</th>
                <th>Vendor</th>
                <th>Slot</th>
                <th>Amount</th>
                <th>Payment</th>
                <th>Status</th>
                <th>Timeline</th>
              </tr>
            </thead>
            <tbody>
              {orders.map((o) => (
                <tr key={o.id}>
                  <td style={{ fontWeight: 700 }}>{o.id}</td>
                  <td>
                    <div>{o.employeeName}</div>
                    <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>{o.employeeId}</div>
                  </td>
                  <td>{o.cafeteriaName}</td>
                  <td>{o.vendorName}</td>
                  <td>{o.pickupSlot}</td>
                  <td>
                    <strong>₹{o.totalAmount}</strong>
                  </td>
                  <td>
                    <StatusBadge value={o.paymentStatus} />
                  </td>
                  <td>
                    <StatusBadge value={o.status} />
                  </td>
                  <td>
                    <button className="btn btn-secondary btn-sm" onClick={() => setSelectedOrder(o)}>
                      <Eye size={14} /> View
                    </button>
                  </td>
                </tr>
              ))}
              {orders.length === 0 && (
                <tr>
                  <td colSpan={9} style={{ textAlign: 'center', color: 'var(--text-muted)', padding: 28 }}>
                    No orders match the current filters.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {selectedOrder && (
        <div className="modal-backdrop" onClick={() => setSelectedOrder(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 }}>
              <h3 style={{ margin: 0 }}>Order {selectedOrder.id}</h3>
              <button className="btn btn-secondary btn-sm" onClick={() => setSelectedOrder(null)}>
                <X size={15} />
              </button>
            </div>
            <div style={{ display: 'flex', gap: 10, marginBottom: 14 }}>
              <StatusBadge value={selectedOrder.status} />
              <StatusBadge value={selectedOrder.paymentStatus} />
              <span className="badge badge-neutral">OTP: {selectedOrder.pickupOtp}</span>
            </div>
            <p style={{ fontSize: 13, margin: '0 0 12px' }}>
              <strong>Employee:</strong> {selectedOrder.employeeName} ({selectedOrder.employeeId}) •{' '}
              <strong>Vendor:</strong> {selectedOrder.vendorName}
            </p>
            {selectedOrder.rejectionReason && (
              <div className="badge badge-danger" style={{ marginBottom: 12, padding: '8px 12px' }}>
                Rejection / Cancellation Reason: {selectedOrder.rejectionReason}
              </div>
            )}
            <div style={{ fontWeight: 700, fontSize: 13, marginBottom: 6 }}>Items</div>
            <div style={{ background: '#f8fafc', padding: 12, borderRadius: 10, marginBottom: 16 }}>
              {(selectedOrder.items || []).map((i, idx) => (
                <div key={idx} style={{ display: 'flex', justifyContent: 'space-between', fontSize: 13, marginBottom: 4 }}>
                  <span>
                    {i.quantity}x {i.name}
                  </span>
                  <strong>₹{i.lineTotal}</strong>
                </div>
              ))}
              <hr style={{ border: 'none', borderTop: '1px solid var(--border)', margin: '8px 0' }} />
              <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 13.5, fontWeight: 700 }}>
                <span>Total (incl. ₹{selectedOrder.taxAmount} tax)</span>
                <span>₹{selectedOrder.totalAmount}</span>
              </div>
            </div>

            <div style={{ fontWeight: 700, fontSize: 13, marginBottom: 8 }}>Order Status Timeline</div>
            {(selectedOrder.statusHistory || []).map((h, idx) => (
              <div
                key={idx}
                style={{
                  borderLeft: '2px solid var(--accent)',
                  paddingLeft: 12,
                  marginBottom: 10,
                  fontSize: 12.5,
                }}
              >
                <div style={{ fontWeight: 700 }}>{h.status}</div>
                <div style={{ color: 'var(--text-muted)' }}>{h.note}</div>
                <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>{new Date(h.timestamp).toLocaleString()}</div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
