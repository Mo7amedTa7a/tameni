const cors = require('cors');
const express = require('express');
const rateLimit = require('express-rate-limit');
const helmet = require('helmet');
const mongoose = require('mongoose');
const { connectDatabase } = require('./config/db');
const { getEnv } = require('./config/env');
const { errorHandler } = require('./middleware/errorHandler');
const { httpsEnforcer } = require('./middleware/httpsEnforcer');
const authRoutes = require('./routes/authRoutes');
const caregiverRoutes = require('./routes/caregiverRoutes');
const checkInRoutes = require('./routes/checkInRoutes');
const cronRoutes = require('./routes/cronRoutes');
const donationRoutes = require('./routes/donationRoutes');
const extrasRoutes = require('./routes/extrasRoutes');
const pairingRoutes = require('./routes/pairingRoutes');
const sosRoutes = require('./routes/sosRoutes');
const statusRoutes = require('./routes/statusRoutes');
const supportRoutes = require('./routes/supportRoutes');

async function ensureDatabaseConnected(req, res, next) {
  const isProd =
    process.env.VERCEL === '1' || process.env.NODE_ENV === 'production';

  if (isProd) {
    if (!(process.env.MONGODB_URI || '').trim()) {
      return res.status(500).json({
        error: 'SERVER_MISCONFIGURED',
        message: 'MONGODB_URI environment variable is required in production.',
      });
    }
    if (!(process.env.JWT_SECRET || '').trim()) {
      return res.status(500).json({
        error: 'SERVER_MISCONFIGURED',
        message: 'JWT_SECRET environment variable is required in production.',
      });
    }
  }

  if (mongoose.connection.readyState === 1) {
    return next();
  }

  try {
    await connectDatabase(getEnv().mongoUri);
    return next();
  } catch (err) {
    console.error('MongoDB connection error:', err.message);
    return res.status(503).json({
      error: 'DATABASE_UNAVAILABLE',
      message: 'Unable to connect to database.',
    });
  }
}

function createApp() {
  const app = express();

  app.set('trust proxy', 1);
  app.use(httpsEnforcer);
  app.use(helmet());
  app.use(cors());
  app.use(express.json({ limit: '32kb' }));

  app.get('/', (req, res) => {
    res.status(200).json({
      status: 'ok',
      service: 'tameni-backend',
      health: '/api/v1/health',
    });
  });

  const apiLimiter = rateLimit({
    windowMs: 60 * 1000,
    max: 120,
    standardHeaders: true,
    legacyHeaders: false,
  });
  app.use('/api/v1', apiLimiter);

  app.get('/api/v1/health', (req, res) => {
    res.status(200).json({ status: 'ok', service: 'tameni-backend' });
  });

  app.get('/api/v1/ping', (req, res) => {
    const now = new Date();
    res.status(200).json({
      status: 'ok',
      serverTimeUtc: now.toISOString(),
      epochMs: now.getTime(),
    });
  });

  app.get('/api/v1/app-info', (req, res) => {
    const env = getEnv();
    res.status(200).json({
      status: 'ok',
      maintenanceMode: env.maintenanceMode,
      maintenanceMessage: env.maintenanceMessage,
      minSupportedVersion: env.minSupportedVersion,
      latestAppVersion: env.latestAppVersion,
      serverTimeUtc: new Date().toISOString(),
    });
  });

  app.use('/status', ensureDatabaseConnected);
  app.use('/api/v1', ensureDatabaseConnected);
  app.use(statusRoutes);
  app.use('/api/v1/auth', authRoutes);
  app.use('/api/v1/pairing', pairingRoutes);
  app.use('/api/v1/cron', cronRoutes);
  app.use('/api/v1', checkInRoutes);
  app.use('/api/v1', caregiverRoutes);
  app.use('/api/v1', sosRoutes);
  app.use('/api/v1', extrasRoutes);
  app.use('/api/v1', supportRoutes);
  app.use('/api/v1', donationRoutes);

  app.use(errorHandler);
  return app;
}

const defaultApp = createApp();
defaultApp.createApp = createApp;

module.exports = defaultApp;
