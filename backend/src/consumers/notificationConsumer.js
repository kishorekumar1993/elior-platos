const { v4: uuidv4 } = require('uuid');
const eventBus = require('../events/eventBus');
const { getDb } = require('../repositories/firestoreClient');
const { sendPushNotification } = require('../config/firebase');
const logger = require('../utils/logger');

let registered = false;

async function createAndDispatchNotification({ userId, title, body, type, referenceId }) {
  const db = getDb();
  const id = `NTF-${uuidv4().slice(0, 8).toUpperCase()}`;
  const now = new Date().toISOString();

  const record = {
    id,
    userId,
    title,
    body,
    type,
    referenceId,
    isRead: false,
    createdAt: now,
  };

  await db.collection('notifications').doc(id).set(record);

  const userDoc = await db.collection('users').doc(userId).get();
  if (userDoc.exists) {
    const tokens = userDoc.data().fcmTokens || [];
    if (tokens.length > 0) {
      await sendPushNotification({
        tokens,
        title,
        body,
        data: { type, referenceId },
      });
    }
  }
  return record;
}

function registerNotificationConsumer() {
  if (registered) return;
  registered = true;

  eventBus.on('ORDER_CREATED', async (evt) => {
    try {
      const db = getDb();
      if (evt.userId) {
        await createAndDispatchNotification({
          userId: evt.userId,
          title: 'Order Placed Successfully',
          body: `Order ${evt.orderNumber || evt.orderId} has been sent to the cafeteria kitchen.`,
          type: 'ORDER_CREATED',
          referenceId: evt.orderId,
        });
      }
      if (evt.vendorId) {
        const vendorUsers = await db.collection('users').where('vendorId', '==', evt.vendorId).get();
        for (const u of vendorUsers.docs) {
          await createAndDispatchNotification({
            userId: u.id,
            title: 'New Paid Order Received',
            body: `New order ${evt.orderNumber || evt.orderId} (₹${evt.totalAmount}) awaiting acceptance.`,
            type: 'NEW_VENDOR_ORDER',
            referenceId: evt.orderId,
          });
        }
      }
    } catch (err) {
      logger.warn('NotificationConsumer error on ORDER_CREATED', { error: err.message });
    }
  });

  eventBus.on('ORDER_STATUS_CHANGED', async (evt) => {
    try {
      if (!evt.userId) return;
      const titles = {
        ACCEPTED: 'Order Accepted by Kitchen',
        PREPARING: 'Your Food is Being Prepared',
        'READY FOR PICKUP': 'Order Ready for Pickup!',
        COMPLETED: 'Order Handed Over',
        REJECTED: 'Order Rejected by Vendor',
        CANCELLED: 'Order Cancelled',
      };
      const title = titles[evt.status] || `Order Status: ${evt.status}`;
      const body =
        evt.status === 'REJECTED' && evt.reason
          ? `Order ${evt.orderNumber || evt.orderId} was rejected: ${evt.reason}`
          : `Order ${evt.orderNumber || evt.orderId} is now ${evt.status}.`;

      await createAndDispatchNotification({
        userId: evt.userId,
        title,
        body,
        type: 'ORDER_STATUS',
        referenceId: evt.orderId,
      });
    } catch (err) {
      logger.warn('NotificationConsumer error on ORDER_STATUS_CHANGED', { error: err.message });
    }
  });
}

module.exports = {
  registerNotificationConsumer,
  createAndDispatchNotification,
};
