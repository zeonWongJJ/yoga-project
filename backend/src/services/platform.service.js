const db = require('../db');

/**
 * SaaS 平台核心业务服务 (V6 智策)
 * 职责：处理门店入驻、功能授权、平台级审计
 */
class PlatformService {
    /**
     * 审批并通过门店入驻申请
     * 这是一个典型的复合业务：申请 -> 门店 -> 管理员账号 -> 权限分配
     */
    async approveApplication(applicationId, auditorId) {
        const connection = await db.getConnection();
        await connection.beginTransaction();

        try {
            // 1. 获取申请详情
            const [apps] = await connection.query('SELECT * FROM merchant_application WHERE id = ?', [applicationId]);
            if (apps.length === 0) throw new Error('申请记录不存在');
            const app = apps[0];
            if (app.status !== 'pending') throw new Error('该申请已被处理');

            // 2. 创建商户主体 (Merchant)
            const [merchResult] = await connection.query(
                'INSERT INTO merchant (merchant_name, contact_name, contact_phone, status) VALUES (?, ?, ?, "active")',
                [app.brand_name || app.store_name, app.applicant_name, app.applicant_phone]
            );
            const merchantId = merchResult.insertId;

            // 3. 创建正式门店 (Store)
            const [storeResult] = await connection.query(
                'INSERT INTO store (name, address, phone, manager_phone, merchant_id, business_status) VALUES (?, ?, ?, ?, ?, "active")',
                [app.store_name, app.address, app.contact_phone, app.contact_phone, merchantId]
            );
            const storeId = storeResult.insertId;

            // 4. 为商户创建管理后台账号 (Admin User)
            // 🌟 安全增强：使用 Bcrypt 哈希存储
            const bcrypt = require('bcryptjs');
            const salt = await bcrypt.genSalt(10);
            const hashedPassword = await bcrypt.hash('root123', salt);

            const username = app.applicant_phone;
            const [userResult] = await connection.query(
                'INSERT IGNORE INTO admin_user (username, password_hash, mobile, real_name, user_type) VALUES (?, ?, ?, ?, "store")',
                [username, hashedPassword, app.applicant_phone, app.applicant_name]
            );
            
            // 获取用户ID (处理 INSERT IGNORE 的情况)
            let userId = userResult.insertId;
            if (userId === 0) {
                const [existing] = await connection.query('SELECT id FROM admin_user WHERE username = ?', [username]);
                userId = existing[0].id;
            }

            // 5. 绑定账号与门店关系
            await connection.query(
                'INSERT INTO admin_user_store (user_id, store_id, is_primary) VALUES (?, ?, 1)',
                [userId, storeId]
            );

            // 🌟 核心 P4 逻辑：赋予新账号店长角色 (store_owner)
            // 查出该角色的 ID (基于基线中的 admin_role 表)
            const [roles] = await connection.query('SELECT id FROM admin_role WHERE code = "store_owner"');
            if (roles.length > 0) {
                await connection.query(
                    'INSERT INTO admin_user_role (user_id, role_id, store_id) VALUES (?, ?, ?)',
                    [userId, roles[0].id, storeId]
                );
            }

            // 🌟 核心 P4 逻辑：记录系统级审计日志
            await connection.query(
                'INSERT INTO sys_audit_log (store_id, operator_phone, action, target_id) VALUES (?, ?, ?, ?)',
                [0, 'SYSTEM', 'APPROVE_STORE_APPLICATION', applicationId]
            );

            // 7. 更新申请状态
            await connection.query(
                'UPDATE merchant_application SET status = "approved", review_comment = "系统自动开通" WHERE id = ?',
                [applicationId]
            );

            await connection.commit();
            return { storeId, username };
        } catch (err) {
            await connection.rollback();
            throw err;
        } finally {
            connection.release();
        }
    }

    /**
     * 获取全平台数据大盘 (上帝视角)
     */
    async getGlobalStats() {
        // A. 基础总量统计
        const [basicStats] = await db.query(`
            SELECT 
                (SELECT COUNT(*) FROM store) as total_stores,
                (SELECT COUNT(*) FROM member) as total_members,
                (SELECT IFNULL(SUM(amount), 0) FROM consumption WHERE type = 'purchase') as total_gmv,
                (SELECT COUNT(*) FROM merchant_application WHERE status = 'pending') as pending_apps
        `);

        // B. 门店营收排行榜 (Top 5)
        const [storeRanking] = await db.query(`
            SELECT s.name, IFNULL(SUM(c.amount), 0) as gmv
            FROM store s
            LEFT JOIN consumption c ON s.id = c.store_id AND c.type = 'purchase'
            GROUP BY s.id
            ORDER BY gmv DESC
            LIMIT 5
        `);

        // C. 最近 7 天全平台营收趋势
        const [dailyTrends] = await db.query(`
            SELECT DATE(created_at) as date, SUM(amount) as amount
            FROM consumption
            WHERE type = 'purchase' 
              AND created_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)
            GROUP BY DATE(created_at)
            ORDER BY date ASC
        `);

        return {
            ...basicStats[0],
            rankings: storeRanking,
            trends: dailyTrends
        };
    }
}

module.exports = new PlatformService();
