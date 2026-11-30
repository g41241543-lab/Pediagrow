import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import http from 'node:http';
import {
  assertMidtransConfigured,
  assertSatuSehatConfigured,
  loadConfig,
} from '../src/config.js';
import { createApp } from '../src/app.js';
import {
  createMidtransOrderUpdater,
  mapMidtransStatus,
} from '../src/firebase/firestoreClient.js';
import { SatuSehatClient } from '../src/satusehat/satusehatClient.js';
import { TokenManager } from '../src/satusehat/tokenManager.js';

// 1. Uji loadConfig & validasi
const testConfig = loadConfig({
  PORT: '3000',
  APP_API_KEY: 'secret-app-key',
  SATUSEHAT_ENV: 'staging',
  SATUSEHAT_CLIENT_ID: 'ss-id',
  SATUSEHAT_CLIENT_SECRET: 'ss-secret',
  SATUSEHAT_ORGANIZATION_ID: 'org-123',
  MIDTRANS_SERVER_KEY: 'SB-Mid-server-test',
  MIDTRANS_CLIENT_KEY: 'SB-Mid-client-test',
  MIDTRANS_IS_PRODUCTION: 'false',
});

assert.equal(testConfig.satusehat.authUrl, 'https://api-satusehat-stg.dto.kemkes.go.id/oauth2/v1');
assert.equal(testConfig.midtrans.isProduction, false);
assert.throws(
  () => assertSatuSehatConfigured(loadConfig({ SATUSEHAT_ENV: 'staging' }).satusehat),
  /Konfigurasi SATUSEHAT belum diisi/
);
assert.throws(
  () => assertMidtransConfigured(loadConfig({ SATUSEHAT_ENV: 'staging' }).midtrans),
  /Konfigurasi Midtrans belum diisi/
);

// 2. Uji TokenManager (deduplikasi token & retry 401)
let tokenCalls = 0;
let first401 = true;
const mockFetch = async (url, opts) => {
  const u = String(url);
  if (u.includes('/accesstoken')) {
    tokenCalls++;
    assert.match(opts.body, /client_id=ss-id/);
    return new Response(
      JSON.stringify({ access_token: `tok${tokenCalls}`, expires_in: '3599' }),
      { status: 200 }
    );
  }
  if (first401) {
    first401 = false;
    return new Response('{}', { status: 401 });
  }
  assert.equal(opts.headers.Authorization, 'Bearer tok2');
  assert.ok(u.includes('identifier=https%3A%2F%2Ffhir.kemkes.go.id%2Fid%2Fnik%7C3171010101900001'));
  return new Response(
    JSON.stringify({ resourceType: 'Bundle', total: 1, entry: [{ resource: { id: 'P10001' } }] }),
    { status: 200 }
  );
};

const tm = new TokenManager(testConfig.satusehat, mockFetch);
await Promise.all([tm.getToken(), tm.getToken(), tm.getToken()]);
assert.equal(tokenCalls, 1);

const ss = new SatuSehatClient(testConfig.satusehat, tm, mockFetch);
const bundle = await ss.searchPatientByNik('3171010101900001');
assert.equal(bundle.resourceType, 'Bundle');
assert.equal(tokenCalls, 2);

// 3. Uji HTTP endpoint gabungan pada satu server (SATUSEHAT + Midtrans)
const mockSnap = {
  async createTransaction(payload) {
    return {
      token: `snap-${payload.transaction_details.order_id}`,
      redirect_url: `https://app.sandbox.midtrans.com/snap/v2/vtweb/${payload.transaction_details.order_id}`,
    };
  },
  transaction: {
    async status(orderId) {
      return { order_id: orderId, transaction_status: 'pending' };
    },
  },
};

const recordedOrderWrites = [];
const mockDb = {
  collection(name) {
    assert.equal(name, 'orders');
    return {
      doc(docId) {
        return {
          async set(data, opts) {
            recordedOrderWrites.push({ docId, data, opts });
          },
        };
      },
    };
  },
};

assert.equal(mapMidtransStatus('settlement'), 'paid');
assert.equal(mapMidtransStatus('capture', 'accept'), 'paid');
assert.equal(mapMidtransStatus('capture', 'challenge'), 'pending');
assert.equal(mapMidtransStatus('expire'), 'failed');

const orderUpdater = createMidtransOrderUpdater({
  firebaseConfig: testConfig.firebase,
  getDb: () => mockDb,
  serverTimestamp: () => 'SERVER_TS',
});

const app = createApp({
  config: testConfig,
  satusehatClient: ss,
  getSnapClient: () => mockSnap,
  onMidtransNotification: orderUpdater,
});

const server = http.createServer(app);
await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
const { port } = server.address();
const baseUrl = `http://127.0.0.1:${port}`;

