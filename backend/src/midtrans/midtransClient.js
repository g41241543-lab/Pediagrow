import midtransClient from 'midtrans-client';
import { assertMidtransConfigured } from '../config.js';

export function createSnapClientFactory(midtransConfig) {
  let cachedSnap = null;

  return function getSnapClient() {
    assertMidtransConfigured(midtransConfig);
    if (!cachedSnap) {
      cachedSnap = new midtransClient.Snap({
        isProduction: midtransConfig.isProduction,
        serverKey: midtransConfig.serverKey,
        clientKey: midtransConfig.clientKey,
      });
    }
    return cachedSnap;
  };
}
