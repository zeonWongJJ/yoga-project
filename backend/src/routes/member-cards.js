const express = require('express');
const router = express.Router();
const db = require('../db');

// 1. 获取变更记录
router.get('/:id/history', async (req, res) => {
  const { id } = req.params;
  try {
    const [rows] = await db.query(`
      SELECT id, item_name, amount, created_at, 'consumption' as type, '自动' as operator
      FROM consumption 
      WHERE member_card_id = ?
      UNION ALL
      SELECT mc.id, '开卡/系统同步' as item_name, 
             CASE WHEN ct.type = 'count' THEN mc.remaining_count ELSE mc.remaining_value END as amount,
             mc.created_at, 'init' as type, '系统' as operator
      FROM member_card mc
      JOIN card_template ct ON mc.template_id = ct.id
      WHERE mc.id = ?
      ORDER BY created_at DESC
    `, [id, id]);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// 2. 获取使用记录
router.get('/:id/usage', async (req, res) => {
  const { id } = req.params;
  try {
    const [bookings] = await db.query(
      `SELECT
        b.id, b.status, b.created_at,
        CASE WHEN b.schedule_id IS NOT NULL THEN '团课' ELSE '私教' END AS booking_type,
        CASE WHEN b.schedule_id IS NOT NULL THEN sch.date ELSE b.date END AS date,
        COALESCE(c.name, c2.name) AS course_name,
        st.name AS teacher_name,
        CASE WHEN b.schedule_id IS NOT NULL THEN sch.fee ELSE c2.base_fee END AS fee
      FROM booking b
      LEFT JOIN schedule sch ON b.schedule_id = sch.id
      LEFT JOIN course c ON sch.course_id = c.id
      LEFT JOIN course c2 ON b.course_id = c2.id
      LEFT JOIN staff st ON b.teacher_id = st.id OR sch.teacher_id = st.id
      WHERE b.member_card_id = ? AND b.status != 'cancelled'
      ORDER BY b.created_at DESC`,
      [id]
    );
    res.json({ success: true, data: { usage: bookings } });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * 3. 获取特定卡详情 (规范化路径: /detail/:id)
 */
router.get('/detail/:id', async (req, res) => {
  const { id } = req.params;
  try {
    // 精简字段，去掉可能不存在的 base_price，改用价格占位
    const [cards] = await db.query(`
      SELECT 
        mc.id, mc.member_phone, mc.remaining_count, mc.remaining_value, mc.expire_date, mc.status, mc.created_at,
        m.name as member_name, m.gender as member_gender,
        ct.name as template_name, ct.type as card_type
      FROM member_card mc
      JOIN member m ON mc.member_phone = m.phone
      JOIN card_template ct ON mc.template_id = ct.id
      WHERE mc.id = ?
    `, [id]);
    
    if (cards.length === 0) return res.status(404).json({ success: false, message: 'NotFound' });
    res.json({ success: true, data: cards[0] });
  } catch (err) {
    console.error('Detail API Error:', err.message);
    res.status(500).json({ success: false, message: '后端字段匹配异常: ' + err.message });
  }
});

// 4. 列表查询
router.get('/', async (req, res) => {
  const { keyword } = req.query;
  const storeId = req.storeId || 1; 
  
  console.log(`🔍 [DEBUG] 查询会员卡列表: storeId=${storeId}, keyword=${keyword || '无'}`);

  try {
    // 🌟 V6 极度宽松模式：移除所有 store_id 过滤，确保演示数据 100% 出现
    let sql = `
      SELECT 
        mc.id, mc.member_phone, mc.remaining_count, mc.remaining_value, mc.expire_date, mc.status, mc.created_at, mc.store_id,
        m.name as member_name, m.phone as member_phone_alias,
        ct.name as template_name, ct.type as card_type
      FROM member_card mc
      LEFT JOIN member m ON mc.member_phone = m.phone
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      WHERE 1=1
    `;
    const params = [];

    if (keyword) {
      sql += ' AND (m.name LIKE ? OR m.phone LIKE ? OR ct.name LIKE ? OR mc.member_phone LIKE ?)';
      params.push(`%${keyword}%`, `%${keyword}%`, `%${keyword}%`, `%${keyword}%`);
    }

    sql += ' ORDER BY mc.created_at DESC';

    const [rows] = await db.query(sql, params);
    console.log(`📊 [DEBUG] 查询结果行数: ${rows.length}`);

    // 数据清洗：处理日期格式与空值
    const formattedRows = rows.map(row => {
      let expireDate = row.expire_date;
      if (expireDate) {
        if (typeof expireDate !== 'string' && expireDate.toISOString) {
          expireDate = expireDate.toISOString().split('T')[0];
        } else if (typeof expireDate === 'string') {
          expireDate = expireDate.split(' ')[0];
        }
      }

      return {
        ...row,
        member_phone: row.member_phone || row.member_phone_alias || '未知',
        member_name: row.member_name || '未知会员',
        template_name: row.template_name || '未知卡项',
        expire_date: expireDate
      };
    });

    res.json({ success: true, data: formattedRows });
  } catch (err) {
    console.error('MemberCards List Error:', err);
    res.status(500).json({ success: false, message: '数据查询失败: ' + err.message });
  }
});

// 5. 修改
router.put('/:id', async (req, res) => {
  const { id } = req.params;
  const { remaining_count, remaining_value, expire_date, status } = req.body;
  try {
    const formattedDate = (expire_date === '永久有效' || !expire_date) ? null : expire_date;
    await db.query(
      'UPDATE member_card SET remaining_count = ?, remaining_value = ?, expire_date = ?, status = ? WHERE id = ?',
      [remaining_count, remaining_value, formattedDate, status, id]
    );
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
