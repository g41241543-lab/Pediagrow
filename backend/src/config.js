import 'dotenv/config';

const SATUSEHAT_HOSTS = {
  development: 'https://api-satusehat-dev.dto.kemkes.go.id',
  staging: 'https://api-satusehat-stg.dto.kemkes.go.id',
  production: 'https://api-satusehat.kemkes.go.id',
};

export function loadConfig(env = process.env, { strict = false } = {}) {
  const envName = (env.SATUSEHAT_ENV || 'staging').toLowerCase();
  const host = SATUSEHAT_HOSTS[envName];
  if (!host) {
    throw new Error(
      `SATUSEHAT_ENV tidak valid: "${envName}" (pilih: ${Object.keys(SATUSEHAT_HOSTS).join(', ')})`
    );
  }

  const config = {
    port: Number(env.PORT || 3000),
    appApiKey: env.APP_API_KEY || '',
    satusehat: {
      envName,
      clientId: env.SATUSEHAT_CLIENT_ID || '',
      clientSecret: env.SATUSEHAT_CLIENT_SECRET || '',
      organizationId: env.SATUSEHAT_ORGANIZATION_ID || '',
      authUrl: (env.SATUSEHAT_AUTH_URL || `${host}/oauth2/v1`).replace(/\/$/, ''),
      fhirUrl: (env.SATUSEHAT_FHIR_URL || `${host}/fhir-r4/v1`).replace(/\/$/, ''),
    },
    midtrans: {
      serverKey: env.MIDTRANS_SERVER_KEY || '',
      clientKey: env.MIDTRANS_CLIENT_KEY || '',
      isProduction: String(env.MIDTRANS_IS_PRODUCTION || 'false').toLowerCase() === 'true',
    },
    firebase: {
      serviceAccountJson: env.FIREBASE_SERVICE_ACCOUNT_JSON || '',
      projectId: env.FIREBASE_PROJECT_ID || '',
      clientEmail: env.FIREBASE_CLIENT_EMAIL || '',
      privateKey: String(env.FIREBASE_PRIVATE_KEY || '').replace(/\\n/g, '\n'),
      useApplicationDefault:
        String(env.FIREBASE_USE_ADC || '').toLowerCase() === 'true' ||
        Boolean(env.GOOGLE_APPLICATION_CREDENTIALS),
    },
  };

  if (strict) {
    assertSatuSehatConfigured(config.satusehat);
    assertMidtransConfigured(config.midtrans);
  }

  return config;
}

export function getMissingSatuSehatVars(satusehatConfig) {
  const missing = [];
  if (!satusehatConfig?.clientId) missing.push('SATUSEHAT_CLIENT_ID');
  if (!satusehatConfig?.clientSecret) missing.push('SATUSEHAT_CLIENT_SECRET');
  return missing;
}

export function assertSatuSehatConfigured(satusehatConfig) {
  const missing = getMissingSatuSehatVars(satusehatConfig);
  if (missing.length) {
    const err = new Error(`Konfigurasi SATUSEHAT belum diisi: ${missing.join(', ')}`);
    err.status = 500;
    throw err;
  }
}

export function getMissingMidtransVars(midtransConfig) {
  const missing = [];
  if (!midtransConfig?.serverKey) missing.push('MIDTRANS_SERVER_KEY');
  if (!midtransConfig?.clientKey) missing.push('MIDTRANS_CLIENT_KEY');
  return missing;
}

export function assertMidtransConfigured(midtransConfig) {
  const missing = getMissingMidtransVars(midtransConfig);
  if (missing.length) {
    const err = new Error(`Konfigurasi Midtrans belum diisi: ${missing.join(', ')}`);
    err.status = 500;
    throw err;
  }
}

export function isFirebaseConfigured(firebaseConfig) {
  if (!firebaseConfig) return false;
  if (firebaseConfig.serviceAccountJson) return true;
  if (
    firebaseConfig.projectId &&
    firebaseConfig.clientEmail &&
    firebaseConfig.privateKey
  ) {
    return true;
  }
  return Boolean(firebaseConfig.useApplicationDefault);
}
