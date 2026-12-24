const { v4: uuidv4 } = require('uuid');
const env = require('../config/env');
const { getDb } = require('../repositories/firestoreClient');
const auditRepo = require('../repositories/auditRepository');
const eventBus = require('../events/eventBus');
const cache = require('../utils/cache');
const { emitOrderEvent, emitFoodAvailabilityEvent } = require('../sockets/socketServer');
const { generateOrderNumber, generatePickupOtp } = require('../utils/tokenHelper');
const { AppError, BadRequestError, ForbiddenError, NotFoundError } = require('../utils/errors');

const TERMINAL_STATES = ['COMPLETED', 'REJECTED', 'CANCELLED'];

async function createOrder(payload, actor) {
  const db = getDb();
  const now = new Date().toISOString();

  // Idempotency check (prevent duplicate orders)
  if (payload.idempotencyKey) {
    const existingSnap = await db
      .collection('orders')
      .where('userId', '==', actor.id)
      .where('idempotencyKey', '==', payload.idempotencyKey)
      .limit(1)
      .get();
    if (!existingSnap.empty) {
      const existingOrder = { id: existingSnap.docs[0].id, ...existingSnap.docs[0].data() };
      const paySnap = await db.collection('payments').doc(existingOrder.paymentId).get();
      return {
        deduplicated: true,
        order: existingOrder,
        payment: paySnap.exists ? paySnap.data() : null,
      };
    }
  }

  let requestedItems = payload.items || [];
  if (payload.useCart || requestedItems.length === 0) {
    const cartSnap = await db.collection('carts').doc(actor.id).get();
    if (!cartSnap.exists || !(cartSnap.data().items || []).length) {
      throw new BadRequestError('Cart is empty and no items were provided');
    }
    requestedItems = cartSnap.data().items;
  }

  const cafeteriaSnap = await db.collection('cafeterias').doc(payload.cafeteriaId).get();
  if (!cafeteriaSnap.exists) throw new NotFoundError('Selected cafeteria not found');
  const cafeteria = cafeteriaSnap.data();
  if (!cafeteria.isActive) {
    throw new BadRequestError('Selected cafeteria is currently inactive');
  }

  if (payload.simulateOutcome === 'FAILURE') {
    const failedPayId = `PAY-${uuidv4().slice(0, 8).toUpperCase()}`;
    const failedPayment = {
      id: failedPayId,
      transactionRef: `TXN-FAIL-${uuidv4().slice(0, 6).toUpperCase()}`,
      orderId: null,
      userId: actor.id,
      cafeteriaId: payload.cafeteriaId,
      amount: 0,
      method: payload.paymentMode,
      status: 'FAILED',
      failureReason: 'Simulated payment gateway failure',
      createdAt: now,
      updatedAt: now,
    };
    await db.collection('payments').doc(failedPayId).set(failedPayment);
    throw new AppError(402, 'Payment simulation failed. Order was not placed.', 'PAYMENT_FAILED', {
      payment: failedPayment,
    });
  }

  const isPendingPayment = payload.simulateOutcome === 'PENDING';
  const modifiedFoodItems = [];

  const txResult = await db.runTransaction(async (tx) => {
    // PHASE 1: ALL FIRESTORE READS MUST OCCUR BEFORE ANY WRITES (PARALLELIZED)
    const uniqueFoodIds = [...new Set(requestedItems.map((i) => i.foodItemId))];
    const foodRefs = new Map();
    const foodDocs = new Map();
    const invRefs = new Map();
    const invDocs = new Map();

    const fetchedPairs = await Promise.all(
      uniqueFoodIds.map(async (fId) => {
        const fRef = db.collection('food_items').doc(fId);
        const iRef = db.collection('inventory').doc(fId);
        const [fSnap, iSnap] = await Promise.all([tx.get(fRef), tx.get(iRef)]);
        return { fId, fRef, fSnap, iRef, iSnap };
      })
    );

    for (const { fId, fRef, fSnap, iRef, iSnap } of fetchedPairs) {
      if (!fSnap.exists) {
        throw new NotFoundError(`Food item ${fId} not found`);
      }
      foodRefs.set(fId, fRef);
      foodDocs.set(fId, { id: fSnap.id, ...fSnap.data() });
      invRefs.set(fId, iRef);
      invDocs.set(fId, iSnap.exists ? iSnap.data() : null);
    }

    // Aggregate quantities per food item to validate concurrent/repeated items
    const qtyByFood = {};
    for (const reqItem of requestedItems) {
      qtyByFood[reqItem.foodItemId] = (qtyByFood[reqItem.foodItemId] || 0) + reqItem.quantity;
    }

    let resolvedVendorId = null;
    const resolvedItems = [];

    for (const reqItem of requestedItems) {
      const food = foodDocs.get(reqItem.foodItemId);
      if (food.cafeteriaId !== payload.cafeteriaId) {
        throw new BadRequestError(`${food.name} does not belong to the selected cafeteria`);
      }
      if (!food.isAvailable || food.isArchived) {
        throw new BadRequestError(`${food.name} is currently unavailable`);
      }
      if (resolvedVendorId && resolvedVendorId !== food.vendorId) {
        throw new BadRequestError('All items in a single order must be from the same vendor counter');
      }
      resolvedVendorId = food.vendorId;

      if (food.stock < qtyByFood[food.id]) {
        throw new BadRequestError(`Insufficient stock for ${food.name} (available: ${food.stock})`);
      }

      const validatedCustoms = (reqItem.customizations || []).map((c) => {
        const group = (food.customizations || []).find((g) => g.name === c.name);
        const opt = group ? (group.options || []).find((o) => o.label === c.option) : null;
        return {
          name: c.name,
          option: c.option,
          extraPrice: opt ? Number(opt.extraPrice || 0) : 0,
        };
      });
      const extraSum = validatedCustoms.reduce((s, c) => s + c.extraPrice, 0);
      const unitPrice = Number((food.price + extraSum).toFixed(2));
      const lineTotal = Number((unitPrice * reqItem.quantity).toFixed(2));

      resolvedItems.push({
        foodItemId: food.id,
        name: food.name,
        quantity: reqItem.quantity,
        unitPrice,
        customizations: validatedCustoms,
        specialInstructions: reqItem.specialInstructions || '',
        lineTotal,
        prepTimeMinutes: food.prepTimeMinutes || 15,
      });
    }

    const vendorRef = db.collection('vendors').doc(resolvedVendorId);
    const counterRef = db.collection('meta').doc('order_counter');
    const [vendorSnap, counterSnap] = await Promise.all([tx.get(vendorRef), tx.get(counterRef)]);
    const vendor = vendorSnap.exists ? vendorSnap.data() : { name: 'Cafeteria Kitchen' };
    const nextSeq = (counterSnap.exists ? counterSnap.data().seq || 10000 : 10000) + 1;

    // PHASE 2: ALL FIRESTORE WRITES
    if (!isPendingPayment) {
      for (const [fId, totalQty] of Object.entries(qtyByFood)) {
        const food = foodDocs.get(fId);
        const foodRef = foodRefs.get(fId);
        const invRef = invRefs.get(fId);
        const invData = invDocs.get(fId);

        const nextStock = food.stock - totalQty;
        const threshold = food.lowStockThreshold ?? 5;
        const nextAvailable = nextStock > 0 ? food.isAvailable : false;

        tx.update(foodRef, {
          stock: nextStock,
          isAvailable: nextAvailable,
          updatedAt: now,
        });

        const history = invData ? invData.history || [] : [];
        const invDoc = {
          id: food.id,
          foodItemId: food.id,
          foodName: food.name,
          vendorId: food.vendorId,
          cafeteriaId: food.cafeteriaId,
          stock: nextStock,
          lowStockThreshold: threshold,
          isLowStock: nextStock <= threshold,
          history: [
            ...history,
            {
              delta: -totalQty,
              newStock: nextStock,
              reason: 'Order checkout deduction',
              actorId: actor.id,
              timestamp: now,
            },
          ],
          updatedAt: now,
        };
        if (invData) tx.update(invRef, invDoc);
        else tx.set(invRef, invDoc);

        modifiedFoodItems.push({ ...food, stock: nextStock, isAvailable: nextAvailable });
      }
    }

    tx.set(counterRef, { seq: nextSeq }, { merge: true });

    const orderNumber = generateOrderNumber(nextSeq);
    const orderId = orderNumber;
    const paymentId = `PAY-${uuidv4().slice(0, 8).toUpperCase()}`;

    const subtotal = Number(resolvedItems.reduce((sum, i) => sum + i.lineTotal, 0).toFixed(2));
    const taxAmount = Number((subtotal * env.taxRate).toFixed(2));
    const totalAmount = Number((subtotal + taxAmount).toFixed(2));
    const estimatedPrepMinutes = Math.max(...resolvedItems.map((i) => i.prepTimeMinutes || 15));

    const orderDoc = {
      id: orderId,
      orderNumber,
      idempotencyKey: payload.idempotencyKey || uuidv4(),
      userId: actor.id,
      employeeId: actor.employeeId || actor.id,
      employeeName: actor.name,
      department: actor.department || 'General',
      cafeteriaId: payload.cafeteriaId,
      cafeteriaName: cafeteria.name,
      vendorId: resolvedVendorId,
      vendorName: vendor.name,
      items: resolvedItems,
      subtotal,
      taxAmount,
      totalAmount,
      estimatedPrepMinutes,
      pickupSlot: payload.pickupSlot,
      pickupOtp: generatePickupOtp(),
      pickupVerified: false,
      specialInstructions: payload.specialInstructions || '',
      paymentStatus: isPendingPayment ? 'PENDING' : 'SUCCESS',
      paymentMode: payload.paymentMode,
      paymentId,
      status: isPendingPayment ? 'PAYMENT_PENDING' : 'NEW',
      rejectionReason: null,
      statusHistory: [
        {
          status: isPendingPayment ? 'PAYMENT_PENDING' : 'NEW',
          actorId: actor.id,
          timestamp: now,
          note: isPendingPayment ? 'Awaiting payment verification' : 'Payment verified and order placed',
        },
      ],
      createdAt: now,
      updatedAt: now,
    };

    const paymentDoc = {
      id: paymentId,
      transactionRef: `TXN-${uuidv4().slice(0, 8).toUpperCase()}`,
      orderId,
      userId: actor.id,
      vendorId: resolvedVendorId,
      cafeteriaId: payload.cafeteriaId,
      amount: totalAmount,
      method: payload.paymentMode,
      status: isPendingPayment ? 'PENDING' : 'SUCCESS',
      createdAt: now,
      updatedAt: now,
    };

    tx.set(db.collection('orders').doc(orderId), orderDoc);
    tx.set(db.collection('payments').doc(paymentId), paymentDoc);

    if (payload.useCart) {
      tx.delete(db.collection('carts').doc(actor.id));
    }

    return { order: orderDoc, payment: paymentDoc };
  });

  cache.invalidatePrefix('food:');
  cache.invalidatePrefix('reports:');
  modifiedFoodItems.forEach((f) => emitFoodAvailabilityEvent(f));

  if (txResult.order.status === 'NEW') {
    emitOrderEvent('order.created', txResult.order);
    void eventBus.publish('ORDER_CREATED', {
      orderId: txResult.order.id,
      orderNumber: txResult.order.orderNumber,
      userId: txResult.order.userId,
      vendorId: txResult.order.vendorId,
      cafeteriaId: txResult.order.cafeteriaId,
      totalAmount: txResult.order.totalAmount,
    });
  }

  return {
    deduplicated: false,
    ...txResult,
  };
}

