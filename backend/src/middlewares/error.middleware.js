/**
 * 全局错误处理中间件
 */

function errorHandler(err, req, res, next) {
  console.error('Error:', err);

  // 默认错误响应
  const statusCode = err.statusCode || 500;
  const message = err.message || '服务器内部错误';

  res.status(statusCode).json({
    success: false,
    error: {
      code: err.code || 'INTERNAL_ERROR',
      message: message
    }
  });
}

module.exports = errorHandler;