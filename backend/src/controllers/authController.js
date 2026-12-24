const authService = require('../services/authService');

const asyncHandler = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

const login = asyncHandler(async (req, res) => {
  const data = await authService.login(req.body);
  res.json({ success: true, message: 'Login successful', data });
});

const forgotPassword = asyncHandler(async (req, res) => {
  const data = await authService.forgotPassword(req.body);
  res.json({ success: true, data });
});

const logout = asyncHandler(async (_req, res) => {
  res.json({ success: true, message: 'Logged out successfully' });
});

const me = asyncHandler(async (req, res) => {
  res.json({ success: true, data: authService.sanitizeUser(req.user) });
});

const registerFcmToken = asyncHandler(async (req, res) => {
  const data = await authService.registerFcmToken(req.user.id, req.body.token);
  res.json({ success: true, data });
});

module.exports = { login, forgotPassword, logout, me, registerFcmToken };
