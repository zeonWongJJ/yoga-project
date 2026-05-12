const express = require('express');
const router = express.Router();
const db = require('../db');
const JwtUtils = require('../utils/jwt');
const { protect } = require('../middlewares/auth.middleware');
const response = require('../utils/response');

const verificationCodes = new Map();

function sanitizeAdminUser(user) {
    const {
        password_hash,
        password,
        ...safeUser
    } = user || {};

    return safeUser;
}

// =============================================
// 1. 管理员轨道 (Admin Track)
// =============================================

/**
 * @api {post} /api/auth/admin/login 管理员登录
 */
router.post('/admin/login', async (req, res) => {
    try {
        const { username, password } = req.body;
        if (!username || !password) return response.error(res, '请输入账号密码');

        // 查询管理员账号
        const [users] = await db.query('SELECT * FROM admin_user WHERE username = ?', [username]);
        
        // 🌟 安全增强：使用 bcrypt 校验哈希密码
        const bcrypt = require('bcryptjs');
        if (users.length === 0 || !(await bcrypt.compare(password, users[0].password_hash))) {
            return response.error(res, '账号或密码错误');
        }
        
        const user = users[0];
        
        // 获取关联门店
        const [stores] = await db.query(`
            SELECT s.id, s.name, aus.is_primary 
            FROM admin_user_store aus 
            JOIN store s ON aus.store_id = s.id 
            WHERE aus.user_id = ?
        `, [user.id]);

        // 获取权限码
        const [perms] = await db.query(`
            SELECT DISTINCT p.code 
            FROM admin_user_role aur 
            JOIN admin_role_permission arp ON aur.role_id = arp.role_id 
            JOIN admin_permission p ON arp.permission_id = p.id 
            WHERE aur.user_id = ?
        `, [user.id]);

        const permissions = perms.map(p => p.code);
        const storeIds = stores.map(s => s.id);
        const primaryStoreId = stores.find(s => s.is_primary)?.id || stores[0]?.id || 1;

        // 生成管理员 Token
        const token = JwtUtils.generateToken({ 
            id: user.id, 
            username: user.username, 
            type: 'admin',
            is_platform_user: user.user_type === 'platform',
            storeId: primaryStoreId,
            storeIds,
            permissions
        });

        return response.success(res, { user: sanitizeAdminUser(user), token, stores, permissions }, '登录成功', req);
    } catch (err) { return response.error(res, err.message); }
});

/**
 * @api {get} /api/auth/admin/me 获取当前管理员信息
 */
router.get('/admin/me', protect, async (req, res) => {
    try {
        if (req.user.type !== 'admin') return response.error(res, '身份不匹配', 403);
        
        const [users] = await db.query('SELECT id, username, real_name, user_type FROM admin_user WHERE id = ?', [req.user.id]);
        if (users.length === 0) return response.error(res, '账号不存在', 404);
        
        const user = users[0];
        user.is_platform_user = user.user_type === 'platform';
        
        // 实时补全门店与权限
        const [stores] = await db.query('SELECT s.id, s.name FROM admin_user_store aus JOIN store s ON aus.store_id = s.id WHERE aus.user_id = ?', [user.id]);
        user.stores = stores;
        
        return response.success(res, user, 'Admin Profile', req);
    } catch (err) { return response.error(res, err.message); }
});

// =============================================
// 2. 会员轨道 (Member Track)
// =============================================

/**
 * @api {post} /api/auth/member/send-code 发送验证码
 */
router.post('/member/send-code', async (req, res) => {
    const { phone } = req.body;
    if (!phone) return response.error(res, '手机号必填');
    if (!/^1\d{10}$/.test(phone)) return response.error(res, '手机号格式不正确');

    const code = Math.floor(100000 + Math.random() * 900000).toString();
    verificationCodes.set(phone, { code, expires: Date.now() + 5 * 60 * 1000 });

    if (process.env.NODE_ENV !== 'production') {
        console.log(`[V6 Member Auth] 验证码: ${phone} -> ${code}`);
    }

    const data = process.env.NODE_ENV !== 'production' ? { devCode: code } : null;
    return response.success(res, data, '验证码已发送', req);
});

/**
 * @api {post} /api/auth/member/login 会员登录
 */
router.post('/member/login', async (req, res) => {
    try {
        const { phone, code } = req.body;
        if (!/^1\d{10}$/.test(phone || '')) return response.error(res, '手机号格式不正确');
        if (!/^\d{6}$/.test(code || '')) return response.error(res, '验证码格式不正确');

        // 测试桩
        const isTest = process.env.NODE_ENV !== 'production' && phone === '13800138000' && code === '000000';
        if (!isTest) {
            const stored = verificationCodes.get(phone);
            if (!stored || stored.code !== code || Date.now() > stored.expires) return response.error(res, '验证码错误');
            verificationCodes.delete(phone);
        }

        const [members] = await db.query('SELECT * FROM member WHERE phone = ?', [phone]);
        let member;
        if (members.length === 0) {
            // 自动注册
            await db.query('INSERT INTO member (phone, name, status) VALUES (?, ?, 1)', [phone, `新会员${phone.slice(-4)}`]);
            const [newM] = await db.query('SELECT * FROM member WHERE phone = ?', [phone]);
            member = newM[0];
        } else {
            member = members[0];
        }

        const token = JwtUtils.generateToken({ phone: member.phone, type: 'member' });
        return response.success(res, { member, token }, '会员登录成功', req);
    } catch (err) { return response.error(res, err.message); }
});

/**
 * @api {get} /api/auth/member/me 获取会员个人信息与资产
 */
router.get('/member/me', protect, async (req, res) => {
    try {
        if (req.user.type !== 'member') return response.error(res, '身份不匹配', 403);
        
        const [members] = await db.query('SELECT * FROM member WHERE phone = ?', [req.user.phone]);
        if (members.length === 0) return response.error(res, '会员不存在', 404);
        
        const member = members[0];
        // 聚合卡项资产
        const [cards] = await db.query(`
            SELECT mc.*, ct.name as template_name, ct.type as card_type 
            FROM member_card mc 
            JOIN card_template ct ON mc.template_id = ct.id 
            WHERE mc.member_phone = ? AND mc.status = 1
        `, [member.phone]);
        
        member.cards = cards;
        return response.success(res, member, 'Member Profile', req);
    } catch (err) { return response.error(res, err.message); }
});

// =============================================
// 3. 兼容层 (保留旧接口重定向或分发)
// =============================================
router.post('/login', (req, res) => {
    if (req.body.username) return res.redirect(307, '/api/auth/admin/login');
    return res.redirect(307, '/api/auth/member/login');
});

router.get('/me', protect, (req, res) => {
    if (req.user.type === 'admin') return res.redirect(307, '/api/auth/admin/me');
    return res.redirect(307, '/api/auth/member/me');
});

module.exports = router;
