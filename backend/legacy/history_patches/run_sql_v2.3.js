const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');

async function runSqlFile() {
  const connection = await mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: 'root123',
    database: 'taitai_light',
    multipleStatements: true
  });

  const sqlPath = '/Users/wangjin/Projects/taitai-light/database/migrations/migrate_v2.3_v6_foundation.sql';
  const sql = fs.readFileSync(sqlPath, 'utf8');

  try {
    console.log('Running migration...');
    await connection.query(sql);
    console.log('✅ Migration V2.3 successful!');
  } catch (err) {
    console.error('❌ Migration failed:', err.message);
  } finally {
    await connection.end();
  }
}

runSqlFile();
