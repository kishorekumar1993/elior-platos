const cafeteriaService = require('../services/cafeteriaService');
const catalogService = require('../services/catalogService');
const vendorService = require('../services/vendorService');

const asyncHandler = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

// Cafeterias
const listCafeterias = asyncHandler(async (req, res) => {
  const onlyActive = req.user?.role === 'EMPLOYEE';
  const data = await cafeteriaService.listCafeterias({ onlyActive });
  res.json({ success: true, data });
});

const getCafeteria = asyncHandler(async (req, res) => {
  const data = await cafeteriaService.getCafeteriaById(req.params.id);
  res.json({ success: true, data });
});

const createCafeteria = asyncHandler(async (req, res) => {
  const data = await cafeteriaService.createCafeteria(req.body, req.user);
  res.status(201).json({ success: true, message: 'Cafeteria created', data });
});

const updateCafeteria = asyncHandler(async (req, res) => {
  const data = await cafeteriaService.updateCafeteria(req.params.id, req.body, req.user);
  res.json({ success: true, message: 'Cafeteria updated', data });
});

// Categories
const listCategories = asyncHandler(async (req, res) => {
  const onlyActive = req.user?.role === 'EMPLOYEE';
  const data = await catalogService.listCategories({ onlyActive });
  res.json({ success: true, data });
});

const createCategory = asyncHandler(async (req, res) => {
  const data = await catalogService.createCategory(req.body, req.user);
  res.status(201).json({ success: true, message: 'Category created', data });
});

const updateCategory = asyncHandler(async (req, res) => {
  const data = await catalogService.updateCategory(req.params.id, req.body, req.user);
  res.json({ success: true, message: 'Category updated', data });
});

// Food Items
const listFoodItems = asyncHandler(async (req, res) => {
  const { cafeteriaId, vendorId, categoryId, onlyAvailable, search } = req.query;
  const scopedVendorId = req.user?.role === 'VENDOR' ? req.user.vendorId : vendorId;
  const data = await catalogService.listFoodItems({
    cafeteriaId,
    vendorId: scopedVendorId,
    categoryId,
    onlyAvailable: req.user?.role === 'EMPLOYEE' ? onlyAvailable : onlyAvailable,
    search,
  });
  res.json({ success: true, data: data.filter((i) => !i.isArchived) });
});

const getFoodItem = asyncHandler(async (req, res) => {
  const data = await catalogService.getFoodItemById(req.params.id);
  res.json({ success: true, data });
});

const createFoodItem = asyncHandler(async (req, res) => {
  const data = await catalogService.createFoodItem(req.body, req.user);
  res.status(201).json({ success: true, message: 'Food item created', data });
});

const updateFoodItem = asyncHandler(async (req, res) => {
  const data = await catalogService.updateFoodItem(req.params.id, req.body, req.user);
  res.json({ success: true, message: 'Food item updated', data });
});

const toggleAvailability = asyncHandler(async (req, res) => {
  const data = await catalogService.toggleAvailability(req.params.id, req.body.isAvailable, req.user);
  res.json({ success: true, message: 'Availability updated', data });
});

const deleteFoodItem = asyncHandler(async (req, res) => {
  const data = await catalogService.deleteFoodItem(req.params.id, req.user);
  res.json({ success: true, message: 'Food item removed from active menu', data });
});

// Vendors CRUD
const listVendors = asyncHandler(async (req, res) => {
  const data = await vendorService.listVendors({ cafeteriaId: req.query.cafeteriaId });
  res.json({ success: true, data });
});

const createVendor = asyncHandler(async (req, res) => {
  const data = await vendorService.createVendor(req.body, req.user);
  res.status(201).json({ success: true, message: 'Vendor created', data });
});

const updateVendor = asyncHandler(async (req, res) => {
  const data = await vendorService.updateVendor(req.params.id, req.body, req.user);
  res.json({ success: true, message: 'Vendor updated', data });
});

const approveVendor = asyncHandler(async (req, res) => {
  const data = await vendorService.setVendorApproval(req.params.id, 'APPROVED', req.user);
  res.json({ success: true, message: 'Vendor approved', data });
});

const rejectVendor = asyncHandler(async (req, res) => {
  const data = await vendorService.setVendorApproval(req.params.id, 'REJECTED', req.user);
  res.json({ success: true, message: 'Vendor application rejected', data });
});

module.exports = {
  listCafeterias,
  getCafeteria,
  createCafeteria,
  updateCafeteria,
  listCategories,
  createCategory,
  updateCategory,
  listFoodItems,
  getFoodItem,
  createFoodItem,
  updateFoodItem,
  toggleAvailability,
  deleteFoodItem,
  listVendors,
  createVendor,
  updateVendor,
  approveVendor,
  rejectVendor,
};
