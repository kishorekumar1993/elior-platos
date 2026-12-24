const http = require('http');
const env = require('./config/env');
const { app, initApp } = require('./app');
const { initSocketServer } = require('./sockets/socketServer');
const logger = require('./utils/logger');

async function bootstrap() {
  await initApp({ seed: true });
  const server = http.createServer(app);
  initSocketServer(server, env.corsOrigin);

  server.listen(env.port, () => {
    logger.info(`ELIOR PLATOS Backend listening on http://localhost:${env.port}`);
    logger.info(`Swagger API Docs available at http://localhost:${env.port}/api-docs`);
  });
}

bootstrap().catch((err) => {
  logger.error('Failed to start backend server', { error: err.message });
  process.exit(1);
});
