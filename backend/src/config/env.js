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
  kafkaEnabled: process.env.KAFKA_ENABLED === 'true',
  kafkaBrokers: (process.env.KAFKA_BROKERS || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean),
  kafkaClientId: process.env.KAFKA_CLIENT_ID || 'elior-platos-backend',
  kafkaTopic: process.env.KAFKA_TOPIC || 'elior-platos-order-events',
  kafkaGroupId: process.env.KAFKA_GROUP_ID || 'elior-platos-consumers',
  kafkaSsl: process.env.KAFKA_SSL === 'true',
  kafkaUsername: process.env.KAFKA_USERNAME || '',
  kafkaPassword: process.env.KAFKA_PASSWORD || '',
  redisEnabled: process.env.REDIS_ENABLED === 'true',
  redisUrl: process.env.REDIS_URL || '',
};

module.exports = env;
