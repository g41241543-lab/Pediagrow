import crypto from 'node:crypto';
import { Router } from 'express';

function isValidSignature(givenHex, expectedHex) {
  const given = Buffer.from(String(givenHex || ''), 'utf8');
  const expected = Buffer.from(expectedHex, 'utf8');
  return given.length === expected.length && crypto.timingSafeEqual(given, expected);
}

export function createMidtransRouter({
  midtransConfig,
  getSnapClient,
  requireAppKey,
  onNotification,
}) {
  const router = Router();
  const guard = requireAppKey || ((_req, _res, next) => next());

  // Buat transaksi Snap (dipanggil dari app Flutter)
  router.post('/create-transaction', guard, async (req, res) => {
    try {
      const { orderId, amount, customerName, customerEmail } = req.body || {};

      if (!orderId || !amount) {
        return res.status(400).json({ message: 'orderId dan amount wajib diisi' });
      }

      const snap = getSnapClient();
      const transaction = await snap.createTransaction({
        transaction_details: { order_id: orderId, gross_amount: amount },
        customer_details: { first_name: customerName, email: customerEmail },
      });

      return res.json({
        token: transaction.token,
        redirect_url: transaction.redirect_url,
      });
    } catch (err) {
      return res.status(err.status || 500).json({ message: err.message });
    }
  });

  // Cek status transaksi Midtrans
  router.get('/status/:orderId', guard, async (req, res) => {
    try {
      const snap = getSnapClient();
      const status = await snap.transaction.status(req.params.orderId);
      return res.json(status);
    } catch (err) {
      return res.status(err.status || 500).json({ message: err.message });
    }
  });

  // Webhook notifikasi pembayaran dari Midtrans (jangan dilindungi x-api-key; gunakan signature SHA-512)
  router.post('/notification', async (req, res) => {
    const { order_id, status_code, gross_amount, signature_key, transaction_status } = req.body || {};

    if (!midtransConfig.serverKey) {
      return res.status(500).json({ message: 'Konfigurasi MIDTRANS_SERVER_KEY belum diisi' });
    }
    if (!order_id || !status_code || !gross_amount || !signature_key) {
      return res.status(400).json({ message: 'Payload notifikasi Midtrans tidak lengkap' });
    }

    const expected = crypto
      .createHash('sha512')
      .update(`${order_id}${status_code}${gross_amount}${midtransConfig.serverKey}`)
      .digest('hex');

    if (!isValidSignature(signature_key, expected)) {
      return res.status(403).json({ message: 'Invalid signature' });
    }

    console.log(`[Midtrans Notification] Order ${order_id} -> ${transaction_status}`);

    try {
      const syncResult = onNotification ? await onNotification(req.body) : null;
      return res.status(200).json({
        message: 'OK',
        orderId: order_id,
        status: syncResult?.status || null,
        firestoreUpdated: Boolean(syncResult?.updated),
      });
    } catch (err) {
      console.error(`[Midtrans Notification] Gagal sinkronisasi Firestore order ${order_id}:`, err);
      return res.status(500).json({ message: 'Gagal memperbarui status pembayaran di Firestore' });
    }
  });

  return router;
}
