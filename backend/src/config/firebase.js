const fs = require('fs');
const net = require('net');
const path = require('path');
const admin = require('firebase-admin');
const env = require('./env');
const logger = require('../utils/logger');

let firebaseInitialized = false;
let firebaseModeResolved = false;
let firebaseActive = false;

function checkTcpOpen(hostPort, timeoutMs = 400) {
  return new Promise((resolve) => {
    const [host, portStr] = String(hostPort).split(':');
    const port = Number(portStr);
    if (!host || !port) return resolve(false);
    const socket = new net.Socket();
    let settled = false;
    const finish = (ok) => {
      if (settled) return;
      settled = true;
      socket.destroy();
      resolve(ok);
    };
    socket.setTimeout(timeoutMs);
    socket.on('connect', () => finish(true));
    socket.on('timeout', () => finish(false));
    socket.on('error', () => finish(false));
    socket.connect(port, host);
  });
}

async function resolveFirebaseMode() {
  if (firebaseModeResolved) return firebaseActive;
  firebaseModeResolved = true;

  if (env.nodeEnv === 'test' && env.dataMode !== 'firebase') {
    firebaseActive = false;
    return false;
  }

  if (env.dataMode === 'local') {
    firebaseActive = false;
    return false;
  }

  const hasEnvJson = Boolean((process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '').trim());
  const serviceAccountAbs = env.firebaseServiceAccountPath
    ? path.resolve(process.cwd(), env.firebaseServiceAccountPath)
    : '';
  const hasServiceAccount = hasEnvJson || Boolean(serviceAccountAbs && fs.existsSync(serviceAccountAbs));

  let emulatorReachable = false;
  if (process.env.FIRESTORE_EMULATOR_HOST) {
    emulatorReachable = await checkTcpOpen(process.env.FIRESTORE_EMULATOR_HOST);
  }
  const isCloudManaged = Boolean(process.env.K_SERVICE || process.env.FUNCTION_TARGET || process.env.GOOGLE_CLOUD_PROJECT);

  if (env.dataMode === 'firebase' || hasServiceAccount || emulatorReachable || isCloudManaged) {
    initFirebase({ force: true, serviceAccountAbs, hasServiceAccount });
    firebaseActive = firebaseInitialized;
  } else {
    firebaseActive = false;
    logger.info(
      'Running in Local Firestore-Compatible Mode (start Firebase Emulator or add serviceAccountKey.json for Firebase)'
    );
  }

  return firebaseActive;
}

function initFirebase({ force = false, serviceAccountAbs = '', hasServiceAccount = false } = {}) {
  if (env.nodeEnv === 'test' && env.dataMode !== 'firebase') {
    return admin;
  }
  if (firebaseInitialized) return admin;
  if (admin.apps.length > 0) {
    firebaseInitialized = true;
    return admin;
  }

  const envJson = (process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '').trim();
  const resolvedPath =
    serviceAccountAbs ||
    (env.firebaseServiceAccountPath ? path.resolve(process.cwd(), env.firebaseServiceAccountPath) : '');
  const saExists = hasServiceAccount || Boolean(resolvedPath && fs.existsSync(resolvedPath));

  if (envJson) {
    const decodedJson = envJson.startsWith('{')
      ? envJson
      : Buffer.from(envJson, 'base64').toString('utf8');
    const serviceAccount = JSON.parse(decodedJson);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
      projectId: serviceAccount.project_id || env.firebaseProjectId,
      storageBucket: env.firebaseStorageBucket,
    });
    firebaseInitialized = true;
    firebaseActive = true;
    logger.info('Firebase Admin SDK initialized from FIREBASE_SERVICE_ACCOUNT_JSON');
  } else if (saExists) {
    const raw = fs.readFileSync(resolvedPath, 'utf8').trim();
    if (!raw) {
      throw new Error(`Service account file is empty: ${resolvedPath}. Paste the Firebase private key JSON or switch DATA_MODE=auto.`);
    }
    const serviceAccount = JSON.parse(raw);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
      projectId: serviceAccount.project_id || env.firebaseProjectId,
      storageBucket: env.firebaseStorageBucket,
    });
    firebaseInitialized = true;
    firebaseActive = true;
    logger.info('Firebase Admin SDK initialized with service account');
  } else if (force || env.dataMode === 'firebase') {
    admin.initializeApp({
      projectId: env.firebaseProjectId,
      storageBucket: env.firebaseStorageBucket,
    });
    firebaseInitialized = true;
    firebaseActive = true;
    logger.info(`Firebase Admin SDK initialized (project: ${env.firebaseProjectId})`);
  }

  return admin;
}

