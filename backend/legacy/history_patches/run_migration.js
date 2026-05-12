const mysql = require('mysql2/promise');

async function runMigration() {
  const connection = await mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: 'root123',
    database: 'taitai_light'
  });

  console.log('Connected to database');

  try {
    // 1. 修改 status 字段，增加 waiting
    console.log('\n1. 修改 status 字段，增加 waiting...');
    await connection.execute(
      "ALTER TABLE booking MODIFY COLUMN status ENUM('booked', 'cancelled', 'checked_in', 'waiting') DEFAULT 'booked' COMMENT '状态: 已预约/已取消/已签到/等位中'"
    );
    console.log('✓ status 字段已更新');

    // 2. 添加 notes 字段
    console.log('\n2. 添加 notes 字段...');
    try {
      await connection.execute(
        "ALTER TABLE booking ADD COLUMN notes TEXT COMMENT '预约备注' AFTER status"
      );
      console.log('✓ notes 字段已添加');
    } catch (e) {
      if (e.code === 'ER_DUP_FIELDNAME') {
        console.log('✓ notes 字段已存在，跳过');
      } else {
        throw e;
      }
    }

    // 3. 设置 store_id 默认值
    console.log('\n3. 设置 store_id 默认值...');
    await connection.execute(
      "ALTER TABLE booking MODIFY COLUMN store_id INT DEFAULT 1"
    );
    console.log('✓ store_id 默认值已设置为 1');

    // 验证
    console.log('\n验证结果:');
    const [rows] = await connection.execute('DESCRIBE booking');
    
    const statusRow = rows.find(r => r.Field === 'status');
    console.log('  status:', statusRow.Type, '| Default:', statusRow.Default);
    
    const notesRow = rows.find(r => r.Field === 'notes');
    if (notesRow) {
      console.log('  notes:', notesRow.Type, '| ✅ 已添加');
    }
    
    const storeIdRow = rows.find(r => r.Field === 'store_id');
    console.log('  store_id:', storeIdRow.Type, '| Default:', storeIdRow.Default);

    console.log('\n✅ Migration completed successfully!');
  } catch (error) {
    console.error('❌ Migration failed:', error.message);
    throw error;
  } finally {
    await connection.end();
  }
}

runMigration().catch(console.error);