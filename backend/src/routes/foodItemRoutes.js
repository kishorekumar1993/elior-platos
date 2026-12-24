const express = require('express');
const catalogCtrl = require('../controllers/catalogController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { createFoodItemSchema, updateFoodItemSchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', catalogCtrl.listFoodItems);
router.get('/:id', catalogCtrl.getFoodItem);
router.post('/', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), validate(createFoodItemSchema), catalogCtrl.createFoodItem);
router.patch('/:id', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), validate(updateFoodItemSchema), catalogCtrl.updateFoodItem);
router.patch('/:id/availability', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), catalogCtrl.toggleAvailability);
router.delete('/:id', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), catalogCtrl.deleteFoodItem);

module.exports = router;
