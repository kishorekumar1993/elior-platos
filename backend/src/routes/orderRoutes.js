const express = require('express');
const orderCtrl = require('../controllers/orderController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { createOrderSchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', orderCtrl.listOrders);
router.get('/:id', orderCtrl.getOrder);
router.post('/', requireRoles('EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'), validate(createOrderSchema), orderCtrl.createOrder);
router.post('/:id/cancel', requireRoles('EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'), orderCtrl.cancelOrder);

module.exports = router;
