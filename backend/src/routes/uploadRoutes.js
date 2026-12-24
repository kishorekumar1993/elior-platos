const express = require('express');
const multer = require('multer');
const { authenticate } = require('../middleware/auth');
const { requireRoles } = require('../middleware/rbac');
const { uploadFoodImage } = require('../config/firebase');
const { BadRequestError } = require('../utils/errors');

const router = express.Router();

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    if (!file.mimetype.startsWith('image/')) {
      return cb(new BadRequestError('Only image files are permitted'));
    }
    cb(null, true);
  },
});

router.post(
  '/food-image',
  authenticate,
  requireRoles('VENDOR', 'ADMIN', 'SUPER_ADMIN'),
  upload.single('image'),
  async (req, res, next) => {
    try {
      if (!req.file) {
        throw new BadRequestError('No image file uploaded');
      }
      const vendorId = req.user.role === 'VENDOR' ? req.user.vendorId : req.body.vendorId || 'admin';
      const uploaded = await uploadFoodImage({
        buffer: req.file.buffer,
        filename: req.file.originalname,
        mimetype: req.file.mimetype,
        vendorId,
      });
      res.status(201).json({
        success: true,
        message: 'Image uploaded successfully',
        data: uploaded,
      });
    } catch (err) {
      next(err);
    }
  }
);

module.exports = router;
