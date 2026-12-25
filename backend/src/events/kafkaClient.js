const { Kafka, logLevel } = require('kafkajs');
const env = require('../config/env');
const logger = require('../utils/logger');

let producer = null;
let consumer = null;
let kafkaActive = false;

function buildKafkaConfig() {
  const cfg = {
    clientId: env.kafkaClientId,
    brokers: env.kafkaBrokers,
    logLevel: logLevel.WARN,
  };
  if (env.kafkaSsl) {
    cfg.ssl = true;
  }
  if (env.kafkaUsername && env.kafkaPassword) {
    cfg.sasl = {
      mechanism: 'scram-sha-256',
      username: env.kafkaUsername,
      password: env.kafkaPassword,
    };
  }
  return cfg;
}

async function initKafka(onMessage) {
  if (!env.kafkaEnabled || env.kafkaBrokers.length === 0 || kafkaActive) {
    return false;
  }
  try {
    const kafka = new Kafka(buildKafkaConfig());
    producer = kafka.producer();
    await producer.connect();

    consumer = kafka.consumer({ groupId: env.kafkaGroupId });
    await consumer.connect();
    await consumer.subscribe({ topic: env.kafkaTopic, fromBeginning: false });

    await consumer.run({
      eachMessage: async ({ message }) => {
        if (!message.value) return;
        try {
          const evt = JSON.parse(message.value.toString());
          if (typeof onMessage === 'function') {
            onMessage(evt);
          }
        } catch (err) {
          logger.warn('Failed to parse Kafka message', { error: err.message });
        }
      },
    });

    kafkaActive = true;
    logger.info('Kafka producer & consumer connected', {
      brokers: env.kafkaBrokers,
      topic: env.kafkaTopic,
    });
    return true;
  } catch (err) {
    kafkaActive = false;
    logger.warn('Kafka connection failed, continuing with in-process EventBus', { error: err.message });
    return false;
  }
}

async function publishToKafka(event) {
  if (!kafkaActive || !producer) return false;
  try {
    await producer.send({
      topic: env.kafkaTopic,
      messages: [
        {
          key: String(event.orderId || event.eventId || 'event'),
          value: JSON.stringify(event),
        },
      ],
    });
    return true;
  } catch (err) {
    logger.warn('Kafka publish failed', { error: err.message, eventType: event.eventType });
    return false;
  }
}

function isKafkaActive() {
  return kafkaActive;
}

async function disconnectKafka() {
  kafkaActive = false;
  if (consumer) {
    await consumer.disconnect().catch(() => {});
    consumer = null;
  }
  if (producer) {
    await producer.disconnect().catch(() => {});
    producer = null;
  }
}

module.exports = {
  initKafka,
  publishToKafka,
  isKafkaActive,
  disconnectKafka,
};
