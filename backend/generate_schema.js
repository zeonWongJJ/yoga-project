const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });
const db = require('./src/db');
const fs = require('fs');

async function exportSchema() {
    try {
        console.log('🔍 正在探测数据库结构...');
        const [tables] = await db.query('SHOW TABLES');
        const dbName = process.env.DB_NAME || 'taitai_light';
        let schemaSql = `-- 泰泰轻瑜伽智策系统 V6 Master Schema\n-- Generated at: ${new Date().toLocaleString()}\n\n`;
        schemaSql += `CREATE DATABASE IF NOT EXISTS \`${dbName}\` DEFAULT CHARACTER SET utf8mb4;\nUSE \`${dbName}\`;\n\nSET FOREIGN_KEY_CHECKS = 0;\n\n`;

        for (const row of tables) {
            const tableName = Object.values(row)[0];
            const [createSql] = await db.query(`SHOW CREATE TABLE \`${tableName}\``);
            schemaSql += `-- Table: ${tableName}\n`;
            schemaSql += createSql[0]['Create Table'] + ';\n\n';
        }

        schemaSql += `SET FOREIGN_KEY_CHECKS = 1;\n`;
        
        const outputPath = path.join(__dirname, '../database/schema_v6_master.sql');
        fs.writeFileSync(outputPath, schemaSql);
        console.log(`✅ 导出成功！基线文件已生成至: ${outputPath}`);
        process.exit(0);
    } catch (err) {
        console.error('❌ 导出失败:', err);
        process.exit(1);
    }
}

exportSchema();
