const express = require('express');
const authCtrl = require('../controllers/authController');
const { authenticate } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { authLimiter } = require('../middleware/rateLimiter');
const { loginSchema, forgotPasswordSchema, fcmTokenSchema } = require('../validators/schemas');

const router = express.Router();

router.post('/login', authLimiter, validate(loginSchema), authCtrl.login);
router.post('/forgot-password', authLimiter, validate(forgotPasswordSchema), authCtrl.forgotPassword);
router.post('/logout', authenticate, authCtrl.logout);
router.get('/me', authenticate, authCtrl.me);
router.post('/fcm-token', authenticate, validate(fcmTokenSchema), authCtrl.registerFcmToken);

module.exports = router;
