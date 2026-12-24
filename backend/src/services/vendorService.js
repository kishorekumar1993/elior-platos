const bcrypt = require('bcryptjs');
const { v4: uuidv4 } = require('uuid');
const BaseRepository = require('../repositories/baseRepository');
const auditRepo = require('../repositories/auditRepository');
const { getDb } = require('../repositories/firestoreClient');
const { syncFirebaseAuthUser } = require('../config/firebase');
const cache = require('../utils/cache');
const { NotFoundError, ConflictError } = require('../utils/errors');

const vendorRepo = new BaseRepository('vendors');
const cafeteriaRepo = new BaseRepository('cafeterias');

async function listVendors({ cafeteriaId } = {}) {
  const filters = cafeteriaId ? [['cafeteriaId', '==', cafeteriaId]] : [];
  return vendorRepo.findAll(filters);
}

async function getVendorById(id) {
  const vendor = await vendorRepo.findById(id);
  if (!vendor) throw new NotFoundError('Vendor not found');
  return vendor;
}

async function createVendor(data, actor) {
  const db = getDb();
  const normalizedEmail = data.email.trim().toLowerCase();

  const existingEmail = await db.collection('users').where('email', '==', normalizedEmail).limit(1).get();
  if (!existingEmail.empty) {
    throw new ConflictError('A user with this email already exists');
  }

  const cafeteria = await cafeteriaRepo.findById(data.cafeteriaId);
  if (!cafeteria) {
    throw new NotFoundError('Assigned cafeteria does not exist');
  }

  const vendorId = data.id || `VEN-${uuidv4().slice(0, 6).toUpperCase()}`;
  const userId = `USR-VEN-${uuidv4().slice(0, 6).toUpperCase()}`;
  const now = new Date().toISOString();

  const vendor = await vendorRepo.create(vendorId, {
    name: data.name,
    businessName: data.businessName,
    email: normalizedEmail,
    phone: data.phone,
    cafeteriaId: data.cafeteriaId,
    approvalStatus: data.approvalStatus || 'APPROVED',
    status: data.status || 'ACTIVE',
    userId,
  });

  await db.collection('users').doc(userId).set({
    id: userId,
    name: data.name,
    email: normalizedEmail,
    employeeId: vendorId,
    passwordHash: bcrypt.hashSync(data.password || 'Vendor@123', 10),
    role: 'VENDOR',
    vendorId,
    cafeteriaId: data.cafeteriaId,
    officeLocation: cafeteria.officeLocation,
    phone: data.phone,
    status: vendor.status,
    fcmTokens: [],
    createdAt: now,
    updatedAt: now,
  });

  await syncFirebaseAuthUser({
    uid: userId,
    email: normalizedEmail,
    password: data.password || 'Vendor@123',
    displayName: data.name,
    disabled: vendor.status !== 'ACTIVE',
    customClaims: { role: 'VENDOR', vendorId, cafeteriaId: data.cafeteriaId },
  });

  // Ensure cafeteria references vendor
  const vendorIds = Array.isArray(cafeteria.vendorIds) ? cafeteria.vendorIds : [];
  if (!vendorIds.includes(vendorId)) {
    await cafeteriaRepo.update(cafeteria.id, { vendorIds: [...vendorIds, vendorId] });
  }

  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'VENDOR_CREATED',
    entityType: 'vendors',
    entityId: vendorId,
    details: { name: vendor.name, cafeteriaId: vendor.cafeteriaId },
  });

  return vendor;
}

async function updateVendor(id, data, actor) {
  const existing = await getVendorById(id);
  const { password, ...updatePayload } = data;
  const updated = await vendorRepo.update(id, updatePayload);
  cache.invalidatePrefix(`auth:vendor:${id}`);
  if (existing.userId) cache.invalidatePrefix(`auth:user:${existing.userId}`);

  if (existing.userId && (data.status || data.cafeteriaId || data.name)) {
    const db = getDb();
    const userRef = db.collection('users').doc(existing.userId);
    const uDoc = await userRef.get();
    if (uDoc.exists) {
      await userRef.update({
        ...(data.name ? { name: data.name } : {}),
        ...(data.status ? { status: data.status } : {}),
        ...(data.cafeteriaId ? { cafeteriaId: data.cafeteriaId } : {}),
        updatedAt: new Date().toISOString(),
      });
    }
  }

  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'VENDOR_UPDATED',
    entityType: 'vendors',
    entityId: id,
    details: updatePayload,
  });
  return updated;
}

async function setVendorApproval(id, approvalStatus, actor) {
  const status = approvalStatus === 'APPROVED' ? 'ACTIVE' : 'INACTIVE';
  return updateVendor(id, { approvalStatus, status }, actor);
}

module.exports = {
  listVendors,
  getVendorById,
  createVendor,
  updateVendor,
  setVendorApproval,
};
