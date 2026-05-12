const mysql = require('mysql2/promise');

async function addBoundCourses() {
  const connection = await mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: 'root123',
    database: 'taitai_light'
  });

  console.log('Connected to database');

  try {
    // 检查字段是否已存在
    const [columns] = await connection.execute('DESCRIBE card_template');
    const hasBoundCourses = columns.some(col => col.Field === 'bound_courses');

    if (hasBoundCourses) {
      console.log('✓ bound_courses 字段已存在，跳过');
    } else {
      // 添加 bound_courses 字段
      console.log('添加 bound_courses 字段...');
      await connection.execute(
        "ALTER TABLE card_template ADD COLUMN bound_courses JSON NULL COMMENT '绑定课程ID列表(JSON格式, 为空则通用)' AFTER type"
      );
      console.log('✓ bound_courses 字段已添加');
    }

    // 验证
    const [rows] = await connection.execute('DESCRIBE card_template');
    console.log('\ncard_template 表结构:');
    rows.forEach(row => {
      console.log(`  ${row.Field}: ${row.Type}`);
    });

    console.log('\n✅ Done!');
  } catch (error) {
    console.error('❌ Error:', error.message);
    throw error;
  } finally {
    await connection.end();
  }
}

addBoundCourses().catch(console.error);