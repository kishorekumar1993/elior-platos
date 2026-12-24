const eventBus = require('../events/eventBus');
const cache = require('../utils/cache');
const logger = require('../utils/logger');

let registered = false;
const metrics = {
  ordersCreated: 0,
  ordersCompleted: 0,
  ordersRejected: 0,
  totalProcessedEvents: 0,
};

function registerAnalyticsConsumer() {
  if (registered) return;
  registered = true;

  eventBus.on('*', (evt) => {
    metrics.totalProcessedEvents += 1;
    if (evt.eventType === 'ORDER_CREATED') {
      metrics.ordersCreated += 1;
      cache.invalidatePrefix('reports:');
    } else if (evt.eventType === 'ORDER_STATUS_CHANGED') {
      if (evt.status === 'COMPLETED') metrics.ordersCompleted += 1;
      if (evt.status === 'REJECTED') metrics.ordersRejected += 1;
      cache.invalidatePrefix('reports:');
    }
    logger.info(`AnalyticsConsumer processed ${evt.eventType}`, { eventId: evt.eventId });
  });
}

function getAnalyticsMetrics() {
  return { ...metrics };
}

module.exports = {
  registerAnalyticsConsumer,
  getAnalyticsMetrics,
};
