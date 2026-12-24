const { resolveFirebaseMode } = require('../config/firebase');
const { seedDatabase } = require('./seed');
const logger = require('./logger');

resolveFirebaseMode()
  .then(() => seedDatabase({ force: true }))
  .then((res) => {
    logger.info('Seed completed', res);
    process.exit(0);
  })
  .catch((err) => {
    logger.error('Seed failed', { error: err.message });
    process.exit(1);
  });
