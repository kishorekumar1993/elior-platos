const express = require('express');
const adminCtrl = require('../controllers/adminController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { createEmployeeSchema, updateUserSchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.patch('/profile', adminCtrl.updateProfile);
router.get('/', requireRoles('ADMIN', 'SUPER_ADMIN'), adminCtrl.listUsers);
router.post('/employees', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(createEmployeeSchema), adminCtrl.createEmployee);
router.patch('/:id', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(updateUserSchema), adminCtrl.updateUser);

module.exports = router;
