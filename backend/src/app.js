const path = require('path');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const swaggerUi = require('swagger-ui-express');

const env = require('./config/env');
const { resolveFirebaseMode, isFirebaseActive } = require('./config/firebase');
const openApiSpec = require('./config/swagger');
const { apiLimiter } = require('./middleware/rateLimiter');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');
const { registerNotificationConsumer } = require('./consumers/notificationConsumer');
const { registerAnalyticsConsumer } = require('./consumers/analyticsConsumer');
const { initKafka, isKafkaActive } = require('./events/kafkaClient');
const cache = require('./utils/cache');
const logger = require('./utils/logger');
const { seedDatabase } = require('./utils/seed');

const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');
const cafeteriaRoutes = require('./routes/cafeteriaRoutes');
const vendorRoutes = require('./routes/vendorRoutes');
const categoryRoutes = require('./routes/categoryRoutes');
const foodItemRoutes = require('./routes/foodItemRoutes');
const cartRoutes = require('./routes/cartRoutes');
const orderRoutes = require('./routes/orderRoutes');
const inventoryRoutes = require('./routes/inventoryRoutes');
const paymentRoutes = require('./routes/paymentRoutes');
const notificationRoutes = require('./routes/notificationRoutes');
const reportRoutes = require('./routes/reportRoutes');
const adminRoutes = require('./routes/adminRoutes');
const uploadRoutes = require('./routes/uploadRoutes');

const app = express();

app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors({ origin: env.corsOrigin }));
app.use(express.json({ limit: '2mb' }));
if (env.nodeEnv !== 'test') {
  app.use(morgan('dev'));
}
app.use('/uploads', express.static(path.resolve(process.cwd(), 'uploads')));
app.use('/api', apiLimiter);

app.get('/', (_req, res) => {
  res.json({
    success: true,
    service: 'ELIOR PLATOS API',
    docs: '/api-docs',
    health: '/health',
  });
});

app.get('/health', (_req, res) => {
  res.json({
    success: true,
    service: 'elior-platos-backend',
    dataMode: env.dataMode,
    firebaseActive: isFirebaseActive(),
    redisActive: cache.isRedisActive(),
    kafkaActive: isKafkaActive(),
    storageProvider: isFirebaseActive() ? 'firebase-firestore' : 'local-firestore-compatible',
    timestamp: new Date().toISOString(),
  });
});

app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(openApiSpec));
app.get('/api-docs.json', (_req, res) => res.json(openApiSpec));

app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);
app.use('/api/cafeterias', cafeteriaRoutes);
app.use('/api/vendors', vendorRoutes);
app.use('/api/categories', categoryRoutes);
app.use('/api/food-items', foodItemRoutes);
app.use('/api/cart', cartRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/payments', paymentRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/reports', reportRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/uploads', uploadRoutes);

app.use(notFoundHandler);
app.use(errorHandler);

let initialized = false;
async function initApp({ seed = true } = {}) {
  await resolveFirebaseMode();
  await cache.connectRedis();
  await initKafka((evt) => {
    logger.info(`[Kafka Topic: ${env.kafkaTopic}] Consumed ${evt.eventType}`, { eventId: evt.eventId });
  });
  if (!initialized) {
    registerNotificationConsumer();
    registerAnalyticsConsumer();
    initialized = true;
  }
  if (seed) {
    await seedDatabase({ force: false });
  }
}

module.exports = {
  app,
  initApp,
};
