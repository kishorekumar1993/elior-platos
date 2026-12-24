const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const env = require('../config/env');

function signAccessToken(user) {
  return jwt.sign(
    {
      uid: user.id,
      email: user.email,
      role: user.role,
      vendorId: user.vendorId || null,
      cafeteriaId: user.cafeteriaId || null,
      cafeteriaIds: user.cafeteriaIds || [],
    },
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn }
  );
}

function verifyAccessToken(token) {
  return jwt.verify(token, env.jwtSecret);
}

function generatePickupOtp() {
  return String(Math.floor(1000 + Math.random() * 9000));
}

function hashToken(raw) {
  return crypto.createHash('sha256').update(String(raw)).digest('hex');
}

function generateOrderNumber(sequenceNumber) {
  const padded = String(sequenceNumber).padStart(5, '0');
  return `PLT${padded}`;
}

module.exports = {
  signAccessToken,
  verifyAccessToken,
  generatePickupOtp,
  hashToken,
  generateOrderNumber,
};
