const { createApp } = require('../src/app');
const { connectDatabase } = require('../src/config/db');
const { getEnv } = require('../src/config/env');

const app = createApp();

/**
 * Vercel Serverless Function entrypoint.
 * Validates critical production secrets, reuses pooled MongoDB connections,
 * and delegates HTTP handling to the singleton Express application.
 */
module.exports = async function handler(req, res) {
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

  try {
    const { mongoUri } = getEnv();
    await connectDatabase(mongoUri);
  } catch (err) {
    console.error('MongoDB connection error:', err.message);
    return res.status(503).json({
      error: 'DATABASE_UNAVAILABLE',
      message: 'Unable to connect to database.',
    });
  }

  return app(req, res);
};