function isFirebaseActive() {
  return firebaseActive && firebaseInitialized;
}

async function syncFirebaseAuthUser({ uid, email, password, displayName, disabled = false, customClaims = {} }) {
  if (!isFirebaseActive()) return { synced: false, reason: 'local_mode' };
  try {
    try {
      await admin.auth().getUser(uid);
      await admin.auth().updateUser(uid, {
        email,
        displayName,
        disabled,
        ...(password ? { password } : {}),
      });
    } catch (err) {
      if (err.code === 'auth/user-not-found') {
        await admin.auth().createUser({
          uid,
          email,
          password: password || 'Elior@1234',
          displayName,
          disabled,
        });
      } else {
        throw err;
      }
    }
    await admin.auth().setCustomUserClaims(uid, customClaims);
    return { synced: true, uid };
  } catch (err) {
    logger.warn(`Firebase Auth sync skipped for ${uid}`, { error: err.message });
    return { synced: false, error: err.message };
  }
}

async function uploadFoodImage({ buffer, filename, mimetype, vendorId }) {
  const safeName = `${Date.now()}-${filename.replace(/[^a-zA-Z0-9._-]/g, '_')}`;
  const destination = `food-images/${vendorId || 'shared'}/${safeName}`;

  if (isFirebaseActive()) {
    try {
      const bucket = admin.storage().bucket();
      const file = bucket.file(destination);
      await file.save(buffer, {
        metadata: { contentType: mimetype },
        resumable: false,
      });

      if (process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
        const host = process.env.FIREBASE_STORAGE_EMULATOR_HOST;
        const encoded = encodeURIComponent(destination);
        return {
          provider: 'firebase-storage-emulator',
          path: destination,
          url: `http://${host}/v0/b/${bucket.name}/o/${encoded}?alt=media`,
        };
      }

      const [signedUrl] = await file.getSignedUrl({
        action: 'read',
        expires: '01-01-2035',
      });
      return {
        provider: 'firebase-storage',
        path: destination,
        url: signedUrl,
      };
    } catch (err) {
      logger.warn('Firebase Storage upload failed, falling back to local disk', { error: err.message });
    }
  }

  const uploadDir = path.resolve(process.cwd(), 'uploads', 'food-images', vendorId || 'shared');
  fs.mkdirSync(uploadDir, { recursive: true });
  fs.writeFileSync(path.join(uploadDir, safeName), buffer);
  return {
    provider: 'local-uploads',
    path: destination,
    url: `/uploads/food-images/${vendorId || 'shared'}/${safeName}`,
  };
}

async function sendPushNotification({ tokens = [], title, body, data = {} }) {
  if (!tokens || tokens.length === 0) {
    return { sent: false, reason: 'no_tokens' };
  }
  if (!isFirebaseActive()) {
    logger.info(`[FCM Simulated] To ${tokens.length} device(s): "${title}" - ${body}`);
    return { sent: true, simulated: true, count: tokens.length };
  }
  try {
    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: { title, body },
      data: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)])),
    });
    return { sent: true, successCount: response.successCount, failureCount: response.failureCount };
  } catch (err) {
    logger.warn('FCM send failed gracefully', { error: err.message });
    return { sent: false, error: err.message };
  }
}

module.exports = {
  resolveFirebaseMode,
  initFirebase,
  isFirebaseActive,
  syncFirebaseAuthUser,
  uploadFoodImage,
  sendPushNotification,
  admin,
};
