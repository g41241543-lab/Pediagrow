import crypto from 'node:crypto';

/**
 * Middleware autentikasi sederhana untuk request dari aplikasi mobile PediaGrow.
 * Nonaktif otomatis jika APP_API_KEY kosong (mode dev).
 */
export function createRequireAppKey(appApiKey) {
  return function requireAppKey(req, res, next) {
    if (!appApiKey) return next();
    const given = Buffer.from(String(req.header('x-api-key') || ''));
    const want = Buffer.from(appApiKey);
    if (given.length === want.length && crypto.timingSafeEqual(given, want)) {
      return next();
    }
    return res.status(401).json({ error: 'unauthorized: x-api-key tidak valid' });
  };
}
