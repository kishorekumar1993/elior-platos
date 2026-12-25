const express = require('express');
const adminCtrl = require('../controllers/adminController');
const catalogCtrl = require('../controllers/catalogController');
const orderCtrl = require('../controllers/orderController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const {
  createEmployeeSchema,
  createVendorSchema,
  createCafeteriaSchema,
  updateRolePermissionsSchema,
} = require('../validators/schemas');

const router = express.Router();

router.use(authenticate, requireRoles('ADMIN', 'SUPER_ADMIN'));

router.get('/employees', (req, res, next) => {
  req.query.role = 'EMPLOYEE';
  return adminCtrl.listUsers(req, res, next);
});
router.post('/employees', validate(createEmployeeSchema), adminCtrl.createEmployee);
router.get('/vendors', catalogCtrl.listVendors);
router.post('/vendors', validate(createVendorSchema), catalogCtrl.createVendor);
router.get('/cafeterias', catalogCtrl.listCafeterias);
router.post('/cafeterias', validate(createCafeteriaSchema), catalogCtrl.createCafeteria);
router.get('/orders', orderCtrl.listOrders);
router.get('/payments', orderCtrl.listPayments);
router.get('/roles', requireRoles('SUPER_ADMIN'), adminCtrl.listRoles);
router.put('/roles/:roleName/permissions', requireRoles('SUPER_ADMIN'), validate(updateRolePermissionsSchema), adminCtrl.updateRolePermissions);
router.get('/audit-logs', requireRoles('SUPER_ADMIN'), adminCtrl.listAuditLogs);
router.get('/events', requireRoles('SUPER_ADMIN'), adminCtrl.listPubSubEvents);

module.exports = router;
