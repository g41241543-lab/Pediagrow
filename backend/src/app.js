import cors from 'cors';
import express from 'express';
import {
  getMissingMidtransVars,
  getMissingSatuSehatVars,
  isFirebaseConfigured,
  loadConfig,
} from './config.js';
import { createMidtransOrderUpdater } from './firebase/firestoreClient.js';
import { createRequireAppKey } from './middleware/requireAppKey.js';
import { createSnapClientFactory } from './midtrans/midtransClient.js';
import { createMidtransRouter } from './midtrans/routes.js';
import { createSatuSehatRouter } from './satusehat/routes.js';
import { SatuSehatClient } from './satusehat/satusehatClient.js';
import { TokenManager } from './satusehat/tokenManager.js';

export function createApp(options = {}) {
  const config = options.config || loadConfig();
  const requireAppKey = createRequireAppKey(config.appApiKey);

  const satusehatClient =
    options.satusehatClient ||
    new SatuSehatClient(config.satusehat, new TokenManager(config.satusehat));

  const getSnapClient =
    options.getSnapClient || createSnapClientFactory(config.midtrans);

  const onMidtransNotification =
    options.onMidtransNotification ||
    createMidtransOrderUpdater({ firebaseConfig: config.firebase });

  const app = express();
  app.use(cors());
  app.use(express.json());

  app.get('/', (_req, res) => {
    res.json({
      ok: true,
      service: 'pediagrow-backend',
      message: 'Backend SATUSEHAT & Midtrans aktif',
    });
  });

  app.get('/health', (_req, res) => {
    res.json({
      ok: true,
      env: config.satusehat.envName,
      satusehat: {
        env: config.satusehat.envName,
        configured: getMissingSatuSehatVars(config.satusehat).length === 0,
      },
      midtrans: {
        isProduction: config.midtrans.isProduction,
        configured: getMissingMidtransVars(config.midtrans).length === 0,
      },
      firebase: {
        configured: isFirebaseConfigured(config.firebase),
      },
    });
  });

  // Route SATUSEHAT (di root agar kompatibel dengan SatuSehatService Flutter)
  app.use('/', createSatuSehatRouter({ client: satusehatClient, requireAppKey }));

  // Route Midtrans (di /midtrans agar kompatibel dengan MidtransService Flutter)
  app.use(
    '/midtrans',
    createMidtransRouter({
      midtransConfig: config.midtrans,
      getSnapClient,
      requireAppKey,
      onNotification: onMidtransNotification,
    })
  );

  app.use((_req, res) => {
    res.status(404).json({ error: 'Endpoint tidak ditemukan' });
  });

  return app;
}

const app = createApp();
export default app;
