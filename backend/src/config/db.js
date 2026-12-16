const mongoose = require('mongoose');

const cache =
  global.__tameniMongooseCache ||
  (global.__tameniMongooseCache = { promise: null });

async function connectDatabase(mongoUri) {
  if (mongoose.connection.readyState === 1) {
    return mongoose.connection;
  }

  if (!cache.promise) {
    cache.promise = mongoose
      .connect(mongoUri, {
        serverSelectionTimeoutMS: 8000,
        maxPoolSize: 10,
      })
      .catch((err) => {
        cache.promise = null;
        throw err;
      });
  }

  await cache.promise;
  return mongoose.connection;
}

async function disconnectDatabase() {
  cache.promise = null;
  if (mongoose.connection.readyState !== 0) {
    await mongoose.disconnect();
  }
}

module.exports = {
  connectDatabase,
  disconnectDatabase,
};