async function listOrders(actor, filters = {}) {
  const db = getDb();
  let query = db.collection('orders');

  if (actor.role === 'EMPLOYEE') {
    query = query.where('userId', '==', actor.id);
  } else if (actor.role === 'VENDOR') {
    query = query.where('vendorId', '==', actor.vendorId);
  } else {
    if (filters.vendorId) query = query.where('vendorId', '==', filters.vendorId);
    if (filters.cafeteriaId) query = query.where('cafeteriaId', '==', filters.cafeteriaId);
    if (filters.userId) query = query.where('userId', '==', filters.userId);
  }

  if (filters.status) {
    query = query.where('status', '==', filters.status);
  }

  const snap = await query.get();
  let orders = snap.docs.map((d) => ({ id: d.id, ...d.data() }));

  if (filters.search) {
    const q = filters.search.trim().toLowerCase();
    orders = orders.filter(
      (o) =>
        o.id.toLowerCase().includes(q) ||
        (o.employeeName || '').toLowerCase().includes(q) ||
        (o.vendorName || '').toLowerCase().includes(q)
    );
  }

  return orders.sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
}

async function getOrderById(orderId, actor) {
  const db = getDb();
  const snap = await db.collection('orders').doc(orderId).get();
  if (!snap.exists) throw new NotFoundError('Order not found');
  const order = { id: snap.id, ...snap.data() };

  if (actor.role === 'EMPLOYEE' && order.userId !== actor.id) {
    throw new ForbiddenError('Cannot access another employee order');
  }
  if (actor.role === 'VENDOR' && order.vendorId !== actor.vendorId) {
    throw new ForbiddenError('Cannot access another vendor order');
  }
  return order;
}

