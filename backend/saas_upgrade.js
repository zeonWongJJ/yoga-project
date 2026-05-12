const db = require('./src/db');

async function upgrade() {
    try {
        console.log('🚀 正在执行 SaaS 化架构演进...');
        
        // 1. 补齐员工角色标识
        await db.query('ALTER TABLE staff ADD COLUMN role_code VARCHAR(50) DEFAULT "teacher"').catch(() => {});
        
        // 2. 建立系统配置中心表
        await db.query(`
            CREATE TABLE IF NOT EXISTS sys_config (
                id INT PRIMARY KEY AUTO_INCREMENT,
                store_id INT DEFAULT 0,
                config_key VARCHAR(100) NOT NULL,
                config_value JSON NOT NULL,
                description VARCHAR(255),
                UNIQUE KEY idx_store_key (store_id, config_key)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        `);

        // 3. 建立审计日志表
        await db.query(`
            CREATE TABLE IF NOT EXISTS sys_audit_log (
                id BIGINT PRIMARY KEY AUTO_INCREMENT,
                store_id INT NOT NULL,
                operator_phone VARCHAR(20) NOT NULL,
                action VARCHAR(100) NOT NULL,
                target_id VARCHAR(50),
                before_data JSON,
                after_data JSON,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_audit_store (store_id, created_at)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        `);

        console.log('✅ 数据库架构升级完成！');
        process.exit(0);
    } catch (err) {
        console.error('❌ 升级失败:', err.message);
        process.exit(1);
    }
}

upgrade();
