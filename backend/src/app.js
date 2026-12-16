const cors = require('cors');
const express = require('express');
const rateLimit = require('express-rate-limit');
const helmet = require('helmet');
const { errorHandler } = require('./middleware/errorHandler');
const { httpsEnforcer } = require('./middleware/httpsEnforcer');
const authRoutes = require('./routes/authRoutes');
const caregiverRoutes = require('./routes/caregiverRoutes');
const checkInRoutes = require('./routes/checkInRoutes');
const cronRoutes = require('./routes/cronRoutes');
const pairingRoutes = require('./routes/pairingRoutes');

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

  app.use('/api/v1/auth', authRoutes);
  app.use('/api/v1/pairing', pairingRoutes);
  app.use('/api/v1/cron', cronRoutes);
  app.use('/api/v1', checkInRoutes);
  app.use('/api/v1', caregiverRoutes);

  app.use(errorHandler);
  return app;
}

module.exports = { createApp };
