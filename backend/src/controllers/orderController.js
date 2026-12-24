const cartService = require('../services/cartService');
const orderService = require('../services/orderService');
const paymentService = require('../services/paymentService');
const inventoryService = require('../services/inventoryService');

const asyncHandler = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

// Cart
const getCart = asyncHandler(async (req, res) => {
  const data = await cartService.getCart(req.user.id);
  res.json({ success: true, data });
});

const addCartItem = asyncHandler(async (req, res) => {
  const data = await cartService.addItem(req.user.id, req.body);
  res.json({ success: true, message: 'Item added to cart', data });
});

const updateCartItem = asyncHandler(async (req, res) => {
  const data = await cartService.updateItemQuantity(req.user.id, req.params.itemId, req.body.quantity);
  res.json({ success: true, message: 'Cart updated', data });
});

const clearCart = asyncHandler(async (req, res) => {
  const data = await cartService.clearCart(req.user.id);
  res.json({ success: true, message: 'Cart cleared', data });
});

// Orders (Employee & Admin)
const createOrder = asyncHandler(async (req, res) => {
  const result = await orderService.createOrder(req.body, req.user);
  res.status(result.deduplicated ? 200 : 201).json({
    success: true,
    message: result.deduplicated ? 'Order already created (idempotent replay)' : 'Order created successfully',
    data: {
      orderId: result.order.id,
      status: result.order.status,
      paymentStatus: result.order.paymentStatus,
      totalAmount: result.order.totalAmount,
      order: result.order,
      payment: result.payment,
    },
  });
});

const listOrders = asyncHandler(async (req, res) => {
  const data = await orderService.listOrders(req.user, req.query);
  res.json({ success: true, data });
});

const getOrder = asyncHandler(async (req, res) => {
  const data = await orderService.getOrderById(req.params.id, req.user);
  res.json({ success: true, data });
});

const cancelOrder = asyncHandler(async (req, res) => {
  const data = await orderService.cancelOrderByEmployee(req.params.id, req.body?.reason, req.user);
  res.json({ success: true, message: 'Order cancelled', data });
});

// Vendor Order Operations
const listVendorOrders = asyncHandler(async (req, res) => {
  const data = await orderService.listOrders(req.user, req.query);
  res.json({ success: true, data });
});

const acceptVendorOrder = asyncHandler(async (req, res) => {
  const data = await orderService.acceptOrder(req.params.id, req.user);
  res.json({ success: true, message: 'Order accepted', data });
});

const rejectVendorOrder = asyncHandler(async (req, res) => {
  const data = await orderService.rejectOrder(req.params.id, req.body.reason, req.user);
  res.json({ success: true, message: 'Order rejected', data });
});

const updateVendorOrderStatus = asyncHandler(async (req, res) => {
  const data = await orderService.updateOrderStatus(req.params.id, req.body, req.user);
  res.json({ success: true, message: `Order updated to ${data.status}`, data });
});

// Payments
const listPayments = asyncHandler(async (req, res) => {
  const data = await paymentService.listPayments(req.user);
  res.json({ success: true, data });
});

const simulatePayment = asyncHandler(async (req, res) => {
  const data = await paymentService.simulatePayment(req.body, req.user);
  res.json({ success: true, message: `Payment marked ${req.body.outcome}`, data });
});

// Inventory
const listInventory = asyncHandler(async (req, res) => {
  const vendorId = req.user.role === 'VENDOR' ? req.user.vendorId : req.query.vendorId;
  const data = await inventoryService.listInventory({ vendorId, cafeteriaId: req.query.cafeteriaId });
  res.json({ success: true, data });
});

const adjustInventory = asyncHandler(async (req, res) => {
  const data = await inventoryService.adjustStock(req.params.foodItemId, req.body, req.user);
  res.json({ success: true, message: 'Inventory updated', data });
});

module.exports = {
  getCart,
  addCartItem,
  updateCartItem,
  clearCart,
  createOrder,
  listOrders,
  getOrder,
  cancelOrder,
  listVendorOrders,
  acceptVendorOrder,
  rejectVendorOrder,
  updateVendorOrderStatus,
  listPayments,
  simulatePayment,
  listInventory,
  adjustInventory,
};
