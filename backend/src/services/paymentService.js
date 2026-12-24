const { getDb } = require('../repositories/firestoreClient');
const eventBus = require('../events/eventBus');
const { emitOrderEvent } = require('../sockets/socketServer');
const { BadRequestError, ForbiddenError, NotFoundError } = require('../utils/errors');

async function listPayments(actor) {
  const db = getDb();
  let query = db.collection('payments');
  if (actor.role === 'EMPLOYEE') {
    query = query.where('userId', '==', actor.id);
  } else if (actor.role === 'VENDOR') {
    query = query.where('vendorId', '==', actor.vendorId);
  }
  const snap = await query.get();
  return snap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
}

async function simulatePayment({ orderId, outcome, method }, actor) {
  const db = getDb();
  const now = new Date().toISOString();

  const result = await db.runTransaction(async (tx) => {
    const orderRef = db.collection('orders').doc(orderId);
    const orderSnap = await tx.get(orderRef);
    if (!orderSnap.exists) throw new NotFoundError('Order not found');
    const order = { id: orderSnap.id, ...orderSnap.data() };

    if (actor.role === 'EMPLOYEE' && order.userId !== actor.id) {
      throw new ForbiddenError('Cannot pay for another employee order');
    }
    if (order.paymentStatus === 'SUCCESS') {
      throw new BadRequestError('Order is already paid');
    }

    const payRef = db.collection('payments').doc(order.paymentId);
    const paySnap = await tx.get(payRef);
    if (!paySnap.exists) throw new NotFoundError('Payment record not found');
    const payment = paySnap.data();

    const nextPayStatus = outcome;
    const nextOrderStatus = outcome === 'SUCCESS' ? 'NEW' : order.status;

    tx.update(payRef, { status: nextPayStatus, method: method || payment.method, updatedAt: now });

    const nextHistory =
      outcome === 'SUCCESS'
        ? [
            ...(order.statusHistory || []),
            { status: 'NEW', actorId: actor.id, timestamp: now, note: 'Payment verified and routed to vendor' },
          ]
        : order.statusHistory || [];

    tx.update(orderRef, {
      paymentStatus: nextPayStatus,
      status: nextOrderStatus,
      statusHistory: nextHistory,
      updatedAt: now,
    });

    return {
      payment: { ...payment, status: nextPayStatus, updatedAt: now },
      order: { ...order, paymentStatus: nextPayStatus, status: nextOrderStatus, statusHistory: nextHistory, updatedAt: now },
    };
  });

  if (outcome === 'SUCCESS') {
    emitOrderEvent('order.created', result.order);
    await eventBus.publish('ORDER_CREATED', {
      orderId: result.order.id,
      orderNumber: result.order.orderNumber,
      userId: result.order.userId,
      vendorId: result.order.vendorId,
      cafeteriaId: result.order.cafeteriaId,
      totalAmount: result.order.totalAmount,
    });
  }

  return result;
}

module.exports = {
  listPayments,
  simulatePayment,
};
