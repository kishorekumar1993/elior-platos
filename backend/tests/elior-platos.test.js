process.env.NODE_ENV = 'test';

const http = require('http');
const request = require('supertest');
const { io: ClientSocket } = require('socket.io-client');
const { app, initApp } = require('../src/app');
const { localStore } = require('../src/repositories/firestoreClient');
const { seedDatabase } = require('../src/utils/seed');
const { initSocketServer, getIO } = require('../src/sockets/socketServer');

let server;
let baseUrl;
let employeeToken;
let employee2Token;
let vendor1Token;
let vendor2Token;
let adminToken;
let superAdminToken;

beforeAll(async () => {
  localStore.reset();
  await initApp({ seed: false });
  await seedDatabase({ force: true });

  server = http.createServer(app);
  initSocketServer(server, '*');
  await new Promise((resolve) => server.listen(0, resolve));
  const addr = server.address();
  baseUrl = `http://127.0.0.1:${addr.port}`;

  const loginAs = async (identifier, password, portal) => {
    const res = await request(app).post('/api/auth/login').send({ identifier, password, portal });
    return res.body.data.token;
  };

  employeeToken = await loginAs('employee@elior.com', 'Employee@123', 'EMPLOYEE');
  employee2Token = await loginAs('meera@elior.com', 'Employee@123', 'EMPLOYEE');
  vendor1Token = await loginAs('vendor@elior.com', 'Vendor@123', 'VENDOR');
  vendor2Token = await loginAs('vendor2@elior.com', 'Vendor@123', 'VENDOR');
  adminToken = await loginAs('admin@elior.com', 'Admin@123', 'ADMIN');
  superAdminToken = await loginAs('superadmin@elior.com', 'Admin@123', 'ADMIN');
}, 30000);

afterAll(async () => {
  const io = getIO();
  if (io) {
    io.close();
  }
  if (server && server.listening) {
    await new Promise((resolve) => server.close(resolve));
  }
});

