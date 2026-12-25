const jwt = require('jsonwebtoken');
const { getEnv } = require('../config/env');

function signToken({ sub, role, elderId, tokenVersion = 1, expiresIn = '30d' }) {
  const { jwtSecret } = getEnv();
  return jwt.sign({ sub, role, elderId, tv: tokenVersion }, jwtSecret, {
    algorithm: 'HS256',
    expiresIn,
  });
}

function verifyToken(token) {
  const { jwtSecret } = getEnv();
  return jwt.verify(token, jwtSecret, { algorithms: ['HS256'] });
}

module.exports = {
  signToken,
  verifyToken,
};
