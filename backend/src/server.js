const app = require('./app');
const { connectDatabase } = require('./config/db');
const { getEnv } = require('./config/env');
const { startWatchdogLoop } = require('./services/serverWatchdog');

async function startServer() {
  const { port, mongoUri } = getEnv();
  await connectDatabase(mongoUri);
  startWatchdogLoop();
  const serverApp = app.createApp();
  serverApp.listen(port, () => {
    console.log(`Tameni backend listening on port ${port}`);
  });
}

if (require.main === module && !process.env.VERCEL) {
  startServer().catch((err) => {
    console.error('Failed to start Tameni backend:', err);
    process.exit(1);
  });
}

module.exports = app;
