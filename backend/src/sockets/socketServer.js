const { Server } = require('socket.io');
const { resolveUserFromToken } = require('../middleware/auth');
const logger = require('../utils/logger');

let ioInstance = null;

function initSocketServer(httpServer, corsOrigin = '*') {
  ioInstance = new Server(httpServer, {
    cors: {
      origin: corsOrigin,
      methods: ['GET', 'POST', 'PATCH', 'DELETE'],
    },
  });

  // Authenticated Socket.IO handshake
  ioInstance.use(async (socket, next) => {
    try {
      const rawToken =
        socket.handshake.auth?.token ||
        socket.handshake.headers?.authorization?.replace(/^Bearer\s+/i, '') ||
        socket.handshake.query?.token;

      if (!rawToken) {
        return next(new Error('Unauthorized: missing socket token'));
      }
      const user = await resolveUserFromToken(rawToken);
      socket.user = user;
      return next();
    } catch (err) {
      return next(new Error(`Unauthorized: ${err.message}`));
    }
  });

  ioInstance.on('connection', (socket) => {
    const user = socket.user;
    socket.join(`user:${user.id}`);

    if (user.role === 'VENDOR' && user.vendorId) {
      socket.join(`vendor:${user.vendorId}`);
    }
    if (user.cafeteriaId) {
      socket.join(`cafeteria:${user.cafeteriaId}`);
    }
    if (user.role === 'ADMIN' || user.role === 'SUPER_ADMIN') {
      socket.join('admin:monitoring');
    }

    logger.info('Socket connected', { userId: user.id, role: user.role });

    socket.on('join:cafeteria', (cafeteriaId) => {
      if (cafeteriaId) {
        socket.join(`cafeteria:${cafeteriaId}`);
      }
    });

    socket.on('disconnect', () => {
      logger.info('Socket disconnected', { userId: user.id });
    });
  });

  return ioInstance;
}

function getIO() {
  return ioInstance;
}

function emitOrderEvent(eventName, order) {
  if (!ioInstance || !order) return;
  const payload = {
    event: eventName,
    orderId: order.id,
    orderNumber: order.orderNumber || order.id,
    status: order.status,
    paymentStatus: order.paymentStatus,
    vendorId: order.vendorId,
    cafeteriaId: order.cafeteriaId,
    userId: order.userId,
    totalAmount: order.totalAmount,
    updatedAt: order.updatedAt,
    order,
  };

  let target = ioInstance.to('admin:monitoring');
  if (order.userId) target = target.to(`user:${order.userId}`);
  if (order.vendorId) target = target.to(`vendor:${order.vendorId}`);
  if (order.cafeteriaId) target = target.to(`cafeteria:${order.cafeteriaId}`);
  target.emit(eventName, payload);
}

function emitFoodAvailabilityEvent(foodItem) {
  if (!ioInstance || !foodItem) return;
  const payload = {
    event: 'food.availability_updated',
    foodItemId: foodItem.id,
    vendorId: foodItem.vendorId,
    cafeteriaId: foodItem.cafeteriaId,
    isAvailable: foodItem.isAvailable,
    stock: foodItem.stock,
  };
  let target = ioInstance.to('admin:monitoring');
  if (foodItem.cafeteriaId) target = target.to(`cafeteria:${foodItem.cafeteriaId}`);
  if (foodItem.vendorId) target = target.to(`vendor:${foodItem.vendorId}`);
  target.emit('food.availability_updated', payload);
}

module.exports = {
  initSocketServer,
  getIO,
  emitOrderEvent,
  emitFoodAvailabilityEvent,
};