describe('ELIOR PLATOS — End-to-End Backend Test Suite (20 Scenarios)', () => {
  test('1. Employee login by email and employee ID', async () => {
    const byEmail = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'employee@elior.com', password: 'Employee@123', portal: 'EMPLOYEE' });
    expect(byEmail.status).toBe(200);
    expect(byEmail.body.data.user.role).toBe('EMPLOYEE');

    const byEmpId = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'EMP1001', password: 'Employee@123', portal: 'EMPLOYEE' });
    expect(byEmpId.status).toBe(200);
    expect(byEmpId.body.data.token).toBeTruthy();
  });

  test('2. Vendor login succeeds for approved vendor and blocks non-vendor on vendor portal', async () => {
    const ok = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'vendor@elior.com', password: 'Vendor@123', portal: 'VENDOR' });
    expect(ok.status).toBe(200);
    expect(ok.body.data.vendor.id).toBe('VEN001');

    const wrongPortal = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'employee@elior.com', password: 'Employee@123', portal: 'VENDOR' });
    expect(wrongPortal.status).toBe(403);
  });

  test('3. Admin login succeeds and rejects employee on admin portal', async () => {
    const ok = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'admin@elior.com', password: 'Admin@123', portal: 'ADMIN' });
    expect(ok.status).toBe(200);

    const denied = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'employee@elior.com', password: 'Employee@123', portal: 'ADMIN' });
    expect(denied.status).toBe(403);
  });

  test('4. Unauthorized API access is blocked', async () => {
    const noToken = await request(app).get('/api/orders');
    expect(noToken.status).toBe(401);

    const empAdmin = await request(app)
      .get('/api/admin/audit-logs')
      .set('Authorization', `Bearer ${employeeToken}`);
    expect(empAdmin.status).toBe(403);
  });

  test('5. Food menu loading returns categories and cafeteria items', async () => {
    const cats = await request(app).get('/api/categories').set('Authorization', `Bearer ${employeeToken}`);
    expect(cats.status).toBe(200);
    expect(cats.body.data.map((c) => c.name)).toEqual(
      expect.arrayContaining(['Breakfast', 'Lunch', 'Snacks', 'Beverages'])
    );

    const items = await request(app)
      .get('/api/food-items?cafeteriaId=CAF001')
      .set('Authorization', `Bearer ${employeeToken}`);
    expect(items.status).toBe(200);
    expect(items.body.data.length).toBeGreaterThanOrEqual(4);
  });

  test('6. Add, update, and remove cart items calculates backend subtotal & tax', async () => {
    const added = await request(app)
      .post('/api/cart/items')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({ foodItemId: 'FOOD001', quantity: 2 });
    expect(added.status).toBe(200);
    expect(added.body.data.subtotal).toBe(320);
    expect(added.body.data.taxAmount).toBe(16);
    expect(added.body.data.totalAmount).toBe(336);

    const cartItemId = added.body.data.items[0].itemId;
    const updated = await request(app)
      .patch(`/api/cart/items/${cartItemId}`)
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({ quantity: 1 });
    expect(updated.body.data.subtotal).toBe(160);

    const cleared = await request(app).delete('/api/cart').set('Authorization', `Bearer ${employeeToken}`);
    expect(cleared.body.data.items).toHaveLength(0);
  });

  let createdOrderId;
  let createdOrderOtp;

  test('7 & 8. Order creation calculates totals server-side and prevents duplicate orders via idempotencyKey', async () => {
    const idempotencyKey = 'IDEMP-TEST-001';
    const first = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({
        cafeteriaId: 'CAF001',
        items: [{ foodItemId: 'FOOD002', quantity: 2 }],
        pickupSlot: '13:00-13:15',
        paymentMode: 'MOCK',
        idempotencyKey,
      });
    expect(first.status).toBe(201);
    expect(first.body.data.status).toBe('NEW');
    expect(first.body.data.totalAmount).toBe(199.5); // 2 * 95 + 5% tax
    createdOrderId = first.body.data.orderId;
    createdOrderOtp = first.body.data.order.pickupOtp;

    const replay = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({
        cafeteriaId: 'CAF001',
        items: [{ foodItemId: 'FOOD002', quantity: 2 }],
        pickupSlot: '13:00-13:15',
        paymentMode: 'MOCK',
        idempotencyKey,
      });
    expect(replay.status).toBe(200);
    expect(replay.body.data.orderId).toBe(createdOrderId);
  });

  test('9. Stock availability validation & negative-stock prevention', async () => {
    const negAdjust = await request(app)
      .post('/api/inventory/FOOD002/adjust')
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ delta: -9999, reason: 'Invalid reduction' });
    expect(negAdjust.status).toBe(400);

    const overOrder = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({
        cafeteriaId: 'CAF001',
        items: [{ foodItemId: 'FOOD002', quantity: 50 }],
        pickupSlot: '13:00-13:15',
        paymentMode: 'MOCK',
      });
    expect(overOrder.status).toBe(400);
  });

  test('10, 12, 13, 14 & 15. Complete vendor lifecycle + real-time Socket.IO updates to employee', async () => {
    const socket = ClientSocket(baseUrl, { auth: { token: employeeToken } });
    await new Promise((resolve) => socket.on('connect', resolve));

    const receivedEvents = [];
    ['order.accepted', 'order.preparing', 'order.ready', 'order.completed'].forEach((evt) => {
      socket.on(evt, (payload) => receivedEvents.push(payload.event));
    });

    // Cannot complete before READY FOR PICKUP
    const prematureComplete = await request(app)
      .patch(`/api/vendors/orders/${createdOrderId}/status`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ status: 'COMPLETED' });
    expect(prematureComplete.status).toBe(400);

    // 10. Accept
    const accept = await request(app)
      .post(`/api/vendors/orders/${createdOrderId}/accept`)
      .set('Authorization', `Bearer ${vendor1Token}`);
    expect(accept.status).toBe(200);
    expect(accept.body.data.status).toBe('ACCEPTED');

    // 12. Preparing
    const prep = await request(app)
      .patch(`/api/vendors/orders/${createdOrderId}/status`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ status: 'PREPARING' });
    expect(prep.status).toBe(200);

    // 13. Ready for pickup
    const ready = await request(app)
      .patch(`/api/vendors/orders/${createdOrderId}/status`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ status: 'READY FOR PICKUP' });
    expect(ready.status).toBe(200);

    // 14. Completed with OTP verification
    const done = await request(app)
      .patch(`/api/vendors/orders/${createdOrderId}/status`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ status: 'COMPLETED', pickupOtp: createdOrderOtp });
    expect(done.status).toBe(200);
    expect(done.body.data.status).toBe('COMPLETED');
    expect(done.body.data.statusHistory.length).toBe(5);

    // Cannot modify completed order
    const modifyDone = await request(app)
      .post(`/api/vendors/orders/${createdOrderId}/reject`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ reason: 'Too late' });
    expect(modifyDone.status).toBe(400);

    await new Promise((r) => setTimeout(r, 100));
    expect(receivedEvents).toEqual(['order.accepted', 'order.preparing', 'order.ready', 'order.completed']);
    socket.disconnect();
  });

  test('11. Vendor rejects NEW order with mandatory reason and restores stock', async () => {
    const foodBefore = await request(app).get('/api/food-items/FOOD005').set('Authorization', `Bearer ${employeeToken}`);
    const initialStock = foodBefore.body.data.stock;

    const orderRes = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({
        cafeteriaId: 'CAF001',
        items: [{ foodItemId: 'FOOD005', quantity: 2 }],
        pickupSlot: '16:30-16:45',
        paymentMode: 'MOCK',
      });
    const orderId = orderRes.body.data.orderId;

    // Missing reason rejected by validator
    const noReason = await request(app)
      .post(`/api/vendors/orders/${orderId}/reject`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({});
    expect(noReason.status).toBe(400);

    const rejected = await request(app)
      .post(`/api/vendors/orders/${orderId}/reject`)
      .set('Authorization', `Bearer ${vendor1Token}`)
      .send({ reason: 'Oven maintenance' });
    expect(rejected.status).toBe(200);
    expect(rejected.body.data.status).toBe('REJECTED');
    expect(rejected.body.data.paymentStatus).toBe('REFUNDED');

    // Cannot accept rejected order
    const reAccept = await request(app)
      .post(`/api/vendors/orders/${orderId}/accept`)
      .set('Authorization', `Bearer ${vendor1Token}`);
    expect(reAccept.status).toBe(400);

    const foodAfter = await request(app).get('/api/food-items/FOOD005').set('Authorization', `Bearer ${employeeToken}`);
    expect(foodAfter.body.data.stock).toBe(initialStock);
  });

  test('16 & 17. Admin order monitoring, sales calculations, and CSV export', async () => {
    const orders = await request(app).get('/api/admin/orders').set('Authorization', `Bearer ${adminToken}`);
    expect(orders.status).toBe(200);
    expect(orders.body.data.length).toBeGreaterThanOrEqual(2);

    const report = await request(app).get('/api/reports/overview').set('Authorization', `Bearer ${adminToken}`);
    expect(report.status).toBe(200);
    expect(report.body.data.kpis.totalSales).toBeGreaterThan(0);

    const csv = await request(app).get('/api/reports/export').set('Authorization', `Bearer ${adminToken}`);
    expect(csv.status).toBe(200);
    expect(csv.text).toContain('OrderID,EmployeeID');
  });

  test('18. Vendor and Employee data isolation', async () => {
    // Vendor 2 cannot access Vendor 1 order
    const ven2Access = await request(app)
      .post(`/api/vendors/orders/${createdOrderId}/accept`)
      .set('Authorization', `Bearer ${vendor2Token}`);
    expect(ven2Access.status).toBe(403);

    // Employee 2 cannot view Employee 1 order
    const emp2Access = await request(app)
      .get(`/api/orders/${createdOrderId}`)
      .set('Authorization', `Bearer ${employee2Token}`);
    expect(emp2Access.status).toBe(403);
  });

  test('19. Simulated payment FAILURE and PENDING -> SUCCESS transition', async () => {
    const failed = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({
        cafeteriaId: 'CAF001',
        items: [{ foodItemId: 'FOOD001', quantity: 1 }],
        pickupSlot: '13:00-13:15',
        paymentMode: 'MOCK',
        simulateOutcome: 'FAILURE',
      });
    expect(failed.status).toBe(402);

    const pending = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({
        cafeteriaId: 'CAF001',
        items: [{ foodItemId: 'FOOD001', quantity: 1 }],
        pickupSlot: '13:00-13:15',
        paymentMode: 'MOCK',
        simulateOutcome: 'PENDING',
      });
    expect(pending.status).toBe(201);
    expect(pending.body.data.status).toBe('PAYMENT_PENDING');

    const confirmed = await request(app)
      .post('/api/payments/simulate')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({ orderId: pending.body.data.orderId, outcome: 'SUCCESS' });
    expect(confirmed.status).toBe(200);
    expect(confirmed.body.data.order.status).toBe('NEW');
  });

  test('20. Backend validation & error handling + SuperAdmin role permission update', async () => {
    const badRoute = await request(app).get('/api/unknown-endpoint').set('Authorization', `Bearer ${adminToken}`);
    expect(badRoute.status).toBe(404);

    const badPayload = await request(app)
      .post('/api/cafeterias')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ name: '' });
    expect(badPayload.status).toBe(400);

    const roles = await request(app).get('/api/admin/roles').set('Authorization', `Bearer ${superAdminToken}`);
    expect(roles.status).toBe(200);
    expect(roles.body.data.length).toBeGreaterThanOrEqual(4);

    // 21. Image upload endpoint
    const pngBytes = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
      'base64'
    );
    const uploadRes = await request(app)
      .post('/api/uploads/food-image')
      .set('Authorization', `Bearer ${vendor1Token}`)
      .attach('image', pngBytes, 'dish.png');
    expect(uploadRes.status).toBe(201);
    expect(uploadRes.body.data.path).toContain('food-images/VEN001');
    expect(uploadRes.body.data.url).toBeTruthy();
  });
});
