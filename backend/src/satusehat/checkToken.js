import { loadConfig, assertSatuSehatConfigured } from '../config.js';
import { TokenManager } from './tokenManager.js';

const config = loadConfig();
assertSatuSehatConfigured(config.satusehat);

const token = await new TokenManager(config.satusehat).getToken();
console.log(`Token OK (env: ${config.satusehat.envName}), panjang: ${token.length}`);
