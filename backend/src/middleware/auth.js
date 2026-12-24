const { initFirebase, isFirebaseActive, admin } = require('../config/firebase');
const { verifyAccessToken } = require('../utils/tokenHelper');
const { UnauthorizedError, ForbiddenError } = require('../utils/errors');
const { getDb } = require('../repositories/firestoreClient');
const cache = require('../utils/cache');

async function resolveUserFromToken(token) {
  initFirebase();
  let decoded = null;

  // 1. Try Firebase ID token when Firebase Admin is active
  if (isFirebaseActive()) {
    try {
      const fbDecoded = await admin.auth().verifyIdToken(token);
      decoded = { uid: fbDecoded.uid, email: fbDecoded.email };
    } catch {
      // Fallback to signed JWT if using local/hybrid auth
    }
  }

  // 2. Verify signed JWT
  if (!decoded) {
    try {
      decoded = verifyAccessToken(token);
    } catch {
      throw new UnauthorizedError('Invalid or expired authentication token');
    }
  }

  const db = getDb();
  const userCacheKey = `auth:user:${decoded.uid}`;
  let user = cache.get(userCacheKey);
  if (!user) {
    const userDoc = await db.collection('users').doc(decoded.uid).get();
    if (!userDoc.exists) {
      throw new UnauthorizedError('User account no longer exists');
    }
    user = { id: userDoc.id, ...userDoc.data() };
    cache.set(userCacheKey, user, 15 * 1000);
  }

  if (user.status !== 'ACTIVE') {
    throw new ForbiddenError('Account is inactive or awaiting approval');
  }

  // If vendor user, validate vendor record is active and approved
  if (user.role === 'VENDOR' && user.vendorId) {
    const vendorCacheKey = `auth:vendor:${user.vendorId}`;
    let vendor = cache.get(vendorCacheKey);
    if (!vendor) {
      const vendorDoc = await db.collection('vendors').doc(user.vendorId).get();
      if (!vendorDoc.exists) {
        throw new ForbiddenError('Vendor profile not found');
      }
      vendor = vendorDoc.data();
      cache.set(vendorCacheKey, vendor, 15 * 1000);
    }
    if (vendor.approvalStatus !== 'APPROVED' || vendor.status !== 'ACTIVE') {
      throw new ForbiddenError('Vendor account is not approved or active');
    }
  }

  return user;
}

async function authenticate(req, _res, next) {
  try {
    const authHeader = req.headers.authorization || '';
    if (!authHeader.startsWith('Bearer ')) {
      throw new UnauthorizedError('Missing Bearer authorization header');
    }
    const token = authHeader.slice(7).trim();
    if (!token) {
      throw new UnauthorizedError('Empty authorization token');
    }
    req.user = await resolveUserFromToken(token);
    next();
  } catch (err) {
    next(err);
  }
}

module.exports = {
  authenticate,
  resolveUserFromToken,
};
