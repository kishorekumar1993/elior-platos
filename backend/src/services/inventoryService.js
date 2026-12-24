const { getDb } = require('../repositories/firestoreClient');
const cache = require('../utils/cache');
const auditRepo = require('../repositories/auditRepository');
const { emitFoodAvailabilityEvent } = require('../sockets/socketServer');
const { BadRequestError, ForbiddenError, NotFoundError } = require('../utils/errors');

async function listInventory({ vendorId, cafeteriaId } = {}) {
  const db = getDb();
  let query = db.collection('inventory');
  if (vendorId) query = query.where('vendorId', '==', vendorId);
  if (cafeteriaId) query = query.where('cafeteriaId', '==', cafeteriaId);
  const snap = await query.get();
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

async function adjustStock(foodItemId, { delta, reason }, actor) {
  const db = getDb();
  const now = new Date().toISOString();

  const result = await db.runTransaction(async (tx) => {
    const foodRef = db.collection('food_items').doc(foodItemId);
    const invRef = db.collection('inventory').doc(foodItemId);

    const foodSnap = await tx.get(foodRef);
    if (!foodSnap.exists) {
      throw new NotFoundError('Food item not found');
    }
    const food = foodSnap.data();

    if (actor.role === 'VENDOR' && food.vendorId !== actor.vendorId) {
      throw new ForbiddenError('Cannot update stock for another vendor');
    }

    const invSnap = await tx.get(invRef);
    const currentStock = invSnap.exists ? invSnap.data().stock : food.stock || 0;
    const newStock = currentStock + delta;

    if (newStock < 0) {
      throw new BadRequestError(`Insufficient stock. Current stock is ${currentStock}, cannot deduct ${Math.abs(delta)}.`);
    }

    const threshold = food.lowStockThreshold ?? 5;
    const isLowStock = newStock <= threshold;
    const isAvailable = newStock > 0 ? food.isAvailable : false;

    const history = invSnap.exists ? invSnap.data().history || [] : [];
    const nextInv = {
      id: foodItemId,
      foodItemId,
      foodName: food.name,
      vendorId: food.vendorId,
      cafeteriaId: food.cafeteriaId,
      stock: newStock,
      lowStockThreshold: threshold,
      isLowStock,
      history: [...history, { delta, newStock, reason, actorId: actor.id, timestamp: now }],
      updatedAt: now,
    };

    if (invSnap.exists) {
      tx.update(invRef, nextInv);
    } else {
      tx.set(invRef, nextInv);
    }

    tx.update(foodRef, {
      stock: newStock,
      isAvailable: delta > 0 && currentStock === 0 ? true : isAvailable,
      updatedAt: now,
    });

    return {
      inventory: nextInv,
      foodItem: { ...food, id: foodItemId, stock: newStock, isAvailable: delta > 0 && currentStock === 0 ? true : isAvailable },
    };
  });

  cache.invalidatePrefix('food:');
  emitFoodAvailabilityEvent(result.foodItem);
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'INVENTORY_ADJUSTED',
    entityType: 'inventory',
    entityId: foodItemId,
    details: { delta, newStock: result.inventory.stock, reason },
  });

  return result.inventory;
}

module.exports = {
  listInventory,
  adjustStock,
};
