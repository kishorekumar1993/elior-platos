import React, { useEffect, useState } from 'react';
import { Plus, CheckCircle2, XCircle, Power, Lock } from 'lucide-react';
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
  const [showModal, setShowModal] = useState(false);
  const [form, setForm] = useState({ name: '', businessName: '', email: '', phone: '', cafeteriaId: 'CAF001' });

  const load = async () => {
    const [vRes, cRes] = await Promise.all([api.get('/admin/vendors'), api.get('/admin/cafeterias')]);
    setVendors(vRes.data.data);
    setCafeterias(cRes.data.data);
  };
  useEffect(() => {
    load();
  }, []);

  const handleCreate = async (e) => {
    e.preventDefault();
    await api.post('/vendors', form);
    setShowModal(false);
    setForm({ name: '', businessName: '', email: '', phone: '', cafeteriaId: cafeterias[0]?.id || 'CAF001' });
    load();
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
        <div>
          <h2 style={{ margin: 0, fontSize: 22 }}>Vendor Management</h2>
          <p style={{ margin: '4px 0 0', fontSize: 13, color: 'var(--text-muted)' }}>
            Onboard cafeteria kitchens, approve applications, and control vendor access.
          </p>
        </div>
        <button className="btn btn-primary" onClick={() => setShowModal(true)}>
          <Plus size={16} /> Add Vendor
        </button>
      </div>

      <div className="card">
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>ID</th>
                <th>Vendor Name</th>
                <th>Email / Phone</th>
                <th>Cafeteria</th>
                <th>Approval</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {vendors.map((v) => (
                <tr key={v.id}>
                  <td style={{ fontWeight: 700 }}>{v.id}</td>
                  <td>
                    <div style={{ fontWeight: 600 }}>{v.name}</div>
                    <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>{v.businessName}</div>
                  </td>
                  <td>
                    <div>{v.email}</div>
                    <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>{v.phone}</div>
                  </td>
                  <td>{v.cafeteriaId}</td>
                  <td>
                    <StatusBadge value={v.approvalStatus} />
                  </td>
                  <td>
                    <StatusBadge value={v.status} />
                  </td>
                  <td style={{ display: 'flex', gap: 6 }}>
                    <button
                      className="btn btn-success btn-sm"
                      onClick={() => api.post(`/vendors/${v.id}/approve`).then(load)}
                    >
                      <CheckCircle2 size={13} /> Approve
                    </button>
                    <button
                      className="btn btn-danger btn-sm"
                      onClick={() => api.post(`/vendors/${v.id}/reject`).then(load)}
                    >
                      <XCircle size={13} /> Reject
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
