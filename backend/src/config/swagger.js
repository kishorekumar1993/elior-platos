const openApiSpec = {
  openapi: '3.0.3',
  info: {
    title: 'ELIOR PLATOS API',
    version: '1.0.0',
    description:
      'Centralized REST API for Corporate Cafeteria Food Ordering & Management Platform (Employee App, Vendor App, Admin Dashboard).',
  },
  servers: [
    { url: 'https://elior-platos.onrender.com', description: 'Production Server (Render)' },
    { url: 'http://localhost:4000', description: 'Local Server' },
  ],
  components: {
    securitySchemes: {
      BearerAuth: {
        type: 'http',
        scheme: 'bearer',
        bearerFormat: 'JWT / Firebase ID Token',
      },
    },
  },
  security: [{ BearerAuth: [] }],
  tags: [
    { name: 'Auth', description: 'Authentication & demo accounts' },
    { name: 'Cafeterias', description: 'Cafeteria locations & operating hours' },
    { name: 'Vendors', description: 'Vendor onboarding, approvals & order processing' },
    { name: 'Categories', description: 'Breakfast, Lunch, Snacks, Beverages' },
    { name: 'Food Items', description: 'Menu items, pricing & availability' },
    { name: 'Cart', description: 'Shopping cart with server price/tax calculation' },
    { name: 'Orders', description: 'Order lifecycle, pickup slots & status updates' },
    { name: 'Inventory', description: 'Stock tracking & transactional deductions' },
    { name: 'Payments', description: 'Simulated payments & transaction history' },
    { name: 'Uploads', description: 'Firebase Storage / local food image uploads' },
    { name: 'Notifications', description: 'In-app & FCM notifications' },
    { name: 'Reports', description: 'Sales analytics & CSV export' },
    { name: 'Admin', description: 'Admin governance, users, roles & audit logs' },
  ],
  paths: {
    '/health': {
      get: {
        tags: ['Auth'],
        summary: 'Health check & Firebase status',
        security: [],
        responses: { 200: { description: 'Service healthy' } },
      },
    },
    '/api/auth/login': {
      post: {
        tags: ['Auth'],
        summary: 'Login with email or employee ID and password',
        security: [],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['identifier', 'password'],
                properties: {
                  identifier: { type: 'string', example: 'employee@elior.com' },
                  password: { type: 'string', example: 'Employee@123' },
                  portal: { type: 'string', enum: ['EMPLOYEE', 'VENDOR', 'ADMIN'], example: 'EMPLOYEE' },
                },
              },
            },
          },
        },
        responses: { 200: { description: 'Authenticated session with Bearer token' } },
      },
    },
    '/api/auth/forgot-password': {
      post: {
        tags: ['Auth'],
        summary: 'Trigger password reset workflow',
        security: [],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                properties: { identifier: { type: 'string', example: 'employee@elior.com' } },
              },
            },
          },
        },
        responses: { 200: { description: 'Reset instructions sent' } },
      },
    },
    '/api/auth/me': {
      get: { tags: ['Auth'], summary: 'Get authenticated user profile', responses: { 200: { description: 'Current user' } } },
    },
    '/api/cafeterias': {
      get: { tags: ['Cafeterias'], summary: 'List cafeterias', responses: { 200: { description: 'Cafeteria list' } } },
      post: {
        tags: ['Cafeterias'],
        summary: 'Create cafeteria (Admin)',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['name', 'officeLocation'],
                properties: {
                  name: { type: 'string', example: 'Block C Bistro' },
                  officeLocation: { type: 'string', example: 'Bangalore Tech Park - Block C' },
                  operatingHours: { type: 'string', example: '08:00 - 20:00' },
                },
              },
            },
          },
        },
        responses: { 201: { description: 'Cafeteria created' } },
      },
    },
    '/api/categories': {
      get: { tags: ['Categories'], summary: 'List food categories', responses: { 200: { description: 'Category list' } } },
      post: {
        tags: ['Categories'],
        summary: 'Create category (Admin)',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['name'],
                properties: {
                  name: { type: 'string', example: 'Desserts' },
                  description: { type: 'string', example: 'Sweet treats' },
                },
              },
            },
          },
        },
        responses: { 201: { description: 'Created' } },
      },
    },
    '/api/food-items': {
      get: {
        tags: ['Food Items'],
        summary: 'List food items',
        parameters: [
          { name: 'cafeteriaId', in: 'query', schema: { type: 'string' }, example: 'CAF001' },
          { name: 'categoryId', in: 'query', schema: { type: 'string' } },
          { name: 'search', in: 'query', schema: { type: 'string' } },
        ],
        responses: { 200: { description: 'Food items' } },
      },
      post: {
        tags: ['Food Items'],
        summary: 'Create food item (Vendor/Admin)',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['name', 'price', 'categoryId'],
                properties: {
                  name: { type: 'string', example: 'Paneer Wrap' },
                  description: { type: 'string', example: 'Grilled paneer wrap' },
                  price: { type: 'number', example: 120 },
                  categoryId: { type: 'string', example: 'CAT-SN' },
                  vendorId: { type: 'string', example: 'VEN001' },
                  cafeteriaId: { type: 'string', example: 'CAF001' },
                  isVeg: { type: 'boolean', example: true },
                  stock: { type: 'integer', example: 25 },
                },
              },
            },
          },
        },
        responses: { 201: { description: 'Created' } },
      },
    },
    '/api/cart': {
      get: { tags: ['Cart'], summary: 'Get cart with server totals', responses: { 200: { description: 'Cart' } } },
      delete: { tags: ['Cart'], summary: 'Clear cart', responses: { 200: { description: 'Cleared' } } },
    },
    '/api/cart/items': {
      post: {
        tags: ['Cart'],
        summary: 'Add item to cart',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['foodItemId', 'quantity'],
                properties: {
                  foodItemId: { type: 'string', example: 'FOOD001' },
                  quantity: { type: 'integer', example: 1 },
                },
              },
            },
          },
        },
        responses: { 200: { description: 'Updated cart' } },
      },
    },
    '/api/orders': {
      get: { tags: ['Orders'], summary: 'List orders (scoped by role)', responses: { 200: { description: 'Order list' } } },
      post: {
        tags: ['Orders'],
        summary: 'Place order with backend price & stock validation',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['cafeteriaId', 'items'],
                properties: {
                  cafeteriaId: { type: 'string', example: 'CAF001' },
                  items: {
                    type: 'array',
                    items: {
                      type: 'object',
                      properties: {
                        foodItemId: { type: 'string', example: 'FOOD001' },
                        quantity: { type: 'integer', example: 1 },
                      },
                    },
                  },
                  pickupSlot: { type: 'string', example: '13:00-13:15' },
                  paymentMode: { type: 'string', example: 'MOCK' },
                  simulateOutcome: { type: 'string', enum: ['SUCCESS', 'FAILURE', 'PENDING'], example: 'SUCCESS' },
                },
              },
            },
          },
        },
        responses: { 201: { description: 'Order created' } },
      },
    },
    '/api/orders/{id}/cancel': {
      post: {
        tags: ['Orders'],
        summary: 'Cancel order by employee (if eligible)',
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'string' }, example: 'PLT10002' }],
        responses: { 200: { description: 'Cancelled' } },
      },
    },
    '/api/vendors': {
      get: { tags: ['Vendors'], summary: 'List vendors', responses: { 200: { description: 'Vendor list' } } },
    },
    '/api/vendors/orders': {
      get: { tags: ['Vendors'], summary: 'List vendor live order queue', responses: { 200: { description: 'Vendor orders' } } },
    },
    '/api/vendors/orders/{id}/accept': {
      post: {
        tags: ['Vendors'],
        summary: 'Vendor accepts NEW order',
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'string' } }],
        responses: { 200: { description: 'Accepted' } },
      },
    },
    '/api/vendors/orders/{id}/reject': {
      post: {
        tags: ['Vendors'],
        summary: 'Vendor rejects NEW order with mandatory reason',
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'string' } }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['reason'],
                properties: { reason: { type: 'string', example: 'Item out of stock' } },
              },
            },
          },
        },
        responses: { 200: { description: 'Rejected' } },
      },
    },
    '/api/vendors/orders/{id}/status': {
      patch: {
        tags: ['Vendors'],
        summary: 'Transition order status (PREPARING -> READY FOR PICKUP -> COMPLETED)',
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'string' } }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['status'],
                properties: {
                  status: { type: 'string', enum: ['PREPARING', 'READY FOR PICKUP', 'COMPLETED'] },
                  pickupOtp: { type: 'string', example: '4829' },
                },
              },
            },
          },
        },
        responses: { 200: { description: 'Updated' } },
      },
    },
    '/api/inventory/{foodItemId}/adjust': {
      post: {
        tags: ['Inventory'],
        summary: 'Transactional stock add/reduce with negative-stock protection',
        parameters: [{ name: 'foodItemId', in: 'path', required: true, schema: { type: 'string' }, example: 'FOOD001' }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['delta'],
                properties: {
                  delta: { type: 'integer', example: 10 },
                  reason: { type: 'string', example: 'Morning restock' },
                },
              },
            },
          },
        },
        responses: { 200: { description: 'Updated inventory' } },
      },
    },
    '/api/payments': {
      get: { tags: ['Payments'], summary: 'List payment transactions', responses: { 200: { description: 'Transactions' } } },
    },
    '/api/payments/simulate': {
      post: {
        tags: ['Payments'],
        summary: 'Simulate payment outcome (SUCCESS, FAILURE, PENDING)',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['orderId', 'outcome'],
                properties: {
                  orderId: { type: 'string', example: 'PLT10002' },
                  outcome: { type: 'string', enum: ['SUCCESS', 'FAILURE', 'PENDING'], example: 'SUCCESS' },
                },
              },
            },
          },
        },
        responses: { 200: { description: 'Payment result' } },
      },
    },
    '/api/uploads/food-image': {
      post: {
        tags: ['Uploads'],
        summary: 'Upload food image to Firebase Cloud Storage',
        requestBody: {
          required: true,
          content: {
            'multipart/form-data': {
              schema: {
                type: 'object',
                properties: {
                  image: { type: 'string', format: 'binary' },
                  vendorId: { type: 'string', example: 'VEN001' },
                },
              },
            },
          },
        },
        responses: { 201: { description: 'Uploaded image URL' } },
      },
    },
    '/api/notifications': {
      get: { tags: ['Notifications'], summary: 'List user notifications', responses: { 200: { description: 'Notifications' } } },
    },
    '/api/reports/overview': {
      get: { tags: ['Reports'], summary: 'Sales & order analytics', responses: { 200: { description: 'Analytics summary' } } },
    },
    '/api/reports/export': {
      get: { tags: ['Reports'], summary: 'Export sales report as CSV', responses: { 200: { description: 'CSV file' } } },
    },
    '/api/admin/employees': {
      get: { tags: ['Admin'], summary: 'List all employees (Admin)', responses: { 200: { description: 'Employees' } } },
    },
    '/api/admin/roles': {
      get: { tags: ['Admin'], summary: 'List RBAC roles & permissions', responses: { 200: { description: 'Roles' } } },
    },
    '/api/admin/audit-logs': {
      get: { tags: ['Admin'], summary: 'View platform audit logs', responses: { 200: { description: 'Audit logs' } } },
    },
  },
};

module.exports = openApiSpec;