async function readStockDocsForOrder(tx, db, order) {
  const qtyByFood = {};
  for (const item of order.items || []) {
    qtyByFood[item.foodItemId] = (qtyByFood[item.foodItemId] || 0) + item.quantity;
  }
  const entries = [];
  for (const [foodItemId, qty] of Object.entries(qtyByFood)) {
    const foodRef = db.collection('food_items').doc(foodItemId);
    const invRef = db.collection('inventory').doc(foodItemId);
    const foodSnap = await tx.get(foodRef);
    const invSnap = await tx.get(invRef);
    if (foodSnap.exists) {
      entries.push({
        foodItemId,
        qty,
        foodRef,
        food: foodSnap.data(),
        invRef,
        inv: invSnap.exists ? invSnap.data() : null,
      });
    }
  }
  return entries;
}

function writeRestoredStock(tx, stockEntries, actorId, reason, now) {
  for (const entry of stockEntries) {
    const nextStock = (entry.food.stock || 0) + entry.qty;
    tx.update(entry.foodRef, {
      stock: nextStock,
      isAvailable: nextStock > 0,
      updatedAt: now,
    });
    if (entry.inv) {
      tx.update(entry.invRef, {
        stock: nextStock,
        isLowStock: nextStock <= (entry.food.lowStockThreshold ?? 5),
        history: [
          ...(entry.inv.history || []),
          { delta: entry.qty, newStock: nextStock, reason, actorId, timestamp: now },
        ],
        updatedAt: now,
      });
    }
  }
}

