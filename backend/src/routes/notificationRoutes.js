const express = require('express');
const adminCtrl = require('../controllers/adminController');
const { authenticate } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.get('/', adminCtrl.listNotifications);
router.patch('/:id/read', adminCtrl.markNotificationRead);

module.exports = router;
