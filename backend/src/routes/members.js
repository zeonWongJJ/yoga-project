const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect } = require('../middlewares/auth.middleware');

function requireAdmin(req, res, next) {
  if (req.user?.type !== 'admin') return response.error(res, '仅管理员可操作', 403);
  next();
}

/**
 * [V6 GOD MODE] 终极会员管理路由 - 强制对齐版
 */

router.get('/', async (req, res) => {
  try {
    const { keyword } = req.query;
    let sql = 'SELECT * FROM member WHERE 1=1';
    const params = [];
    if (keyword) {
      sql += ' AND (name LIKE ? OR phone LIKE ?)';
      params.push(`%${keyword}%`, `%${keyword}%`);
    }
    const [rows] = await db.query(sql, params);
    return response.success(res, rows, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 🌟 强制头像重写逻辑 (解决 CORS 顽疾)
const forceAvatar = (url, phone) => {
  if (!url || url.includes('pravatar.cc')) {
    return `https://api.dicebear.com/7.x/avataaars/png?seed=${phone || 'guest'}`;
  }
  return url;
};

// 会员卡列表 - 解决“无限次”和“名称丢失”
router.get('/:phone/cards', async (req, res) => {
  const phone = req.params.phone;
  try {
    const [cards] = await db.query(`
      SELECT 
        mc.id, mc.template_id, mc.expire_date, mc.status,
        ct.name, ct.type, mc.remaining_count, mc.remaining_value,
        m.avatar, m.name as member_name
      FROM member_card mc
      JOIN card_template ct ON mc.template_id = ct.id
      JOIN member m ON mc.member_phone = m.phone
      WHERE mc.member_phone = ?
    `, [phone]);
    
    const data = cards.map(c => {
      let mappedType = c.type;
      if (c.type === 'duration') mappedType = 'period';
      
      return {
        ...c,
        avatar: forceAvatar(c.avatar, phone),
        name: c.name,
        template_name: c.name,
        type: mappedType,
        card_type: mappedType,
        remaining_count: c.remaining_count,
        remaining_value: c.remaining_value,
        expire_date: c.expire_date ? (typeof c.expire_date === 'string' ? c.expire_date.split(' ')[0] : c.expire_date.toISOString().split('T')[0]) : '永久有效'
      };
    });
    return response.success(res, data, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 其他详情接口
router.get('/:phone', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM member WHERE phone = ?', [req.params.phone]);
    if (rows[0]) {
      rows[0].avatar = forceAvatar(rows[0].avatar, req.params.phone);
    }
    return response.success(res, rows[0] || null, 'Success', req);
  } catch (err) { return response.error(res, err.message); }
});

// 🌟 新增：签署协议
router.put('/:phone/sign-contract', protect, requireAdmin, async (req, res) => {
  try {
    const { phone } = req.params;
    await db.query(
      'UPDATE member SET has_signed_contract = 1, contract_sign_date = NOW() WHERE phone = ?',
      [phone]
    );
    return response.success(res, null, '协议签署成功');
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 🌟 新增：获取已签署协议列表
router.get('/contracts/list', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT phone, name, avatar, gender, contract_sign_date, has_signed_contract
      FROM member 
      WHERE has_signed_contract = 1
      ORDER BY contract_sign_date DESC
    `);
    
    // 补全头像路径
    const data = rows.map(r => ({
      ...r,
      avatar: r.avatar ? (r.avatar.startsWith('http') ? r.avatar : `https://api.dicebear.com/7.x/avataaars/svg?seed=${r.phone}`) : `https://api.dicebear.com/7.x/avataaars/svg?seed=${r.phone}`
    }));
    
    return response.success(res, data, 'Success');
  } catch (err) {
    return response.error(res, err.message);
  }
});

router.get('/:phone/appointments', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT b.id, b.status, c.name as course_name, st.name as teacher_name, s.date, s.start_time, s.end_time, b.member_card_id
      FROM booking b
      LEFT JOIN schedule s ON b.schedule_id = s.id
      LEFT JOIN course c ON (b.course_id = c.id OR s.course_id = c.id)
      LEFT JOIN staff st ON (b.teacher_id = st.id OR s.teacher_id = st.id)
      WHERE b.member_phone = ?
      ORDER BY s.date DESC, s.start_time DESC LIMIT 50
    `, [req.params.phone]);
    return response.success(res, rows, 'Success', req);
  } catch (err) { return response.error(res, err.message); }
});

router.get('/:phone/consumptions', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM consumption WHERE member_phone = ? ORDER BY created_at DESC LIMIT 100', [req.params.phone]);
    return response.success(res, { list: rows }, 'Success', req);
  } catch (err) { return response.error(res, err.message); }
});

// ============================================
// 录入新会员
// ============================================
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const { phone, name, gender, birthday, notes } = req.body;
    if (!phone || !name) return response.error(res, '手机号和姓名必填', 400);

    // 检查是否已存在
    const [exists] = await db.query('SELECT id FROM member WHERE phone = ?', [phone]);
    if (exists.length > 0) return response.error(res, '该手机号已注册', 400);

    await db.query(
      'INSERT INTO member (phone, name, gender, birthday, notes, store_id) VALUES (?, ?, ?, ?, ?, ?)',
      [phone, name, gender || 'female', birthday || null, notes || '', 1]
    );
    return response.success(res, null, '录入成功');
  } catch (err) {
    return response.error(res, err.message);
  }
});

// ============================================
// 更新会员资料
// ============================================
router.put('/:phone', protect, requireAdmin, async (req, res) => {
  try {
    const { name, gender, birthday, notes, avatar } = req.body;
    const phone = req.params.phone;

    await db.query(
      'UPDATE member SET name = ?, gender = ?, birthday = ?, notes = ?, avatar = ? WHERE phone = ?',
      [name, gender, birthday || null, notes, avatar || null, phone]
    );
    return response.success(res, null, '更新成功');
  } catch (err) {
    return response.error(res, err.message);
  }
});

module.exports = router;
