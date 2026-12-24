const express = require('express');
const orderCtrl = require('../controllers/orderController');
const { authenticate } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { simulatePaymentSchema } = require('../validators/schemas');

const router = express.Router();

router.use(authenticate);
router.get('/', orderCtrl.listPayments);
router.post('/simulate', validate(simulatePaymentSchema), orderCtrl.simulatePayment);

module.exports = router;
