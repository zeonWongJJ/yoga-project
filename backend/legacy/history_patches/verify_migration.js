const mysql = require('mysql2/promise');

async function verifyMigration() {
  const connection = await mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: 'root123',
    database: 'taitai_light'
  });

  console.log('验证 booking 表结构...\n');

  const [rows] = await connection.execute('DESCRIBE booking');
  
  console.log('字段列表:');
  rows.forEach(row => {
    console.log(`  ${row.Field}: ${row.Type} | Default: ${row.Default || 'NULL'}`);
  });

  // 检查特定字段
  const statusRow = rows.find(r => r.Field === 'status');
  console.log('\n✅ status字段类型:', statusRow.Type);
  
  const notesRow = rows.find(r => r.Field === 'notes');
  if (notesRow) {
    console.log('✅ notes字段已添加:', notesRow.Type);
  } else {
    console.log('❌ notes字段未添加');
  }

  const storeIdRow = rows.find(r => r.Field === 'store_id');
  console.log('✅ store_id默认值:', storeIdRow.Default);

  await connection.end();
}

verifyMigration().catch(console.error);