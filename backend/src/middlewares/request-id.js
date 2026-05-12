const { v4: uuidv4 } = require('uuid');

/**
 * 全链路追踪中间件 (V6 智策版)
 * 为每个请求生成唯一 ID，并注入响应头和 req 对象
 */
module.exports = (req, res, next) => {
    const requestId = req.get('X-Request-Id') || uuidv4();
    req.id = requestId;
    res.set('X-Request-Id', requestId);
    next();
};
