const mysql = require('mysql2/promise');
const fs = require('fs');
require('dotenv').config();

async function initDb() {
    console.log('⏳ 正在重置数据库...');
    
    // 强制使用与业务代码一致的配置
    const config = {
        host: process.env.DB_HOST || '127.0.0.1',
        user: process.env.DB_USER,
        password: process.env.DB_PASSWORD,
        multipleStatements: true
    };

    const connection = await mysql.createConnection(config);

    try {
        const dbName = process.env.DB_NAME || 'taitai_light';
        console.log(`📡 目标数据库: ${dbName}`);
        
        await connection.query(`DROP DATABASE IF EXISTS ${dbName}`);
        await connection.query(`CREATE DATABASE ${dbName}`);
        await connection.query(`USE ${dbName}`);

        const sqlPath = '/Users/wangjin/Projects/taitai-light/database/schema_current.sql';
        const sql = fs.readFileSync(sqlPath, 'utf8');
        
        await connection.query(sql);
        console.log(`✅ 数据库 [${dbName}] 基线重置成功！`);
    } catch (err) {
        console.error('❌ 重置失败:', err.message);
    } finally {
        await connection.end();
    }
}

initDb();
