const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');
require('dotenv').config();

async function reset() {
  console.log('🔐 正在重置管理员账号...');
  const c = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'taitai_light_v6'
  });

  try {
    const salt = await bcrypt.genSalt(10);
    const hash = await bcrypt.hash('123456', salt);
    
    // 1. 确保 admin 用户存在
    await c.query(`
      INSERT INTO admin_user (username, password_hash, user_type, status, real_name)
      VALUES (?, ?, 'platform', 'active', '总系统管理员')
      ON DUPLICATE KEY UPDATE password_hash = VALUES(password_hash), status = 'active'
    `, ['admin', hash]);

    // 2. 获取 admin 用户 ID
    const [users] = await c.query('SELECT id FROM admin_user WHERE username = "admin"');
    const adminId = users[0].id;

    // 3. 确保关联了 1 号店 (演示店)
    await c.query(`
      INSERT INTO admin_user_store (user_id, store_id, is_primary)
      VALUES (?, 1, 1)
      ON DUPLICATE KEY UPDATE store_id = 1
    `, [adminId]);

    // 4. 确保拥有超级管理员角色
    await c.query(`INSERT IGNORE INTO admin_role (id, name, code) VALUES (1, '超级管理员', 'super_admin')`);
    await c.query(`INSERT INTO admin_user_role (user_id, role_id) VALUES (?, 1) ON DUPLICATE KEY UPDATE role_id = 1`, [adminId]);

    console.log('✅ 管理员重置成功！');
    console.log('📱 账号: admin');
    console.log('🔑 密码: 123456');
    console.log('🏢 关联门店: 智策演示验证店 (ID: 1)');
  } catch (err) {
    console.error('❌ 重置失败:', err);
  } finally {
    await c.end();
  }
}

reset();
