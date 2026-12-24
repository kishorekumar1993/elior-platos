const bcrypt = require('bcryptjs');
const { getDb } = require('../repositories/firestoreClient');
const { signAccessToken } = require('../utils/tokenHelper');
const { UnauthorizedError, ForbiddenError } = require('../utils/errors');
const auditRepo = require('../repositories/auditRepository');

function sanitizeUser(user) {
  if (!user) return null;
  const { passwordHash, ...safe } = user;
  return safe;
}

async function login({ identifier, password, portal }) {
  const db = getDb();
  const normalized = identifier.trim().toLowerCase();

  const byEmail = await db.collection('users').where('email', '==', normalized).limit(1).get();
  let userDoc = !byEmail.empty ? byEmail.docs[0] : null;

  if (!userDoc) {
    const byEmpId = await db.collection('users').where('employeeId', '==', identifier.trim()).limit(1).get();
    userDoc = !byEmpId.empty ? byEmpId.docs[0] : null;
  }

  if (!userDoc) {
    throw new UnauthorizedError('Invalid credentials');
  }

  const user = { id: userDoc.id, ...userDoc.data() };
  const validPassword = bcrypt.compareSync(password, user.passwordHash || '');
  if (!validPassword) {
    throw new UnauthorizedError('Invalid credentials');
  }

  if (user.status !== 'ACTIVE') {
    throw new ForbiddenError('Your account is currently inactive. Contact Admin.');
  }

  if (portal === 'EMPLOYEE' && !['EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'].includes(user.role)) {
    throw new ForbiddenError('Please use an employee account to sign into the Employee App');
  }
  if (portal === 'VENDOR' && user.role !== 'VENDOR') {
    throw new ForbiddenError('Please use an approved vendor account to sign into the Vendor App');
  }
  if (portal === 'ADMIN' && !['ADMIN', 'SUPER_ADMIN'].includes(user.role)) {
    throw new ForbiddenError('Admin dashboard access requires ADMIN or SUPER_ADMIN role');
  }

  let vendor = null;
  if (user.role === 'VENDOR' && user.vendorId) {
    const vDoc = await db.collection('vendors').doc(user.vendorId).get();
    if (!vDoc.exists) {
      throw new ForbiddenError('Linked vendor profile not found');
    }
    vendor = { id: vDoc.id, ...vDoc.data() };
    if (vendor.approvalStatus !== 'APPROVED' || vendor.status !== 'ACTIVE') {
      throw new ForbiddenError('Vendor account is pending approval or inactive');
    }
  }

  const roleDoc = await db.collection('roles').doc(user.role).get();
  const permissions = roleDoc.exists ? roleDoc.data().permissions || [] : [];

  const token = signAccessToken(user);

  await auditRepo.record({
    actorId: user.id,
    actorName: user.name,
    actorRole: user.role,
    action: 'USER_LOGIN',
    entityType: 'users',
    entityId: user.id,
    details: { portal: portal || 'API' },
  });

  return {
    token,
    user: { ...sanitizeUser(user), permissions },
    vendor,
  };
}

async function forgotPassword({ identifier }) {
  const db = getDb();
  const normalized = identifier.trim().toLowerCase();
  const snap = await db.collection('users').where('email', '==', normalized).limit(1).get();
  // Never reveal whether an account exists unnecessarily
  return {
    submitted: true,
    simulatedResetCode: !snap.empty ? 'ELR-RESET-9042' : undefined,
    message: 'If an active account matches that identifier, password reset instructions have been sent.',
  };
}

async function registerFcmToken(userId, fcmToken) {
  const db = getDb();
  const ref = db.collection('users').doc(userId);
  const snap = await ref.get();
  if (!snap.exists) return null;
  const existing = snap.data().fcmTokens || [];
  if (!existing.includes(fcmToken)) {
    await ref.update({
      fcmTokens: [...existing, fcmToken],
      updatedAt: new Date().toISOString(),
    });
  }
  return { registered: true };
}

module.exports = {
  login,
  forgotPassword,
  registerFcmToken,
  sanitizeUser,
};
