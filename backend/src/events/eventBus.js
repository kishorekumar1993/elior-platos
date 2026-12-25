const EventEmitter = require('events');
const { v4: uuidv4 } = require('uuid');
const env = require('../config/env');
const logger = require('../utils/logger');
const { publishToKafka, isKafkaActive } = require('./kafkaClient');

class PlatosEventBus extends EventEmitter {
  constructor() {
    super();
    this.eventLog = [];
  }

  recordEvent(event) {
    this.eventLog.unshift(event);
    if (this.eventLog.length > 100) {
      this.eventLog.pop();
    }
  }

  async publish(eventType, payload) {
    const event = {
      eventId: `EVT-${uuidv4().slice(0, 8).toUpperCase()}`,
      eventType,
      ...payload,
      timestamp: new Date().toISOString(),
    };

    this.recordEvent(event);

    if (env.pubsubEnabled) {
      logger.info(`[Pub/Sub Topic: ${env.pubsubTopic}] Published ${eventType}`, { eventId: event.eventId });
    }

    if (isKafkaActive()) {
      publishToKafka(event).catch(() => {});
    }

    // Emit locally to consumers (NotificationConsumer, AnalyticsConsumer)
    this.emit(eventType, event);
    this.emit('*', event);
    return event;
  }

  getRecentEvents() {
    return this.eventLog;
  }
}

module.exports = new PlatosEventBus();
