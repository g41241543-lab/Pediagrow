import app from './app.js';
import { loadConfig } from './config.js';

const config = loadConfig();

app.listen(config.port, () => {
  console.log(
    `Pediagrow backend jalan di http://localhost:${config.port} ` +
      `(SATUSEHAT: ${config.satusehat.envName}, Midtrans prod: ${config.midtrans.isProduction})`
  );
});
