const { ForbiddenError, UnauthorizedError } = require('../utils/errors');
const { getDb } = require('../repositories/firestoreClient');

const DEFAULT_ROLE_PERMISSIONS = {
  SUPER_ADMIN: ['*'],
  ADMIN: [
    'employees:manage',
    'vendors:manage',
    'cafeterias:manage',
    'categories:manage',
    'food:manage',
    'orders:read_all',
    'orders:manage',
    'payments:read',
    'reports:read',
    'audit:read',
    'notifications:send',
  ],
  VENDOR: [
    'vendor:dashboard',
    'orders:vendor_read',
    'orders:vendor_manage',
    'food:vendor_manage',
    'inventory:vendor_manage',
    'reports:vendor_read',
  ],
  EMPLOYEE: [
    'menu:read',
    'cart:manage',
    'orders:create',
    'orders:own_read',
    'orders:own_cancel',
    'payments:own_simulate',
    'profile:own_manage',
  ],
};

function requireRoles(...allowedRoles) {
  return (req, _res, next) => {
    if (!req.user) {
      return next(new UnauthorizedError('Authentication required'));
    }
    if (req.user.role === 'SUPER_ADMIN' || allowedRoles.includes(req.user.role)) {
      return next();
    }
    return next(new ForbiddenError(`Access denied for role ${req.user.role}`));
  };
}

function requirePermissions(...requiredPermissions) {
  return async (req, _res, next) => {
    try {
      if (!req.user) {
        return next(new UnauthorizedError('Authentication required'));
      }
      if (req.user.role === 'SUPER_ADMIN') {
        return next();
      }
      const db = getDb();
      const roleDoc = await db.collection('roles').doc(req.user.role).get();
      const permissions = roleDoc.exists
        ? roleDoc.data().permissions || []
        : DEFAULT_ROLE_PERMISSIONS[req.user.role] || [];

      if (permissions.includes('*')) {
        return next();
      }
      const hasAll = requiredPermissions.every((p) => permissions.includes(p));
      if (!hasAll) {
        return next(new ForbiddenError(`Missing required permission: ${requiredPermissions.join(', ')}`));
      }
      return next();
    } catch (err) {
      return next(err);
    }
  };
}

module.exports = {
  DEFAULT_ROLE_PERMISSIONS,
  requireRoles,
  requirePermissions,
};
