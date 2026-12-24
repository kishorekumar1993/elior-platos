const { v4: uuidv4 } = require('uuid');
const env = require('../config/env');
const { getDb } = require('../repositories/firestoreClient');
const { BadRequestError, NotFoundError } = require('../utils/errors');

function computeCartTotals(items) {
  const subtotal = Number(items.reduce((sum, item) => sum + item.lineTotal, 0).toFixed(2));
  const taxAmount = Number((subtotal * env.taxRate).toFixed(2));
  const totalAmount = Number((subtotal + taxAmount).toFixed(2));
  return { subtotal, taxAmount, totalAmount };
}

async function getCart(userId) {
  const db = getDb();
  const snap = await db.collection('carts').doc(userId).get();
  if (!snap.exists) {
    return {
      id: userId,
      userId,
      cafeteriaId: null,
      vendorId: null,
      items: [],
      subtotal: 0,
      taxAmount: 0,
      totalAmount: 0,
    };
  }
  const cart = snap.data();
  const rawItems = cart.items || [];
  const foodSnaps = await Promise.all(
    rawItems.map((item) => db.collection('food_items').doc(item.foodItemId).get())
  );
  const enrichedItems = [];
  rawItems.forEach((item, idx) => {
    const foodSnap = foodSnaps[idx];
    if (!foodSnap || !foodSnap.exists) return;
    const food = foodSnap.data();
    const extraSum = (item.customizations || []).reduce((s, c) => s + Number(c.extraPrice || 0), 0);
    const unitPrice = Number((food.price + extraSum).toFixed(2));
    const lineTotal = Number((unitPrice * item.quantity).toFixed(2));
    enrichedItems.push({
      ...item,
      name: food.name,
      imageUrl: food.imageUrl,
      isVeg: food.isVeg,
      isAvailable: food.isAvailable,
      availableStock: food.stock,
      unitPrice,
      lineTotal,
    });
  });
  const totals = computeCartTotals(enrichedItems);
  return {
    id: userId,
    userId,
    cafeteriaId: cart.cafeteriaId || null,
    vendorId: cart.vendorId || null,
    items: enrichedItems,
    ...totals,
    updatedAt: cart.updatedAt,
  };
}

async function addItem(userId, { foodItemId, quantity, customizations = [], specialInstructions = '' }) {
  const db = getDb();
  const foodSnap = await db.collection('food_items').doc(foodItemId).get();
  if (!foodSnap.exists) throw new NotFoundError('Food item not found');
  const food = { id: foodSnap.id, ...foodSnap.data() };

  if (!food.isAvailable || food.isArchived || food.stock <= 0) {
    throw new BadRequestError(`${food.name} is currently unavailable or out of stock`);
  }
  if (food.stock < quantity) {
    throw new BadRequestError(`Only ${food.stock} unit(s) of ${food.name} available`);
  }

  const cartRef = db.collection('carts').doc(userId);
  const cartSnap = await cartRef.get();
  const existingCart = cartSnap.exists ? cartSnap.data() : { items: [] };

  if (existingCart.items.length > 0 && existingCart.vendorId && existingCart.vendorId !== food.vendorId) {
    throw new BadRequestError(
      'Your cart contains items from another vendor counter. Please clear your cart before ordering from a different vendor.'
    );
  }

  // Validate customization options against food configuration
  const validatedCustomizations = customizations.map((c) => {
    const group = (food.customizations || []).find((g) => g.name === c.name);
    const opt = group ? (group.options || []).find((o) => o.label === c.option) : null;
    return {
      name: c.name,
      option: c.option,
      extraPrice: opt ? Number(opt.extraPrice || 0) : 0,
    };
  });

  const extraSum = validatedCustomizations.reduce((s, c) => s + c.extraPrice, 0);
  const unitPrice = Number((food.price + extraSum).toFixed(2));
  const customSignature = JSON.stringify(validatedCustomizations);

  const items = [...(existingCart.items || [])];
  const existingIdx = items.findIndex(
    (i) => i.foodItemId === foodItemId && JSON.stringify(i.customizations || []) === customSignature
  );

  if (existingIdx >= 0) {
    const newQty = items[existingIdx].quantity + quantity;
    if (newQty > food.stock) {
      throw new BadRequestError(`Only ${food.stock} unit(s) of ${food.name} available`);
    }
    items[existingIdx] = {
      ...items[existingIdx],
      quantity: newQty,
      unitPrice,
      specialInstructions: specialInstructions || items[existingIdx].specialInstructions,
      lineTotal: Number((unitPrice * newQty).toFixed(2)),
    };
  } else {
    items.push({
      itemId: uuidv4().slice(0, 8),
      foodItemId,
      name: food.name,
      imageUrl: food.imageUrl,
      isVeg: food.isVeg,
      vendorId: food.vendorId,
      cafeteriaId: food.cafeteriaId,
      quantity,
      unitPrice,
      customizations: validatedCustomizations,
      specialInstructions,
      lineTotal: Number((unitPrice * quantity).toFixed(2)),
    });
  }

  const totals = computeCartTotals(items);
  const now = new Date().toISOString();
  await cartRef.set({
    id: userId,
    userId,
    cafeteriaId: food.cafeteriaId,
    vendorId: food.vendorId,
    items,
    ...totals,
    updatedAt: now,
  });

  return getCart(userId);
}

async function updateItemQuantity(userId, itemId, quantity) {
  const db = getDb();
  const cartRef = db.collection('carts').doc(userId);
  const cartSnap = await cartRef.get();
  if (!cartSnap.exists) throw new NotFoundError('Cart not found');

  const cart = cartSnap.data();
  const items = [...(cart.items || [])];
  const idx = items.findIndex((i) => i.itemId === itemId || i.foodItemId === itemId);
  if (idx < 0) throw new NotFoundError('Cart item not found');

  if (quantity <= 0) {
    items.splice(idx, 1);
  } else {
    const foodSnap = await db.collection('food_items').doc(items[idx].foodItemId).get();
    if (!foodSnap.exists) throw new NotFoundError('Food item no longer exists');
    const food = foodSnap.data();
    if (quantity > food.stock) {
      throw new BadRequestError(`Only ${food.stock} unit(s) of ${food.name} available`);
    }
    items[idx] = {
      ...items[idx],
      quantity,
      lineTotal: Number((items[idx].unitPrice * quantity).toFixed(2)),
    };
  }

  const totals = computeCartTotals(items);
  await cartRef.set({
    ...cart,
    cafeteriaId: items.length > 0 ? cart.cafeteriaId : null,
    vendorId: items.length > 0 ? cart.vendorId : null,
    items,
    ...totals,
    updatedAt: new Date().toISOString(),
  });

  return getCart(userId);
}

async function clearCart(userId) {
  const db = getDb();
  await db.collection('carts').doc(userId).delete();
  return getCart(userId);
}

module.exports = {
  getCart,
  addItem,
  updateItemQuantity,
  clearCart,
  computeCartTotals,
};