try {
  // GET /health
  const healthRes = await fetch(`${baseUrl}/health`);
  assert.equal(healthRes.status, 200);
  const healthJson = await healthRes.json();
  assert.equal(healthJson.ok, true);
  assert.equal(healthJson.satusehat.configured, true);
  assert.equal(healthJson.midtrans.configured, true);

  // GET /patients tanpa x-api-key -> 401
  const unauthRes = await fetch(`${baseUrl}/patients?nik=3171010101900001`);
  assert.equal(unauthRes.status, 401);

  // GET /patients dengan x-api-key -> 200
  const authRes = await fetch(`${baseUrl}/patients?nik=3171010101900001`, {
    headers: { 'x-api-key': 'secret-app-key' },
  });
  assert.equal(authRes.status, 200);
  const patientJson = await authRes.json();
  assert.equal(patientJson.entry[0].resource.id, 'P10001');

  // POST /midtrans/create-transaction tanpa x-api-key -> 401
  const unauthTxRes = await fetch(`${baseUrl}/midtrans/create-transaction`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ orderId: 'ORDER-TEST-1', amount: 35000 }),
  });
  assert.equal(unauthTxRes.status, 401);

  // GET /midtrans/status/:orderId tanpa x-api-key -> 401
  const unauthStatusRes = await fetch(`${baseUrl}/midtrans/status/ORDER-TEST-1`);
  assert.equal(unauthStatusRes.status, 401);

  // POST /midtrans/create-transaction validasi (dengan x-api-key) -> 400
  const badTxRes = await fetch(`${baseUrl}/midtrans/create-transaction`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': 'secret-app-key',
    },
    body: JSON.stringify({}),
  });
  assert.equal(badTxRes.status, 400);

  // POST /midtrans/create-transaction sukses -> 200
  const txRes = await fetch(`${baseUrl}/midtrans/create-transaction`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': 'secret-app-key',
    },
    body: JSON.stringify({
      orderId: 'ORDER-TEST-1',
      amount: 35000,
      customerName: 'Ibu Budi',
      customerEmail: 'budi@pediagrow.id',
    }),
  });
  assert.equal(txRes.status, 200);
  const txJson = await txRes.json();
  assert.equal(txJson.token, 'snap-ORDER-TEST-1');

  // GET /midtrans/status/:orderId (dengan x-api-key) -> 200
  const statusRes = await fetch(`${baseUrl}/midtrans/status/ORDER-TEST-1`, {
    headers: { 'x-api-key': 'secret-app-key' },
  });
  assert.equal(statusRes.status, 200);
  const statusJson = await statusRes.json();
  assert.equal(statusJson.transaction_status, 'pending');

  // POST /midtrans/notification signature salah -> 403
  const badNotif = await fetch(`${baseUrl}/midtrans/notification`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      order_id: 'ORDER-TEST-1',
      status_code: '200',
      gross_amount: '35000.00',
      signature_key: 'invalid',
      transaction_status: 'settlement',
    }),
  });
  assert.equal(badNotif.status, 403);

  // POST /midtrans/notification signature valid (tanpa x-api-key) -> 200 + sinkron Firestore
  const validSig = crypto
    .createHash('sha512')
    .update('ORDER-TEST-120035000.00SB-Mid-server-test')
    .digest('hex');
  const okNotif = await fetch(`${baseUrl}/midtrans/notification`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      order_id: 'ORDER-TEST-1',
      status_code: '200',
      gross_amount: '35000.00',
      signature_key: validSig,
      transaction_status: 'settlement',
      payment_type: 'qris',
    }),
  });
  assert.equal(okNotif.status, 200);
  const okNotifJson = await okNotif.json();
  assert.equal(okNotifJson.status, 'paid');
  assert.equal(okNotifJson.firestoreUpdated, true);
  assert.equal(recordedOrderWrites.length, 1);
  assert.equal(recordedOrderWrites[0].docId, 'ORDER-TEST-1');
  assert.equal(recordedOrderWrites[0].data.status, 'paid');
  assert.equal(recordedOrderWrites[0].data.paidAt, 'SERVER_TS');
  assert.deepEqual(recordedOrderWrites[0].opts, { merge: true });

  // POST /midtrans/notification tanpa Firebase terkonfigurasi -> tetap 200 tanpa crash
  const noDbUpdater = createMidtransOrderUpdater({ firebaseConfig: {} });
  const noDbRes = await noDbUpdater({
    order_id: 'ORDER-NODB',
    transaction_status: 'expire',
  });
  assert.equal(noDbRes.updated, false);
  assert.equal(noDbRes.status, 'failed');

  console.log('Semua tes unit & endpoint backend gabungan lulus!');
} finally {
  server.close();
}