async function acceptOrder(orderId, actor) {
  const db = getDb();
  const now = new Date().toISOString();

  const updated = await db.runTransaction(async (tx) => {
    const ref = db.collection('orders').doc(orderId);
    const snap = await tx.get(ref);
    if (!snap.exists) throw new NotFoundError('Order not found');
    const order = { id: snap.id, ...snap.data() };

    if (actor.role === 'VENDOR' && order.vendorId !== actor.vendorId) {
      throw new ForbiddenError('Cannot accept another vendor order');
    }
    if (order.status !== 'NEW') {
      throw new BadRequestError(`Cannot accept order in status ${order.status}`);
    }
    if (order.paymentStatus !== 'SUCCESS') {
      throw new BadRequestError('Cannot accept an unpaid order');
    }

    const nextHistory = [
      ...(order.statusHistory || []),
      { status: 'ACCEPTED', actorId: actor.id, timestamp: now, note: 'Vendor accepted order' },
    ];
    const nextOrder = { ...order, status: 'ACCEPTED', statusHistory: nextHistory, updatedAt: now };
    tx.update(ref, { status: 'ACCEPTED', statusHistory: nextHistory, updatedAt: now });
    return nextOrder;
  });

  emitOrderEvent('order.accepted', updated);
  await eventBus.publish('ORDER_STATUS_CHANGED', {
    orderId: updated.id,
    orderNumber: updated.orderNumber,
    userId: updated.userId,
    vendorId: updated.vendorId,
    status: 'ACCEPTED',
  });
  return updated;
}

