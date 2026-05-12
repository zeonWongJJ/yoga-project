const db = require('./src/db');

async function migrateV26() {
    console.log('🚀 正在执行 V2.6 平台总后台 + 多店能力迁移...');
    const connection = await db.getConnection();
    await connection.beginTransaction();

    try {
        // 1. 商户主体表
        await connection.query(`
            CREATE TABLE IF NOT EXISTS merchant (
                id BIGINT PRIMARY KEY AUTO_INCREMENT,
                merchant_name VARCHAR(100) NOT NULL,
                status ENUM('active','suspended','closed') DEFAULT 'active',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        `);

        // 2. 入驻申请表 (增强版)
        await connection.query(`
            CREATE TABLE IF NOT EXISTS merchant_application (
                id BIGINT PRIMARY KEY AUTO_INCREMENT,
                apply_no VARCHAR(64) NOT NULL UNIQUE,
                applicant_name VARCHAR(100) NOT NULL,
                applicant_phone VARCHAR(20) NOT NULL,
                brand_name VARCHAR(100),
                store_name VARCHAR(100) NOT NULL,
                status ENUM('pending','approved','rejected') DEFAULT 'pending',
                review_comment TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        `);

        // 3. 补齐角色与权限关联表 (RBAC 核心)
        await connection.query(`
            CREATE TABLE IF NOT EXISTS admin_role (
                id BIGINT PRIMARY KEY AUTO_INCREMENT,
                code VARCHAR(64) NOT NULL UNIQUE,
                name VARCHAR(100) NOT NULL,
                scope_type ENUM('platform','store') NOT NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        `);

        await connection.query(`
            CREATE TABLE IF NOT EXISTS admin_role_permission (
                id BIGINT PRIMARY KEY AUTO_INCREMENT,
                role_id BIGINT NOT NULL,
                permission_id BIGINT NOT NULL,
                UNIQUE KEY uk_role_permission (role_id, permission_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        `);

        // 4. 扩展门店表
        await connection.query(`
            ALTER TABLE store 
            ADD COLUMN IF NOT EXISTS merchant_id BIGINT,
            ADD COLUMN IF NOT EXISTS business_status ENUM('trial','active','suspended') DEFAULT 'active'
        `).catch(() => {});

        // 5. 初始化核心权限码 (V6 标准)
        const permissions = [
            ['platform.store.audit', '审核门店申请', 'platform'],
            ['platform.feature.manage', '配置门店功能', 'platform'],
            ['store.member.manage', '管理会员', 'store'],
            ['store.booking.manage', '管理预约', 'store'],
            ['store.finance.view', '查看财务', 'store']
        ];
        
        for (const p of permissions) {
            await connection.query(
                'INSERT INTO admin_permission (code, name, scope_type) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE name=VALUES(name)',
                p
            );
        }

        // 6. 初始化核心角色
        const roles = [
            ['platform_super_admin', '平台超级管理员', 'platform'],
            ['store_owner', '门店主账号', 'store']
        ];
        for (const r of roles) {
            await connection.query(
                'INSERT INTO admin_role (code, name, scope_type) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE name=VALUES(name)',
                r
            );
        }

        await connection.commit();
        console.log('✅ V2.6 迁移成功！商户与权限体系已就绪。');
        process.exit(0);
    } catch (err) {
        await connection.rollback();
        console.error('❌ 迁移失败:', err.message);
        process.exit(1);
    } finally {
        connection.release();
    }
}

migrateV26();
