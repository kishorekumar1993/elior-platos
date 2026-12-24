const { getDb } = require('../repositories/firestoreClient');
const cache = require('../utils/cache');

async function getReportsOverview(actor, filters = {}) {
  const scopeKey =
    actor.role === 'VENDOR' ? `vendor:${actor.vendorId}` : `admin:${filters.vendorId || 'all'}:${filters.cafeteriaId || 'all'}`;
  const cacheKey = `reports:overview:${scopeKey}`;
  const cached = cache.get(cacheKey);
  if (cached) return cached;

  const db = getDb();
  let ordersQuery = db.collection('orders');
  if (actor.role === 'VENDOR') {
    ordersQuery = ordersQuery.where('vendorId', '==', actor.vendorId);
  } else if (filters.vendorId) {
    ordersQuery = ordersQuery.where('vendorId', '==', filters.vendorId);
  }
  const ordersSnap = await ordersQuery.get();
  let orders = ordersSnap.docs.map((d) => ({ id: d.id, ...d.data() }));
  if (filters.cafeteriaId) {
    orders = orders.filter((o) => o.cafeteriaId === filters.cafeteriaId);
  }

  const usersSnap = await db.collection('users').get();
  const vendorsSnap = await db.collection('vendors').get();
  const cafsSnap = await db.collection('cafeterias').get();
  const foodSnap = await db.collection('food_items').get();

  const employeesCount = usersSnap.docs.filter((d) => d.data().role === 'EMPLOYEE').length;
  const activeVendorsCount = vendorsSnap.docs.filter((d) => d.data().status === 'ACTIVE').length;
  const cafeteriasCount = cafsSnap.size;
  const foodItemsCount = foodSnap.docs.filter((d) => !d.data().isArchived).length;

  const statusCounts = {
    NEW: 0,
    ACCEPTED: 0,
    PREPARING: 0,
    'READY FOR PICKUP': 0,
    COMPLETED: 0,
    REJECTED: 0,
    CANCELLED: 0,
  };

  let totalSales = 0;
  let completedSales = 0;
  const vendorSalesMap = {};
  const cafeteriaSalesMap = {};
  const foodPopularityMap = {};
  const dailySalesMap = {};

  for (const order of orders) {
    if (statusCounts[order.status] !== undefined) {
      statusCounts[order.status] += 1;
    }
    const isPaidNonRejected = order.paymentStatus === 'SUCCESS' && !['REJECTED', 'CANCELLED'].includes(order.status);
    if (isPaidNonRejected) {
      totalSales += Number(order.totalAmount || 0);
      if (order.status === 'COMPLETED') {
        completedSales += Number(order.totalAmount || 0);
      }
      const vName = order.vendorName || order.vendorId;
      vendorSalesMap[vName] = (vendorSalesMap[vName] || 0) + Number(order.totalAmount || 0);

      const cName = order.cafeteriaName || order.cafeteriaId;
      cafeteriaSalesMap[cName] = (cafeteriaSalesMap[cName] || 0) + Number(order.totalAmount || 0);

      const dayKey = (order.createdAt || '').slice(0, 10) || 'Today';
      if (!dailySalesMap[dayKey]) dailySalesMap[dayKey] = { date: dayKey, sales: 0, orders: 0 };
      dailySalesMap[dayKey].sales = Number((dailySalesMap[dayKey].sales + Number(order.totalAmount || 0)).toFixed(2));
      dailySalesMap[dayKey].orders += 1;

      for (const item of order.items || []) {
        if (!foodPopularityMap[item.name]) {
          foodPopularityMap[item.name] = { name: item.name, quantity: 0, revenue: 0 };
        }
        foodPopularityMap[item.name].quantity += item.quantity;
        foodPopularityMap[item.name].revenue = Number(
          (foodPopularityMap[item.name].revenue + Number(item.lineTotal || 0)).toFixed(2)
        );
      }
    }
  }

  const todayPrefix = new Date().toISOString().slice(0, 10);
  const todayOrders = orders.filter((o) => (o.createdAt || '').startsWith(todayPrefix));
  const pendingOrdersCount = orders.filter((o) =>
    ['NEW', 'ACCEPTED', 'PREPARING', 'READY FOR PICKUP'].includes(o.status)
  ).length;

  const result = {
    kpis: {
      totalEmployees: employeesCount,
      activeVendors: activeVendorsCount,
      totalCafeterias: cafeteriasCount,
      totalFoodItems: foodItemsCount,
      totalOrders: orders.length,
      ordersToday: todayOrders.length,
      pendingOrders: pendingOrdersCount,
      completedOrders: statusCounts.COMPLETED,
      rejectedOrders: statusCounts.REJECTED,
      cancelledOrders: statusCounts.CANCELLED,
      totalSales: Number(totalSales.toFixed(2)),
      completedSales: Number(completedSales.toFixed(2)),
    },
    statusCounts,
    vendorWiseSales: Object.entries(vendorSalesMap).map(([name, sales]) => ({ name, sales: Number(sales.toFixed(2)) })),
    cafeteriaWiseSales: Object.entries(cafeteriaSalesMap).map(([name, sales]) => ({
      name,
      sales: Number(sales.toFixed(2)),
    })),
    popularFoodItems: Object.values(foodPopularityMap)
      .sort((a, b) => b.quantity - a.quantity)
      .slice(0, 8),
    dailySales: Object.values(dailySalesMap).sort((a, b) => a.date.localeCompare(b.date)),
  };

  cache.set(cacheKey, result, 15 * 1000);
  return result;
}

async function exportOrdersCsv(actor) {
  const db = getDb();
  let query = db.collection('orders');
  if (actor.role === 'VENDOR') {
    query = query.where('vendorId', '==', actor.vendorId);
  }
  const snap = await query.get();
  const orders = snap.docs.map((d) => ({ id: d.id, ...d.data() }));

  const header = ['OrderID', 'EmployeeID', 'EmployeeName', 'Cafeteria', 'Vendor', 'Status', 'PaymentStatus', 'TotalAmount', 'PickupSlot', 'CreatedAt'];
  const rows = orders.map((o) =>
    [
      o.id,
      o.employeeId || '',
      `"${(o.employeeName || '').replace(/"/g, '""')}"`,
      `"${(o.cafeteriaName || o.cafeteriaId || '').replace(/"/g, '""')}"`,
      `"${(o.vendorName || o.vendorId || '').replace(/"/g, '""')}"`,
      o.status,
      o.paymentStatus,
      o.totalAmount,
      o.pickupSlot || '',
      o.createdAt,
    ].join(',')
  );
  return [header.join(','), ...rows].join('\n');
}

module.exports = {
  getReportsOverview,
  exportOrdersCsv,
};
