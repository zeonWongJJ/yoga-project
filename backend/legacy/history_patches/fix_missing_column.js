const db = require('./src/db');

async function migrate() {
  try {
    console.log('开始执行数据库修复：检测并添加 card_template 字段...');
    
    // 1. 检查 is_published
    const [cols] = await db.query("SHOW COLUMNS FROM card_template LIKE 'is_published'");
    if (cols.length === 0) {
      console.log('正在添加 is_published 字段...');
      await db.query("ALTER TABLE card_template ADD COLUMN is_published TINYINT DEFAULT 1");
      console.log('✅ is_published 字段添加成功');
    } else {
      console.log('ℹ️ is_published 字段已存在，跳过');
    }

    // 2. 顺便检查 status (防止之前删除报错)
    const [statusCols] = await db.query("SHOW COLUMNS FROM card_template LIKE 'status'");
    if (statusCols.length === 0) {
      console.log('正在添加 status 字段...');
      await db.query("ALTER TABLE card_template ADD COLUMN status TINYINT DEFAULT 1");
      console.log('✅ status 字段添加成功');
    }

    console.log('🎉 数据库结构修复完成！');
    process.exit(0);
  } catch (err) {
    console.error('❌ 修复失败:', err.message);
    process.exit(1);
  }
}

migrate();
