require('dotenv').config();

const env = {
  port: Number(process.env.PORT || 4000),
  nodeEnv: process.env.NODE_ENV || 'development',
  jwtSecret: process.env.JWT_SECRET || 'elior-platos-assessment-secret-key',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '24h',
  dataMode: process.env.DATA_MODE || 'auto', // 'auto' | 'firebase' | 'local'
  corsOrigin: process.env.CORS_ORIGIN || '*',
  taxRate: Number(process.env.TAX_RATE || 0.05),
  firebaseProjectId: process.env.FIREBASE_PROJECT_ID || 'elior-platos-dev',
  firebaseServiceAccountPath: process.env.FIREBASE_SERVICE_ACCOUNT_PATH || '',
  firebaseStorageBucket:
    process.env.FIREBASE_STORAGE_BUCKET || `${process.env.FIREBASE_PROJECT_ID || 'elior-platos-dev'}.appspot.com`,
  pubsubEnabled: process.env.PUBSUB_ENABLED === 'true',
  pubsubTopic: process.env.GCP_PUBSUB_TOPIC || 'order-events',
  redisEnabled: process.env.REDIS_ENABLED === 'true',
  redisUrl: process.env.REDIS_URL || '',
};

module.exports = env;
