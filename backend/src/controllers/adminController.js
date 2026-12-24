const adminService = require('../services/adminService');
const reportService = require('../services/reportService');
const eventBus = require('../events/eventBus');
const { getAnalyticsMetrics } = require('../consumers/analyticsConsumer');

const asyncHandler = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

// Users / Employees
const listUsers = asyncHandler(async (req, res) => {
  const data = await adminService.listUsers({ role: req.query.role, search: req.query.search });
  res.json({ success: true, data });
});

const createEmployee = asyncHandler(async (req, res) => {
  const data = await adminService.createEmployee(req.body, req.user);
  res.status(201).json({ success: true, message: 'Employee created', data });
});

const updateUser = asyncHandler(async (req, res) => {
  const data = await adminService.updateUser(req.params.id, req.body, req.user);
  res.json({ success: true, message: 'User updated', data });
});

const updateProfile = asyncHandler(async (req, res) => {
  const { name, phone, department, officeLocation, cafeteriaId } = req.body;
  const data = await adminService.updateUser(
    req.user.id,
    {
      ...(name ? { name } : {}),
      ...(phone ? { phone } : {}),
      ...(department ? { department } : {}),
      ...(officeLocation ? { officeLocation } : {}),
      ...(cafeteriaId ? { cafeteriaId } : {}),
    },
    req.user
  );
  res.json({ success: true, message: 'Profile updated', data });
});

// Roles & Permissions
const listRoles = asyncHandler(async (_req, res) => {
  const data = await adminService.listRoles();
  res.json({ success: true, data });
});

const updateRolePermissions = asyncHandler(async (req, res) => {
  const data = await adminService.updateRolePermissions(req.params.roleName, req.body.permissions, req.user);
  res.json({ success: true, message: 'Role permissions updated', data });
});

// Audit & Events
const listAuditLogs = asyncHandler(async (req, res) => {
  const data = await adminService.listAuditLogs(Number(req.query.limit || 100));
  res.json({ success: true, data });
});

const listPubSubEvents = asyncHandler(async (_req, res) => {
  res.json({
    success: true,
    data: {
      metrics: getAnalyticsMetrics(),
      recentEvents: eventBus.getRecentEvents(),
    },
  });
});

// Notifications
const listNotifications = asyncHandler(async (req, res) => {
  const data = await adminService.listNotifications(req.user.id);
  res.json({ success: true, data });
});

const markNotificationRead = asyncHandler(async (req, res) => {
  const data = await adminService.markNotificationRead(req.params.id, req.user.id);
  res.json({ success: true, data });
});

// Reports
const getReportsOverview = asyncHandler(async (req, res) => {
  const data = await reportService.getReportsOverview(req.user, req.query);
  res.json({ success: true, data });
});

const exportReportsCsv = asyncHandler(async (req, res) => {
  const csv = await reportService.exportOrdersCsv(req.user);
  res.setHeader('Content-Type', 'text/csv');
  res.setHeader('Content-Disposition', 'attachment; filename="elior-platos-orders-report.csv"');
  res.send(csv);
});

module.exports = {
  listUsers,
  createEmployee,
  updateUser,
  updateProfile,
  listRoles,
  updateRolePermissions,
  listAuditLogs,
  listPubSubEvents,
  listNotifications,
  markNotificationRead,
  getReportsOverview,
  exportReportsCsv,
};
