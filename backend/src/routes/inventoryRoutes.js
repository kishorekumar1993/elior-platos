const express = require('express');
const orderCtrl = require('../controllers/orderController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { adjustInventorySchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), orderCtrl.listInventory);
router.post('/:foodItemId/adjust', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), validate(adjustInventorySchema), orderCtrl.adjustInventory);

module.exports = router;
