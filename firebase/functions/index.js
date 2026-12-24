const { onRequest } = require('firebase-functions/v2/https');
const { app, initApp } = require('../../backend/src/app');

let readyPromise = null;

exports.api = onRequest(
  {
    region: 'asia-south1',
    memory: '512MiB',
    timeoutSeconds: 60,
    cors: true,
  },
  async (req, res) => {
    if (!readyPromise) {
      readyPromise = initApp({ seed: true });
    }
    await readyPromise;
    return app(req, res);
  }
);
