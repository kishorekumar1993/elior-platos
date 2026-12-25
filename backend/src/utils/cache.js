const Redis = require('ioredis');
const env = require('../config/env');
const logger = require('../utils/logger');

class CacheService {
  constructor() {
    this.store = new Map();
    this.defaultTtlMs = 30 * 1000;
    this.redis = null;
    this.redisConnected = false;
  }

  async connectRedis() {
    if (!env.redisEnabled || !env.redisUrl || this.redis) return false;
    try {
      const client = new Redis(env.redisUrl, {
        lazyConnect: true,
        maxRetriesPerRequest: 1,
        enableOfflineQueue: false,
      });

      client.on('error', (err) => {
        this.redisConnected = false;
        logger.warn('Redis error (using L1 memory fallback)', { error: err.message });
      });

      client.on('ready', () => {
        this.redisConnected = true;
        logger.info('Redis connected successfully');
      });

      await client.connect();
      this.redis = client;
      this.redisConnected = true;
      return true;
    } catch (err) {
      this.redisConnected = false;
      logger.warn('Redis connection failed, falling back to in-memory cache', { error: err.message });
      return false;
    }
  }

  isRedisActive() {
    return Boolean(this.redis && this.redisConnected);
  }

  get(key) {
    const entry = this.store.get(key);
    if (!entry) return null;
    if (Date.now() > entry.expiresAt) {
      this.store.delete(key);
      return null;
    }
    return entry.value;
  }

  async getAsync(key) {
    const local = this.get(key);
    if (local !== null) return local;
    if (!this.isRedisActive()) return null;
    try {
      const raw = await this.redis.get(key);
      if (!raw) return null;
      const parsed = JSON.parse(raw);
      this.store.set(key, {
        value: parsed,
        expiresAt: Date.now() + this.defaultTtlMs,
        provider: 'redis',
      });
      return parsed;
    } catch {
      return null;
    }
  }

  set(key, value, ttlMs = this.defaultTtlMs) {
    this.store.set(key, {
      value,
      expiresAt: Date.now() + ttlMs,
      provider: this.isRedisActive() ? 'redis' : 'memory',
    });

    if (this.isRedisActive()) {
      this.redis.set(key, JSON.stringify(value), 'PX', ttlMs).catch((err) => {
        logger.warn('Redis set failed', { key, error: err.message });
      });
    }
  }

  invalidatePrefix(prefix) {
    for (const key of this.store.keys()) {
      if (key.startsWith(prefix)) {
        this.store.delete(key);
      }
    }

    if (this.isRedisActive()) {
      this.redis
        .keys(`${prefix}*`)
        .then((keys) => (keys.length > 0 ? this.redis.del(...keys) : null))
        .catch((err) => logger.warn('Redis invalidatePrefix failed', { prefix, error: err.message }));
    }
  }

  clear() {
    this.store.clear();
    if (this.isRedisActive()) {
      this.redis.flushdb().catch((err) => logger.warn('Redis flushdb failed', { error: err.message }));
    }
  }

  async disconnect() {
    if (this.redis) {
      await this.redis.quit().catch(() => {});
      this.redis = null;
      this.redisConnected = false;
    }
  }
}

module.exports = new CacheService();
