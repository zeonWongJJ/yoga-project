/**
 * 智策系统核心数据库模块 (V6 收敛版)
 * 强制使用环境变量，拒绝硬编码
 */
const mysql = require('mysql2/promise');
require('dotenv').config();

const pool = mysql.createPool({
    host: process.env.DB_HOST || '127.0.0.1',
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'taitai_light',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    timezone: '+08:00' // 强制东八区，解决约课时差问题
});

// 连通性测试
pool.getConnection()
    .then(conn => {
        console.log('✅ [DATABASE] Connection established via V6 Unified Pool.');
        conn.release();
    })
    .catch(err => {
        console.error('❌ [DATABASE] Connection failed:', err.message);
        console.error('💡 请检查 .env 配置文件中的数据库账号密码');
    });

module.exports = pool;
