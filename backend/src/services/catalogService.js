const { v4: uuidv4 } = require('uuid');
const BaseRepository = require('../repositories/baseRepository');
const auditRepo = require('../repositories/auditRepository');
const cache = require('../utils/cache');
const { getDb } = require('../repositories/firestoreClient');
const { emitFoodAvailabilityEvent } = require('../sockets/socketServer');
const { NotFoundError, ForbiddenError } = require('../utils/errors');

const categoryRepo = new BaseRepository('food_categories');
const foodRepo = new BaseRepository('food_items');
const vendorRepo = new BaseRepository('vendors');

async function listCategories({ onlyActive = false } = {}) {
  const filters = onlyActive ? [['isActive', '==', true]] : [];
  const items = await categoryRepo.findAll(filters);
  return items.sort((a, b) => (a.displayOrder || 0) - (b.displayOrder || 0));
}

async function createCategory(data, actor) {
  const id = data.id || `CAT-${uuidv4().slice(0, 6).toUpperCase()}`;
  const created = await categoryRepo.create(id, data);
  cache.invalidatePrefix('food:');
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'CATEGORY_CREATED',
    entityType: 'food_categories',
    entityId: id,
    details: { name: created.name },
  });
  return created;
}

async function updateCategory(id, data, actor) {
  const existing = await categoryRepo.findById(id);
  if (!existing) throw new NotFoundError('Food category not found');
  const updated = await categoryRepo.update(id, data);
  cache.invalidatePrefix('food:');
  return updated;
}

async function listFoodItems({ cafeteriaId, vendorId, categoryId, onlyAvailable, search } = {}) {
  const cacheKey = `food:${cafeteriaId || 'all'}:${vendorId || 'all'}:${categoryId || 'all'}:${onlyAvailable || false}:${search || ''}`;
  const cached = cache.get(cacheKey);
  if (cached) return cached;

  const filters = [];
  if (cafeteriaId) filters.push(['cafeteriaId', '==', cafeteriaId]);
  if (vendorId) filters.push(['vendorId', '==', vendorId]);
  if (categoryId) filters.push(['categoryId', '==', categoryId]);
  if (onlyAvailable === true || onlyAvailable === 'true') filters.push(['isAvailable', '==', true]);

  let items = await foodRepo.findAll(filters);
  if (search && search.trim()) {
    const q = search.trim().toLowerCase();
    items = items.filter(
      (i) => i.name.toLowerCase().includes(q) || (i.description || '').toLowerCase().includes(q)
    );
  }

  cache.set(cacheKey, items, 10 * 1000);
  return items;
}

async function getFoodItemById(id) {
  const item = await foodRepo.findById(id);
  if (!item) throw new NotFoundError('Food item not found');
  return item;
}

async function createFoodItem(data, actor) {
  const vendorId = actor.role === 'VENDOR' ? actor.vendorId : data.vendorId;
  if (!vendorId) {
    throw new ForbiddenError('vendorId is required');
  }
  const vendor = await vendorRepo.findById(vendorId);
  if (!vendor) throw new NotFoundError('Vendor not found');

  const cafeteriaId = data.cafeteriaId || vendor.cafeteriaId;
  const id = data.id || `FOOD-${uuidv4().slice(0, 6).toUpperCase()}`;
  const now = new Date().toISOString();

  const item = await foodRepo.create(id, {
    ...data,
    vendorId,
    cafeteriaId,
    isAvailable: data.stock > 0 ? (data.isAvailable ?? true) : false,
  });

  // Create paired inventory document
  const db = getDb();
  await db.collection('inventory').doc(id).set({
    id,
    foodItemId: id,
    foodName: item.name,
    vendorId,
    cafeteriaId,
    stock: item.stock,
    lowStockThreshold: item.lowStockThreshold ?? 5,
    isLowStock: item.stock <= (item.lowStockThreshold ?? 5),
    history: [
      {
        delta: item.stock,
        newStock: item.stock,
        reason: 'Food item created',
        actorId: actor.id,
        timestamp: now,
      },
    ],
    updatedAt: now,
  });

  cache.invalidatePrefix('food:');
  emitFoodAvailabilityEvent(item);
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'FOOD_ITEM_CREATED',
    entityType: 'food_items',
    entityId: id,
    details: { name: item.name, price: item.price, stock: item.stock },
  });

  return item;
}

async function updateFoodItem(id, data, actor) {
  const existing = await getFoodItemById(id);
  if (actor.role === 'VENDOR' && existing.vendorId !== actor.vendorId) {
    throw new ForbiddenError('Cannot modify another vendor food item');
  }

  const nextStock = data.stock !== undefined ? data.stock : existing.stock;
  const nextAvail =
    nextStock <= 0 ? false : data.isAvailable !== undefined ? data.isAvailable : existing.isAvailable;

  const updated = await foodRepo.update(id, {
    ...data,
    stock: nextStock,
    isAvailable: nextAvail,
  });

  if (data.stock !== undefined) {
    const db = getDb();
    const invRef = db.collection('inventory').doc(id);
    const invSnap = await invRef.get();
    if (invSnap.exists) {
      const inv = invSnap.data();
      const delta = nextStock - inv.stock;
      const history = inv.history || [];
      await invRef.update({
        stock: nextStock,
        foodName: updated.name,
        isLowStock: nextStock <= (updated.lowStockThreshold ?? 5),
        history: [
          ...history,
          { delta, newStock: nextStock, reason: 'Food item edited', actorId: actor.id, timestamp: new Date().toISOString() },
        ],
        updatedAt: new Date().toISOString(),
      });
    }
  }

  cache.invalidatePrefix('food:');
  emitFoodAvailabilityEvent(updated);
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'FOOD_ITEM_UPDATED',
    entityType: 'food_items',
    entityId: id,
    details: data,
  });
  return updated;
}

async function toggleAvailability(id, isAvailable, actor) {
  const existing = await getFoodItemById(id);
  if (actor.role === 'VENDOR' && existing.vendorId !== actor.vendorId) {
    throw new ForbiddenError('Cannot modify another vendor food item');
  }
  const finalAvail = existing.stock <= 0 ? false : Boolean(isAvailable);
  return updateFoodItem(id, { isAvailable: finalAvail }, actor);
}

async function deleteFoodItem(id, actor) {
  const existing = await getFoodItemById(id);
  if (actor.role === 'VENDOR' && existing.vendorId !== actor.vendorId) {
    throw new ForbiddenError('Cannot remove another vendor food item');
  }
  // Soft-remove from active menu so historical orders remain intact
  const updated = await foodRepo.update(id, { isAvailable: false, isArchived: true });
  cache.invalidatePrefix('food:');
  emitFoodAvailabilityEvent(updated);
  return updated;
}

module.exports = {
  listCategories,
  createCategory,
  updateCategory,
  listFoodItems,
  getFoodItemById,
  createFoodItem,
  updateFoodItem,
  toggleAvailability,
  deleteFoodItem,
};
