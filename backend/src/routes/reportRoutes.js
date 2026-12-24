const express = require('express');
const adminCtrl = require('../controllers/adminController');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');

const router = express.Router();

router.use(authenticate);
router.get('/overview', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), adminCtrl.getReportsOverview);
router.get('/export', requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'), adminCtrl.exportReportsCsv);

module.exports = router;
