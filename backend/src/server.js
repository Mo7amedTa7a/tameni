const { createApp } = require('./app');
const { connectDatabase } = require('./config/db');
const { getEnv } = require('./config/env');
const { startWatchdogLoop } = require('./services/serverWatchdog');

async function startServer() {
  const { port, mongoUri } = getEnv();
  await connectDatabase(mongoUri);
  startWatchdogLoop();
  const app = createApp();
  app.listen(port, () => {
    console.log(`Tameni backend listening on port ${port}`);
  });
}

startServer().catch((err) => {
  console.error('Failed to start Tameni backend:', err);
  process.exit(1);
});