async function rejectOrder(orderId, reason, actor) {
  const db = getDb();
  const now = new Date().toISOString();

  const updated = await db.runTransaction(async (tx) => {
    // PHASE 1: READS
    const ref = db.collection('orders').doc(orderId);
    const snap = await tx.get(ref);
    if (!snap.exists) throw new NotFoundError('Order not found');
    const order = { id: snap.id, ...snap.data() };

    if (actor.role === 'VENDOR' && order.vendorId !== actor.vendorId) {
      throw new ForbiddenError('Cannot reject another vendor order');
    }
    if (TERMINAL_STATES.includes(order.status) || !['NEW', 'ACCEPTED'].includes(order.status)) {
      throw new BadRequestError(`Cannot reject order in status ${order.status}`);
    }

    const stockEntries = await readStockDocsForOrder(tx, db, order);
    const payRef = order.paymentId ? db.collection('payments').doc(order.paymentId) : null;
    const paySnap = payRef ? await tx.get(payRef) : null;

    // PHASE 2: WRITES
    writeRestoredStock(tx, stockEntries, actor.id, `Order ${order.id} rejected`, now);

    if (paySnap && paySnap.exists) {
      tx.update(payRef, { status: 'REFUNDED', updatedAt: now });
    }

    const nextHistory = [
      ...(order.statusHistory || []),
      { status: 'REJECTED', actorId: actor.id, timestamp: now, note: reason },
    ];
    const nextOrder = {
      ...order,
      status: 'REJECTED',
      paymentStatus: 'REFUNDED',
      rejectionReason: reason,
      statusHistory: nextHistory,
      updatedAt: now,
    };
    tx.update(ref, {
      status: 'REJECTED',
      paymentStatus: 'REFUNDED',
      rejectionReason: reason,
      statusHistory: nextHistory,
      updatedAt: now,
    });
    return nextOrder;
  });

  cache.invalidatePrefix('food:');
  cache.invalidatePrefix('reports:');
  emitOrderEvent('order.rejected', updated);
  await eventBus.publish('ORDER_STATUS_CHANGED', {
    orderId: updated.id,
    orderNumber: updated.orderNumber,
    userId: updated.userId,
    vendorId: updated.vendorId,
    status: 'REJECTED',
    reason,
  });
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'ORDER_REJECTED',
    entityType: 'orders',
    entityId: orderId,
    details: { reason },
  });
  return updated;
}

const VALID_TRANSITIONS = {
  ACCEPTED: ['PREPARING'],
  PREPARING: ['READY FOR PICKUP'],
  'READY FOR PICKUP': ['COMPLETED'],
};

const SOCKET_EVENT_BY_STATUS = {
  PREPARING: 'order.preparing',
  'READY FOR PICKUP': 'order.ready',
  COMPLETED: 'order.completed',
};

