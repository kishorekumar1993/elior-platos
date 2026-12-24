const { z } = require('zod');

const loginSchema = z.object({
  identifier: z.string().min(2, 'Email or Employee ID is required'),
  password: z.string().min(4, 'Password is required'),
  portal: z.enum(['EMPLOYEE', 'VENDOR', 'ADMIN']).optional(),
});

const forgotPasswordSchema = z.object({
  identifier: z.string().min(2, 'Email or Employee ID is required'),
});

const fcmTokenSchema = z.object({
  token: z.string().min(10, 'Valid FCM token is required'),
});

const createCafeteriaSchema = z.object({
  id: z.string().min(2).optional(),
  name: z.string().min(2),
  officeLocation: z.string().min(2),
  building: z.string().optional().default('Main Tower'),
  operatingHours: z.string().optional().default('08:00 - 20:00'),
  pickupSlots: z.array(z.string()).optional().default([
    '09:00-09:15',
    '12:30-12:45',
    '13:00-13:15',
    '13:30-13:45',
    '16:30-16:45',
  ]),
  vendorIds: z.array(z.string()).optional().default([]),
  isActive: z.boolean().optional().default(true),
});

const updateCafeteriaSchema = createCafeteriaSchema.partial();

const createVendorSchema = z.object({
  id: z.string().min(2).optional(),
  name: z.string().min(2),
  businessName: z.string().min(2),
  email: z.string().email(),
  phone: z.string().min(6),
  password: z.string().min(6).optional().default('Vendor@123'),
  cafeteriaId: z.string().min(2),
  approvalStatus: z.enum(['PENDING', 'APPROVED', 'REJECTED']).optional().default('APPROVED'),
  status: z.enum(['ACTIVE', 'INACTIVE']).optional().default('ACTIVE'),
});

const updateVendorSchema = createVendorSchema.partial();

const createCategorySchema = z.object({
  id: z.string().min(2).optional(),
  name: z.string().min(2),
  description: z.string().optional().default(''),
  displayOrder: z.number().int().min(0).optional().default(1),
  isActive: z.boolean().optional().default(true),
});

const createFoodItemSchema = z.object({
  id: z.string().min(2).optional(),
  name: z.string().min(2),
  description: z.string().optional().default(''),
  ingredients: z.array(z.string()).optional().default([]),
  price: z.number().positive(),
  categoryId: z.string().min(2),
  vendorId: z.string().min(2).optional(),
  cafeteriaId: z.string().min(2).optional(),
  imageUrl: z.string().optional().default(''),
  isVeg: z.boolean().default(true),
  prepTimeMinutes: z.number().int().min(1).max(120).default(15),
  stock: z.number().int().min(0).default(25),
  lowStockThreshold: z.number().int().min(0).default(5),
  isAvailable: z.boolean().optional().default(true),
  isFeatured: z.boolean().optional().default(false),
  isPopular: z.boolean().optional().default(false),
  customizations: z
    .array(
      z.object({
        name: z.string(),
        options: z.array(z.object({ label: z.string(), extraPrice: z.number().min(0).default(0) })),
      })
    )
    .optional()
    .default([]),
});

const updateFoodItemSchema = createFoodItemSchema.partial();

const addCartItemSchema = z.object({
  foodItemId: z.string().min(2),
  quantity: z.number().int().min(1).max(50).default(1),
  customizations: z.array(z.object({ name: z.string(), option: z.string(), extraPrice: z.number().min(0).default(0) })).optional().default([]),
  specialInstructions: z.string().max(300).optional().default(''),
});

const updateCartItemSchema = z.object({
  quantity: z.number().int().min(0).max(50),
});

const createOrderSchema = z.object({
  cafeteriaId: z.string().min(2),
  items: z
    .array(
      z.object({
        foodItemId: z.string().min(2),
        quantity: z.number().int().min(1).max(50),
        customizations: z
          .array(z.object({ name: z.string(), option: z.string(), extraPrice: z.number().min(0).default(0) }))
          .optional()
          .default([]),
        specialInstructions: z.string().max(300).optional().default(''),
      })
    )
    .min(1, 'Order must contain at least one item')
    .optional(),
  useCart: z.boolean().optional().default(false),
  pickupSlot: z.string().min(3).default('13:00-13:15'),
  paymentMode: z.enum(['MOCK', 'UPI', 'CARD', 'NETBANKING', 'WALLET']).default('MOCK'),
  simulateOutcome: z.enum(['SUCCESS', 'FAILURE', 'PENDING']).optional().default('SUCCESS'),
  idempotencyKey: z.string().min(4).max(120).optional(),
  specialInstructions: z.string().max(300).optional().default(''),
});

const rejectOrderSchema = z.object({
  reason: z.string().min(3, 'Rejection reason is mandatory').max(300),
});

const updateVendorOrderStatusSchema = z.object({
  status: z.enum(['PREPARING', 'READY FOR PICKUP', 'COMPLETED']),
  pickupOtp: z.string().optional(),
});

const adjustInventorySchema = z.object({
  delta: z.number().int().refine((n) => n !== 0, 'Delta cannot be 0'),
  reason: z.string().min(2).max(200).default('Manual stock adjustment'),
});

const simulatePaymentSchema = z.object({
  orderId: z.string().min(2),
  outcome: z.enum(['SUCCESS', 'FAILURE', 'PENDING']),
  method: z.enum(['MOCK', 'UPI', 'CARD', 'NETBANKING', 'WALLET']).optional().default('MOCK'),
  idempotencyKey: z.string().min(4).optional(),
});

const createEmployeeSchema = z.object({
  name: z.string().min(2),
  email: z.string().email(),
  employeeId: z.string().min(2),
  password: z.string().min(6).optional().default('Employee@123'),
  department: z.string().min(2).default('Engineering'),
  officeLocation: z.string().min(2).default('Bangalore Tech Park'),
  cafeteriaId: z.string().min(2).default('CAF001'),
  phone: z.string().optional().default('+91-9876543210'),
  status: z.enum(['ACTIVE', 'INACTIVE']).optional().default('ACTIVE'),
});

const updateUserSchema = z.object({
  name: z.string().min(2).optional(),
  department: z.string().min(2).optional(),
  officeLocation: z.string().min(2).optional(),
  cafeteriaId: z.string().min(2).optional(),
  phone: z.string().optional(),
  status: z.enum(['ACTIVE', 'INACTIVE']).optional(),
  role: z.enum(['SUPER_ADMIN', 'ADMIN', 'VENDOR', 'EMPLOYEE']).optional(),
});

const updateRolePermissionsSchema = z.object({
  permissions: z.array(z.string().min(2)),
});

module.exports = {
  loginSchema,
  forgotPasswordSchema,
  fcmTokenSchema,
  createCafeteriaSchema,
  updateCafeteriaSchema,
  createVendorSchema,
  updateVendorSchema,
  createCategorySchema,
  createFoodItemSchema,
  updateFoodItemSchema,
  addCartItemSchema,
  updateCartItemSchema,
  createOrderSchema,
  rejectOrderSchema,
  updateVendorOrderStatusSchema,
  adjustInventorySchema,
  simulatePaymentSchema,
  createEmployeeSchema,
  updateUserSchema,
  updateRolePermissionsSchema,
};
