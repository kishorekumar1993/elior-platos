const bcrypt = require('bcryptjs');
const { getDb } = require('../repositories/firestoreClient');
const { DEFAULT_ROLE_PERMISSIONS } = require('../middleware/rbac');
const { syncFirebaseAuthUser } = require('../config/firebase');

async function seedDatabase({ force = false } = {}) {
  const db = getDb();
  const existingUsers = await db.collection('users').limit(1).get();
  if (!force && !existingUsers.empty) {
    return { seeded: false, reason: 'already_populated' };
  }

  const now = new Date().toISOString();
  const adminPass = bcrypt.hashSync('Admin@123', 10);
  const empPass = bcrypt.hashSync('Employee@123', 10);
  const venPass = bcrypt.hashSync('Vendor@123', 10);

  // 1. Roles
  for (const [roleName, permissions] of Object.entries(DEFAULT_ROLE_PERMISSIONS)) {
    await db.collection('roles').doc(roleName).set({
      id: roleName,
      name: roleName,
      permissions,
      createdAt: now,
      updatedAt: now,
    });
  }

  // 2. Cafeterias
  const cafeterias = [
    {
      id: 'CAF001',
      name: 'Tech Park Central Cafeteria',
      officeLocation: 'Bangalore Tech Park - Block A',
      building: 'Block A, Level 2',
      operatingHours: '08:00 - 20:00',
      pickupSlots: ['09:00-09:15', '12:30-12:45', '13:00-13:15', '13:30-13:45', '16:30-16:45'],
      vendorIds: ['VEN001', 'VEN002'],
      isActive: true,
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'CAF002',
      name: 'Innovation Tower Bistro',
      officeLocation: 'Bangalore Tech Park - Block B',
      building: 'Tower B, Ground Floor',
      operatingHours: '08:30 - 19:00',
      pickupSlots: ['09:30-09:45', '12:30-12:45', '13:15-13:30', '16:00-16:15'],
      vendorIds: ['VEN002', 'VEN003'],
      isActive: true,
      createdAt: now,
      updatedAt: now,
    },
  ];
  for (const c of cafeterias) {
    await db.collection('cafeterias').doc(c.id).set(c);
  }

  // 3. Vendors
  const vendors = [
    {
      id: 'VEN001',
      name: 'Spice Route Kitchen',
      businessName: 'Elior Spice Route Foods Pvt Ltd',
      email: 'vendor@elior.com',
      phone: '+91-9880011223',
      cafeteriaId: 'CAF001',
      approvalStatus: 'APPROVED',
      status: 'ACTIVE',
      userId: 'USR-VEN-001',
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'VEN002',
      name: 'Green Bowl & Brews',
      businessName: 'Fresh Brew Catering Co.',
      email: 'vendor2@elior.com',
      phone: '+91-9880044556',
      cafeteriaId: 'CAF001',
      approvalStatus: 'APPROVED',
      status: 'ACTIVE',
      userId: 'USR-VEN-002',
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'VEN003',
      name: 'South Spice Express',
      businessName: 'South Spice Corporate Dining',
      email: 'vendor3@elior.com',
      phone: '+91-9880077889',
      cafeteriaId: 'CAF002',
      approvalStatus: 'APPROVED',
      status: 'ACTIVE',
      userId: 'USR-VEN-003',
      createdAt: now,
      updatedAt: now,
    },
  ];
  for (const v of vendors) {
    await db.collection('vendors').doc(v.id).set(v);
  }

  // 4. Users (Super Admin, Admin, Vendor, Employees)
  const users = [
    {
      id: 'USR-SADMIN-001',
      name: 'Priya Menon',
      email: 'superadmin@elior.com',
      employeeId: 'ELR-SA-01',
      passwordHash: adminPass,
      role: 'SUPER_ADMIN',
      department: 'Executive Operations',
      officeLocation: 'Bangalore HQ',
      cafeteriaId: 'CAF001',
      phone: '+91-9900011111',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-ADMIN-001',
      name: 'Vikram Nair',
      email: 'admin@elior.com',
      employeeId: 'ELR-AD-01',
      passwordHash: adminPass,
      role: 'ADMIN',
      department: 'Cafeteria Operations',
      officeLocation: 'Bangalore Tech Park - Block A',
      cafeteriaId: 'CAF001',
      phone: '+91-9900022222',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-VEN-001',
      name: 'Ramesh Shetty',
      email: 'vendor@elior.com',
      employeeId: 'VEN-001',
      passwordHash: venPass,
      role: 'VENDOR',
      vendorId: 'VEN001',
      cafeteriaId: 'CAF001',
      officeLocation: 'Bangalore Tech Park - Block A',
      phone: '+91-9880011223',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-VEN-002',
      name: 'Sneha Kulkarni',
      email: 'vendor2@elior.com',
      employeeId: 'VEN-002',
      passwordHash: venPass,
      role: 'VENDOR',
      vendorId: 'VEN002',
      cafeteriaId: 'CAF001',
      officeLocation: 'Bangalore Tech Park - Block A',
      phone: '+91-9880044556',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-VEN-003',
      name: 'Karthik Rao',
      email: 'vendor3@elior.com',
      employeeId: 'VEN-003',
      passwordHash: venPass,
      role: 'VENDOR',
      vendorId: 'VEN003',
      cafeteriaId: 'CAF002',
      officeLocation: 'Bangalore Tech Park - Block B',
      phone: '+91-9880077889',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-EMP-001',
      name: 'Aarav Sharma',
      email: 'employee@elior.com',
      employeeId: 'EMP1001',
      passwordHash: empPass,
      role: 'EMPLOYEE',
      department: 'Product Engineering',
      officeLocation: 'Bangalore Tech Park - Block A',
      cafeteriaId: 'CAF001',
      phone: '+91-9845012345',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-EMP-002',
      name: 'Meera Iyer',
      email: 'meera@elior.com',
      employeeId: 'EMP1002',
      passwordHash: empPass,
      role: 'EMPLOYEE',
      department: 'Finance',
      officeLocation: 'Bangalore Tech Park - Block B',
      cafeteriaId: 'CAF002',
      phone: '+91-9845098765',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'USR-EMP-003',
      name: 'Rahul Verma',
      email: 'rahul@elior.com',
      employeeId: 'EMP1003',
      passwordHash: empPass,
      role: 'EMPLOYEE',
      department: 'Cloud Operations',
      officeLocation: 'Bangalore Tech Park - Block A',
      cafeteriaId: 'CAF001',
      phone: '+91-9845055566',
      status: 'ACTIVE',
      fcmTokens: [],
      createdAt: now,
      updatedAt: now,
    },
  ];
  for (const u of users) {
    await db.collection('users').doc(u.id).set(u);
    const rawPassword =
      u.role === 'VENDOR' ? 'Vendor@123' : u.role === 'EMPLOYEE' ? 'Employee@123' : 'Admin@123';
    await syncFirebaseAuthUser({
      uid: u.id,
      email: u.email,
      password: rawPassword,
      displayName: u.name,
      disabled: u.status !== 'ACTIVE',
      customClaims: {
        role: u.role,
        vendorId: u.vendorId || null,
        cafeteriaId: u.cafeteriaId || null,
      },
    });
  }

  // 5. Food Categories
  const categories = [
    { id: 'CAT-BF', name: 'Breakfast', description: 'Fresh morning meals & tiffins', displayOrder: 1, isActive: true },
    { id: 'CAT-LN', name: 'Lunch', description: 'Wholesome corporate thalis & bowls', displayOrder: 2, isActive: true },
    { id: 'CAT-SN', name: 'Snacks', description: 'Quick bites & evening chaats', displayOrder: 3, isActive: true },
    { id: 'CAT-BV', name: 'Beverages', description: 'Artisanal filter coffee, teas & juices', displayOrder: 4, isActive: true },
  ];
  for (const cat of categories) {
    await db.collection('food_categories').doc(cat.id).set({ ...cat, createdAt: now, updatedAt: now });
  }

  // 6. Food Items + Inventory (Complete details, images, ingredients, calories, allergens & customizations)
  const foodItems = [
    {
      id: 'FOOD001',
      name: 'Executive Paneer Tikka Bowl',
      description: 'Char-grilled cottage cheese served over saffron jeera rice with mint chutney, pickled onions, and roasted bell peppers.',
      ingredients: ['Paneer', 'Basmati Rice', 'Bell Peppers', 'Hung Curd', 'Mint Chutney', 'Indian Spices'],
      calories: 540,
      allergens: ['Dairy'],
      price: 160,
      categoryId: 'CAT-LN',
      vendorId: 'VEN001',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=600',
      isVeg: true,
      prepTimeMinutes: 12,
      stock: 40,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: true,
      isPopular: true,
      customizations: [
        {
          name: 'Spice Level',
          options: [
            { label: 'Mild', extraPrice: 0 },
            { label: 'Medium', extraPrice: 0 },
            { label: 'Spicy', extraPrice: 0 },
          ],
        },
        {
          name: 'Add-ons',
          options: [
            { label: 'Extra Paneer', extraPrice: 40 },
            { label: 'Butter Naan', extraPrice: 30 },
          ],
        },
      ],
    },
    {
      id: 'FOOD002',
      name: 'Masala Dosa & Filter Coffee Combo',
      description: 'Crispy fermented South Indian crepe stuffed with spiced potato masala, fresh coconut chutney, hot sambar, and filter coffee.',
      ingredients: ['Rice Batter', 'Urad Dal', 'Potato', 'Mustard Seeds', 'Curry Leaves', 'Coconut', 'Filter Coffee'],
      calories: 480,
      allergens: ['Dairy'],
      price: 95,
      categoryId: 'CAT-BF',
      vendorId: 'VEN001',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1630383249896-424e482df921?w=600',
      isVeg: true,
      prepTimeMinutes: 10,
      stock: 50,
      lowStockThreshold: 8,
      isAvailable: true,
      isFeatured: true,
      isPopular: true,
      customizations: [
        {
          name: 'Style',
          options: [
            { label: 'Classic', extraPrice: 0 },
            { label: 'Ghee Roast', extraPrice: 20 },
          ],
        },
      ],
    },
    {
      id: 'FOOD003',
      name: 'Grilled Herb Chicken Salad',
      description: 'Lean herb-marinated chicken breast with tricolor quinoa, avocado slices, cherry tomatoes, and citrus vinaigrette.',
      ingredients: ['Chicken Breast', 'Quinoa', 'Avocado', 'Romaine Lettuce', 'Cherry Tomato', 'Extra Virgin Olive Oil'],
      calories: 410,
      allergens: [],
      price: 190,
      categoryId: 'CAT-LN',
      vendorId: 'VEN002',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600',
      isVeg: false,
      prepTimeMinutes: 14,
      stock: 30,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: false,
      isPopular: true,
      customizations: [
        {
          name: 'Dressing',
          options: [
            { label: 'Lemon Herb', extraPrice: 0 },
            { label: 'Balsamic Vinaigrette', extraPrice: 0 },
          ],
        },
        {
          name: 'Protein Boost',
          options: [
            { label: 'Standard', extraPrice: 0 },
            { label: 'Extra Grilled Chicken', extraPrice: 55 },
          ],
        },
      ],
    },
    {
      id: 'FOOD004',
      name: 'Poha & Masala Chai Breakfast',
      description: 'Light flattened rice tempered with roasted peanuts, turmeric, curry leaves, fresh coriander, and hot ginger masala chai.',
      ingredients: ['Flattened Rice', 'Roasted Peanuts', 'Onion', 'Turmeric', 'Lemon', 'Assam Tea', 'Ginger'],
      calories: 320,
      allergens: ['Peanuts', 'Dairy'],
      price: 65,
      categoryId: 'CAT-BF',
      vendorId: 'VEN001',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1606491956689-2ea866880c84?w=600',
      isVeg: true,
      prepTimeMinutes: 6,
      stock: 45,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: false,
      isPopular: false,
      customizations: [
        {
          name: 'Chai Sugar',
          options: [
            { label: 'Regular', extraPrice: 0 },
            { label: 'Less Sugar', extraPrice: 0 },
            { label: 'No Sugar', extraPrice: 0 },
          ],
        },
      ],
    },
    {
      id: 'FOOD005',
      name: 'Crispy Paneer Kathi Roll',
      description: 'Flaky whole-wheat paratha wrapped around spiced tandoori paneer cubes, pickled red onions, and mint yogurt sauce.',
      ingredients: ['Whole Wheat Flour', 'Paneer', 'Red Onion', 'Mint Chutney', 'Chaat Masala'],
      calories: 430,
      allergens: ['Gluten', 'Dairy'],
      price: 110,
      categoryId: 'CAT-SN',
      vendorId: 'VEN001',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=600',
      isVeg: true,
      prepTimeMinutes: 8,
      stock: 35,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: true,
      isPopular: true,
      customizations: [
        {
          name: 'Add-ons',
          options: [
            { label: 'Regular', extraPrice: 0 },
            { label: 'Extra Cheese', extraPrice: 25 },
          ],
        },
      ],
    },
    {
      id: 'FOOD006',
      name: 'Iced Cold Brew & Almond Croissant',
      description: '18-hour slow-steeped Arabica cold brew paired with a freshly baked flaky butter almond croissant.',
      ingredients: ['Single-Origin Arabica Coffee', 'Filtered Water', 'Butter Pastry', 'Toasted Almonds'],
      calories: 390,
      allergens: ['Gluten', 'Dairy', 'Tree Nuts'],
      price: 140,
      categoryId: 'CAT-BV',
      vendorId: 'VEN002',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=600',
      isVeg: true,
      prepTimeMinutes: 5,
      stock: 25,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: true,
      isPopular: true,
      customizations: [
        {
          name: 'Milk Choice',
          options: [
            { label: 'Black', extraPrice: 0 },
            { label: 'Oat Milk', extraPrice: 20 },
          ],
        },
      ],
    },
    {
      id: 'FOOD007',
      name: 'Fresh Watermelon Mint Cooler',
      description: 'Chilled cold-pressed watermelon juice infused with fresh garden mint and a splash of zesty lime.',
      ingredients: ['Fresh Watermelon', 'Garden Mint', 'Lime Juice', 'Black Salt'],
      calories: 120,
      allergens: [],
      price: 60,
      categoryId: 'CAT-BV',
      vendorId: 'VEN002',
      cafeteriaId: 'CAF002',
      imageUrl: 'https://images.unsplash.com/photo-1546173159-315724a31696?w=600',
      isVeg: true,
      prepTimeMinutes: 4,
      stock: 60,
      lowStockThreshold: 10,
      isAvailable: true,
      isFeatured: false,
      isPopular: true,
      customizations: [
        {
          name: 'Ice Level',
          options: [
            { label: 'Normal Ice', extraPrice: 0 },
            { label: 'No Ice', extraPrice: 0 },
          ],
        },
      ],
    },
    {
      id: 'FOOD008',
      name: 'Baked Spinach & Corn Sandwich',
      description: 'Multigrain grilled sandwich filled with creamy baby spinach, sweet golden corn, black pepper, and aged cheddar.',
      ingredients: ['Multigrain Bread', 'Baby Spinach', 'Sweet Corn', 'Cheddar Cheese', 'Garlic Butter'],
      calories: 360,
      allergens: ['Gluten', 'Dairy'],
      price: 90,
      categoryId: 'CAT-SN',
      vendorId: 'VEN002',
      cafeteriaId: 'CAF002',
      imageUrl: 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=600',
      isVeg: true,
      prepTimeMinutes: 7,
      stock: 4,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: false,
      isPopular: false,
      customizations: [
        {
          name: 'Toast',
          options: [
            { label: 'Crispy Grilled', extraPrice: 0 },
            { label: 'Light Toast', extraPrice: 0 },
          ],
        },
      ],
    },
    {
      id: 'FOOD009',
      name: 'Hyderabadi Chicken Dum Biryani',
      description: 'Aromatic long-grain basmati rice slow-cooked with spiced chicken, caramelized onions, saffron, and raita.',
      ingredients: ['Basmati Rice', 'Chicken', 'Saffron', 'Fried Onions', 'Mint', 'Yogurt Raita'],
      calories: 640,
      allergens: ['Dairy'],
      price: 210,
      categoryId: 'CAT-LN',
      vendorId: 'VEN003',
      cafeteriaId: 'CAF002',
      imageUrl: 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=600',
      isVeg: false,
      prepTimeMinutes: 15,
      stock: 35,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: true,
      isPopular: true,
      customizations: [
        {
          name: 'Accompaniment',
          options: [
            { label: 'Mirchi Ka Salan & Raita', extraPrice: 0 },
            { label: 'Extra Boiled Egg', extraPrice: 20 },
          ],
        },
      ],
    },
    {
      id: 'FOOD010',
      name: 'Idli Vada Sambar Platter',
      description: 'Steamed fluffy rice cakes and crispy medu vada served with piping hot drumstick sambar and two chutneys.',
      ingredients: ['Steamed Rice', 'Urad Dal', 'Toor Dal', 'Drumstick', 'Coconut'],
      calories: 350,
      allergens: [],
      price: 75,
      categoryId: 'CAT-BF',
      vendorId: 'VEN003',
      cafeteriaId: 'CAF002',
      imageUrl: 'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?w=600',
      isVeg: true,
      prepTimeMinutes: 8,
      stock: 45,
      lowStockThreshold: 8,
      isAvailable: true,
      isFeatured: true,
      isPopular: true,
      customizations: [],
    },
    {
      id: 'FOOD011',
      name: 'Samosa Chaat & Tamarind Chutney',
      description: 'Golden flaky Punjabi samosas crushed and topped with spiced chickpeas, curd, sev, and tangy tamarind glaze.',
      ingredients: ['Potato', 'Green Peas', 'Chickpeas', 'Yogurt', 'Tamarind', 'Sev'],
      calories: 380,
      allergens: ['Gluten', 'Dairy'],
      price: 70,
      categoryId: 'CAT-SN',
      vendorId: 'VEN001',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=600',
      isVeg: true,
      prepTimeMinutes: 6,
      stock: 40,
      lowStockThreshold: 6,
      isAvailable: true,
      isFeatured: false,
      isPopular: true,
      customizations: [],
    },
    {
      id: 'FOOD012',
      name: 'Classic Belgian Chocolate Shake',
      description: 'Thick chilled dark chocolate milkshake blended with Belgian cocoa and topped with whipped cream.',
      ingredients: ['Chilled Milk', 'Belgian Cocoa', 'Dark Chocolate', 'Vanilla Ice Cream'],
      calories: 310,
      allergens: ['Dairy'],
      price: 115,
      categoryId: 'CAT-BV',
      vendorId: 'VEN002',
      cafeteriaId: 'CAF001',
      imageUrl: 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=600',
      isVeg: true,
      prepTimeMinutes: 5,
      stock: 30,
      lowStockThreshold: 5,
      isAvailable: true,
      isFeatured: false,
      isPopular: true,
      customizations: [],
    },
  ];

  for (const item of foodItems) {
    await db.collection('food_items').doc(item.id).set({ ...item, createdAt: now, updatedAt: now });
    await db.collection('inventory').doc(item.id).set({
      id: item.id,
      foodItemId: item.id,
      foodName: item.name,
      vendorId: item.vendorId,
      cafeteriaId: item.cafeteriaId,
      stock: item.stock,
      lowStockThreshold: item.lowStockThreshold,
      isLowStock: item.stock <= item.lowStockThreshold,
      history: [{ delta: item.stock, newStock: item.stock, reason: 'Initial seed stock', actorId: 'SYSTEM', timestamp: now }],
      updatedAt: now,
    });
  }

  // 7. Sample Historical Completed Order + Payment for dashboard KPIs
  const sampleOrder = {
    id: 'PLT10001',
    orderNumber: 'PLT10001',
    idempotencyKey: 'SEED-PLT10001',
    userId: 'USR-EMP-001',
    employeeId: 'EMP1001',
    employeeName: 'Aarav Sharma',
    department: 'Product Engineering',
    cafeteriaId: 'CAF001',
    cafeteriaName: 'Tech Park Central Cafeteria',
    vendorId: 'VEN001',
    vendorName: 'Spice Route Kitchen',
    items: [
      {
        foodItemId: 'FOOD001',
        name: 'Executive Paneer Tikka Bowl',
        quantity: 1,
        unitPrice: 160,
        customizations: [],
        specialInstructions: 'Less spicy',
        lineTotal: 160,
      },
    ],
    subtotal: 160,
    taxAmount: 8,
    totalAmount: 168,
    pickupSlot: '13:00-13:15',
    pickupOtp: '4829',
    pickupVerified: true,
    paymentStatus: 'SUCCESS',
    paymentMode: 'MOCK',
    paymentId: 'PAY-SEED-001',
    status: 'COMPLETED',
    rejectionReason: null,
    statusHistory: [
      { status: 'NEW', actorId: 'USR-EMP-001', timestamp: now, note: 'Order created after payment verification' },
      { status: 'ACCEPTED', actorId: 'USR-VEN-001', timestamp: now, note: 'Vendor accepted order' },
      { status: 'PREPARING', actorId: 'USR-VEN-001', timestamp: now, note: 'Kitchen started preparation' },
      { status: 'READY FOR PICKUP', actorId: 'USR-VEN-001', timestamp: now, note: 'Food ready at counter' },
      { status: 'COMPLETED', actorId: 'USR-VEN-001', timestamp: now, note: 'Handover confirmed' },
    ],
    createdAt: now,
    updatedAt: now,
  };
  await db.collection('orders').doc(sampleOrder.id).set(sampleOrder);
  await db.collection('payments').doc('PAY-SEED-001').set({
    id: 'PAY-SEED-001',
    transactionRef: 'TXN-ELR-10001',
    orderId: 'PLT10001',
    userId: 'USR-EMP-001',
    vendorId: 'VEN001',
    cafeteriaId: 'CAF001',
    amount: 168,
    method: 'MOCK',
    status: 'SUCCESS',
    createdAt: now,
    updatedAt: now,
  });

  await db.collection('meta').doc('order_counter').set({ seq: 10001 });

  return { seeded: true };
}

module.exports = { seedDatabase };
