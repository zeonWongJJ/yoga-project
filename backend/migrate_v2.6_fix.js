const db = require('./src/db');

async function migrateV26Fix() {
    console.log('🚀 正在执行 V2.6 架构补丁与数据初始化...');
    const connection = await db.getConnection();
    
    try {
        // 1. 补齐 admin_permission 字段
        await connection.query('ALTER TABLE admin_permission ADD COLUMN IF NOT EXISTS scope_type ENUM("platform","store") NOT NULL').catch(() => {});
        await connection.query('ALTER TABLE admin_permission ADD COLUMN IF NOT EXISTS group_name VARCHAR(50)').catch(() => {});

        // 2. 重新初始化核心权限码 (V6 标准)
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

        console.log('✅ V2.6 补丁执行成功！');
        process.exit(0);
    } catch (err) {
        console.error('❌ 补丁执行失败:', err.message);
        process.exit(1);
    } finally {
        connection.release();
    }
}

migrateV26Fix();
