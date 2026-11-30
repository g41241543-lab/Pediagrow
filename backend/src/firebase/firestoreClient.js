import { applicationDefault, cert, getApps, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { isFirebaseConfigured } from '../config.js';

let cachedDb;

function resolveCredential(firebaseConfig) {
  if (firebaseConfig.serviceAccountJson) {
    const parsed = JSON.parse(firebaseConfig.serviceAccountJson);
    if (parsed.private_key) {
      parsed.private_key = String(parsed.private_key).replace(/\\n/g, '\n');
    }
    return cert(parsed);
  }

  if (
    firebaseConfig.projectId &&
    firebaseConfig.clientEmail &&
    firebaseConfig.privateKey
  ) {
    return cert({
      projectId: firebaseConfig.projectId,
      clientEmail: firebaseConfig.clientEmail,
      privateKey: firebaseConfig.privateKey,
    });
  }

  if (firebaseConfig.useApplicationDefault) {
    return applicationDefault();
  }

  return null;
}

export function getFirestoreDb(firebaseConfig) {
  if (cachedDb !== undefined) return cachedDb;

  if (!isFirebaseConfigured(firebaseConfig)) {
    cachedDb = null;
    return cachedDb;
  }

  const credential = resolveCredential(firebaseConfig);
  if (!credential) {
    cachedDb = null;
    return cachedDb;
  }

  const app =
    getApps().length > 0
      ? getApps()[0]
      : initializeApp({
          credential,
          ...(firebaseConfig.projectId ? { projectId: firebaseConfig.projectId } : {}),
        });

  cachedDb = getFirestore(app);
  return cachedDb;
}

export function mapMidtransStatus(transactionStatus, fraudStatus) {
  const tx = String(transactionStatus || '').toLowerCase();
  const fraud = String(fraudStatus || '').toLowerCase();

  if (tx === 'settlement') return 'paid';
  if (tx === 'capture') return fraud === 'challenge' ? 'pending' : 'paid';
  if (tx === 'pending') return 'pending';
  if (tx === 'expire' || tx === 'cancel' || tx === 'deny' || tx === 'failure') {
    return 'failed';
  }
  if (tx === 'refund' || tx === 'partial_refund') {
    return 'refunded';
  }
  return tx || 'pending';
}

export function createMidtransOrderUpdater({
  firebaseConfig,
  getDb = () => getFirestoreDb(firebaseConfig),
  serverTimestamp = () => FieldValue.serverTimestamp(),
} = {}) {
  return async function syncOrderFromNotification(payload = {}) {
    const {
      order_id: orderId,
      transaction_status: transactionStatus,
      fraud_status: fraudStatus,
      payment_type: paymentType,
      gross_amount: grossAmount,
      transaction_id: transactionId,
      status_code: statusCode,
    } = payload;

    const mappedStatus = mapMidtransStatus(transactionStatus, fraudStatus);
    const db = getDb();

    if (!db) {
      console.warn(
        `[Midtrans Notification] Firebase Admin belum dikonfigurasi; melewati sinkronisasi Firestore untuk order ${orderId}`
      );
      return { updated: false, reason: 'firebase_not_configured', status: mappedStatus };
    }

    const numericAmount = Number(grossAmount);
    const docUpdate = {
      orderId,
      status: mappedStatus,
      transactionStatus: transactionStatus || 'unknown',
      ...(fraudStatus ? { fraudStatus } : {}),
      ...(paymentType ? { paymentType } : {}),
      ...(grossAmount !== undefined
        ? { grossAmount: Number.isFinite(numericAmount) ? numericAmount : grossAmount }
        : {}),
      ...(transactionId ? { midtransTransactionId: transactionId } : {}),
      ...(statusCode ? { midtransStatusCode: String(statusCode) } : {}),
      midtransNotificationAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
      ...(mappedStatus === 'paid' ? { paidAt: serverTimestamp() } : {}),
    };

    await db.collection('orders').doc(orderId).set(docUpdate, { merge: true });
    return { updated: true, status: mappedStatus };
  };
}
