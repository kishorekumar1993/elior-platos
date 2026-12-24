const express = require('express');
const orderCtrl = require('../controllers/orderController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { addCartItemSchema, updateCartItemSchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', requireRoles('EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'), orderCtrl.getCart);
router.post('/items', requireRoles('EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'), validate(addCartItemSchema), orderCtrl.addCartItem);
router.patch('/items/:itemId', requireRoles('EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'), validate(updateCartItemSchema), orderCtrl.updateCartItem);
router.delete('/', requireRoles('EMPLOYEE', 'ADMIN', 'SUPER_ADMIN'), orderCtrl.clearCart);

module.exports = router;
