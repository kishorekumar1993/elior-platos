const express = require('express');
const catalogCtrl = require('../controllers/catalogController');
const orderCtrl = require('../controllers/orderController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const {
  createVendorSchema,
  updateVendorSchema,
  rejectOrderSchema,
  updateVendorOrderStatusSchema,
} = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);

// Vendor operational endpoints
router.get('/orders', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), orderCtrl.listVendorOrders);
router.post('/orders/:id/accept', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), orderCtrl.acceptVendorOrder);
router.post(
  '/orders/:id/reject',
  requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'),
  validate(rejectOrderSchema),
  orderCtrl.rejectVendorOrder
);
router.patch(
  '/orders/:id/status',
  requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'),
  validate(updateVendorOrderStatusSchema),
  orderCtrl.updateVendorOrderStatus
);
router.post('/orders/:id/complete', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), (req, res, next) => {
  req.body = { status: 'COMPLETED', pickupOtp: req.body?.pickupOtp };
  return orderCtrl.updateVendorOrderStatus(req, res, next);
});

// Admin vendor management endpoints
router.get('/', catalogCtrl.listVendors);
router.post('/', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(createVendorSchema), catalogCtrl.createVendor);
router.patch('/:id', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(updateVendorSchema), catalogCtrl.updateVendor);
router.post('/:id/approve', requireRoles('ADMIN', 'SUPER_ADMIN'), catalogCtrl.approveVendor);
router.post('/:id/reject', requireRoles('ADMIN', 'SUPER_ADMIN'), catalogCtrl.rejectVendor);

module.exports = router;
