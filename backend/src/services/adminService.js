const bcrypt = require('bcryptjs');
const { v4: uuidv4 } = require('uuid');
const { getDb } = require('../repositories/firestoreClient');
const { syncFirebaseAuthUser } = require('../config/firebase');
const cache = require('../utils/cache');
const auditRepo = require('../repositories/auditRepository');
const { sanitizeUser } = require('./authService');
const { ConflictError, NotFoundError } = require('../utils/errors');

async function listUsers({ role, search } = {}) {
  const db = getDb();
  let query = db.collection('users');
  if (role) query = query.where('role', '==', role);
  const snap = await query.get();
  let users = snap.docs.map((d) => sanitizeUser({ id: d.id, ...d.data() }));

  if (search && search.trim()) {
    const q = search.trim().toLowerCase();
    users = users.filter(
      (u) =>
        (u.name || '').toLowerCase().includes(q) ||
        (u.email || '').toLowerCase().includes(q) ||
        (u.employeeId || '').toLowerCase().includes(q)
    );
  }
  return users;
}

async function createEmployee(data, actor) {
  const db = getDb();
  const normalizedEmail = data.email.trim().toLowerCase();

  const existing = await db.collection('users').where('email', '==', normalizedEmail).limit(1).get();
  if (!existing.empty) throw new ConflictError('Email already registered');

  const existingCode = await db.collection('users').where('employeeId', '==', data.employeeId).limit(1).get();
  if (!existingCode.empty) throw new ConflictError('Employee ID already registered');

  const id = `USR-EMP-${uuidv4().slice(0, 6).toUpperCase()}`;
  const now = new Date().toISOString();
  const userDoc = {
    id,
    name: data.name,
    email: normalizedEmail,
    employeeId: data.employeeId,
    passwordHash: bcrypt.hashSync(data.password || 'Employee@123', 10),
    role: 'EMPLOYEE',
    department: data.department,
    officeLocation: data.officeLocation,
    cafeteriaId: data.cafeteriaId,
    phone: data.phone,
    status: data.status || 'ACTIVE',
    fcmTokens: [],
    createdAt: now,
    updatedAt: now,
  };
  await db.collection('users').doc(id).set(userDoc);

  await syncFirebaseAuthUser({
    uid: id,
    email: normalizedEmail,
    password: data.password || 'Employee@123',
    displayName: data.name,
    disabled: userDoc.status !== 'ACTIVE',
    customClaims: { role: 'EMPLOYEE', cafeteriaId: data.cafeteriaId },
  });

  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'EMPLOYEE_CREATED',
    entityType: 'users',
    entityId: id,
    details: { employeeId: data.employeeId, email: normalizedEmail },
  });

  return sanitizeUser(userDoc);
}

async function updateUser(id, data, actor) {
  const db = getDb();
  const ref = db.collection('users').doc(id);
  const snap = await ref.get();
  if (!snap.exists) throw new NotFoundError('User not found');

  await ref.update({ ...data, updatedAt: new Date().toISOString() });
  cache.invalidatePrefix(`auth:user:${id}`);
  const updated = await ref.get();

  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'USER_UPDATED',
    entityType: 'users',
    entityId: id,
    details: data,
  });

  return sanitizeUser({ id: updated.id, ...updated.data() });
}

async function listRoles() {
  const db = getDb();
  const snap = await db.collection('roles').get();
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

async function updateRolePermissions(roleName, permissions, actor) {
  const db = getDb();
  const ref = db.collection('roles').doc(roleName);
  const snap = await ref.get();
  if (!snap.exists) throw new NotFoundError('Role not found');
  await ref.update({ permissions, updatedAt: new Date().toISOString() });
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'ROLE_PERMISSIONS_UPDATED',
    entityType: 'roles',
    entityId: roleName,
    details: { permissions },
  });
  return { id: roleName, name: roleName, permissions };
}

async function listAuditLogs(limit = 50) {
  const db = getDb();
  const snap = await db.collection('audit_logs').get();
  return snap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, limit);
}

async function listNotifications(userId) {
  const db = getDb();
  const snap = await db.collection('notifications').where('userId', '==', userId).get();
  return snap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
}

async function markNotificationRead(id, userId) {
  const db = getDb();
  const ref = db.collection('notifications').doc(id);
  const snap = await ref.get();
  if (!snap.exists) throw new NotFoundError('Notification not found');
  if (snap.data().userId !== userId) throw new NotFoundError('Notification not found');
  await ref.update({ isRead: true });
  return { id, isRead: true };
}

module.exports = {
  listUsers,
  createEmployee,
  updateUser,
  listRoles,
  updateRolePermissions,
  listAuditLogs,
  listNotifications,
  markNotificationRead,
};