async function updateOrderStatus(orderId, { status, pickupOtp }, actor) {
  const db = getDb();
  const now = new Date().toISOString();

  const updated = await db.runTransaction(async (tx) => {
    const ref = db.collection('orders').doc(orderId);
    const snap = await tx.get(ref);
    if (!snap.exists) throw new NotFoundError('Order not found');
    const order = { id: snap.id, ...snap.data() };

    if (actor.role === 'VENDOR' && order.vendorId !== actor.vendorId) {
      throw new ForbiddenError('Cannot update another vendor order');
    }
    if (TERMINAL_STATES.includes(order.status)) {
      throw new BadRequestError(`Order is already ${order.status} and cannot be modified`);
    }

    const allowedNext = VALID_TRANSITIONS[order.status] || [];
    if (!allowedNext.includes(status)) {
      throw new BadRequestError(`Invalid transition from ${order.status} to ${status}`);
    }

    if (status === 'COMPLETED' && pickupOtp && String(pickupOtp).trim() !== String(order.pickupOtp)) {
      throw new BadRequestError('Invalid pickup OTP code');
    }

    const nextHistory = [
      ...(order.statusHistory || []),
      {
        status,
        actorId: actor.id,
        timestamp: now,
        note: status === 'COMPLETED' ? 'Food handed over at pickup counter' : `Order moved to ${status}`,
      },
    ];

    const patch = {
      status,
      ...(status === 'COMPLETED' ? { pickupVerified: true } : {}),
      statusHistory: nextHistory,
      updatedAt: now,
    };

    tx.update(ref, patch);
    return { ...order, ...patch };
  });

  cache.invalidatePrefix('reports:');
  emitOrderEvent(SOCKET_EVENT_BY_STATUS[status], updated);
  await eventBus.publish('ORDER_STATUS_CHANGED', {
    orderId: updated.id,
    orderNumber: updated.orderNumber,
    userId: updated.userId,
    vendorId: updated.vendorId,
    status,
  });

  return updated;
}

async function cancelOrderByEmployee(orderId, reason = 'Cancelled by employee', actor) {
  const db = getDb();
  const now = new Date().toISOString();

  const updated = await db.runTransaction(async (tx) => {
    // PHASE 1: READS
    const ref = db.collection('orders').doc(orderId);
    const snap = await tx.get(ref);
    if (!snap.exists) throw new NotFoundError('Order not found');
    const order = { id: snap.id, ...snap.data() };

    if (actor.role === 'EMPLOYEE' && order.userId !== actor.id) {
      throw new ForbiddenError('Cannot cancel another employee order');
    }
    if (!['NEW', 'PAYMENT_PENDING'].includes(order.status)) {
      throw new BadRequestError(`Order cannot be cancelled once it is ${order.status}`);
    }

    const stockEntries = order.status === 'NEW' ? await readStockDocsForOrder(tx, db, order) : [];
    const payRef = order.paymentId && order.paymentStatus === 'SUCCESS' ? db.collection('payments').doc(order.paymentId) : null;
    const paySnap = payRef ? await tx.get(payRef) : null;

    // PHASE 2: WRITES
    if (stockEntries.length > 0) {
      writeRestoredStock(tx, stockEntries, actor.id, `Order ${order.id} cancelled`, now);
    }

    if (paySnap && paySnap.exists) {
      tx.update(payRef, { status: 'REFUNDED', updatedAt: now });
    }

    const nextHistory = [
      ...(order.statusHistory || []),
      { status: 'CANCELLED', actorId: actor.id, timestamp: now, note: reason },
    ];
    const patch = {
      status: 'CANCELLED',
      paymentStatus: order.paymentStatus === 'SUCCESS' ? 'REFUNDED' : order.paymentStatus,
      rejectionReason: reason,
      statusHistory: nextHistory,
      updatedAt: now,
    };
    tx.update(ref, patch);
    return { ...order, ...patch };
  });

  cache.invalidatePrefix('food:');
  cache.invalidatePrefix('reports:');
  emitOrderEvent('order.cancelled', updated);
  await eventBus.publish('ORDER_STATUS_CHANGED', {
    orderId: updated.id,
    orderNumber: updated.orderNumber,
    userId: updated.userId,
    vendorId: updated.vendorId,
    status: 'CANCELLED',
    reason,
  });

  return updated;
}

module.exports = {
  createOrder,
  listOrders,
  getOrderById,
  acceptOrder,
  rejectOrder,
  updateOrderStatus,
  cancelOrderByEmployee,
};
