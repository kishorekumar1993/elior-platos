const express = require('express');
const catalogCtrl = require('../controllers/catalogController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const validate = require('../middleware/validate');
const { createCategorySchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', catalogCtrl.listCategories);
router.post('/', requireRoles('ADMIN', 'SUPER_ADMIN'), validate(createCategorySchema), catalogCtrl.createCategory);
router.patch('/:id', requireRoles('ADMIN', 'SUPER_ADMIN'), catalogCtrl.updateCategory);

module.exports = router;
