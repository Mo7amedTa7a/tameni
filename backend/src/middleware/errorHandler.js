function errorHandler(err, req, res, _next) {
  if (err && err.type === 'entity.parse.failed') {
    return res.status(400).json({
      error: 'INVALID_JSON',
      message: 'Malformed JSON request body.',
    });
  }

  if (err && err.name === 'ValidationError') {
    return res.status(400).json({
      error: 'VALIDATION_ERROR',
      message: err.message,
    });
  }

  const statusCode = err && err.statusCode ? err.statusCode : 500;
  if (statusCode >= 500) {
    console.error('Unhandled backend error:', err);
  }
  return res.status(statusCode).json({
    error: (err && err.code) || 'INTERNAL_SERVER_ERROR',
    message:
      statusCode >= 500
        ? 'An unexpected server error occurred.'
        : (err && err.message) || 'Request failed.',
  });
}

module.exports = { errorHandler };
