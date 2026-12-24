const express = require('express');
const catalogCtrl = require('../controllers/catalogController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { createCafeteriaSchema, updateCafeteriaSchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', catalogCtrl.listCafeterias);
router.get('/:id', catalogCtrl.getCafeteria);
router.post('/', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(createCafeteriaSchema), catalogCtrl.createCafeteria);
router.patch('/:id', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(updateCafeteriaSchema), catalogCtrl.updateCafeteria);

module.exports = router;
