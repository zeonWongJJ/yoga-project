/**
 * 结构化日志工具 (V6 智策版)
 */
class Logger {
    static info(req, event, details = {}) {
        const logData = {
            timestamp: new Date().toISOString(),
            level: 'INFO',
            requestId: req?.id || 'SYSTEM',
            event,
            phone: req?.user?.phone || details.phone || 'GUEST',
            ...details
        };
        console.log(JSON.stringify(logData));
    }

    static error(req, event, err, details = {}) {
        const logData = {
            timestamp: new Date().toISOString(),
            level: 'ERROR',
            requestId: req?.id || 'SYSTEM',
            event,
            message: err.message,
            stack: err.stack?.split('\n')[1].trim(), // 只记录第一行堆栈，保持日志整洁
            ...details
        };
        console.error(JSON.stringify(logData));
    }
}

module.exports = Logger;
