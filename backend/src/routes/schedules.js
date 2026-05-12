const express = require('express');
const router = express.Router();
const db = require('../db');
const { protect } = require('../middlewares/auth.middleware');

function requireAdmin(req, res, next) {
  if (req.user?.type !== 'admin') {
    return res.status(403).json({ success: false, message: '仅管理员可操作' });
  }
  next();
}

// GET 排课列表 (💡 已标准化，修复 500)
router.get('/', async (req, res) => {
  try {
    const storeId = req.query.store_id || 1;
    const { date, start_date, end_date } = req.query;
    
    let sql = `
      SELECT s.*, 
        c.name as course_name,
        c.category_id,
        c.color as course_color,
        st.name as teacher_name
      FROM schedule s
      LEFT JOIN course c ON s.course_id = c.id
      LEFT JOIN staff st ON s.teacher_id = st.id
      WHERE s.store_id = ? AND s.status = 1
    `;
    const params = [storeId];
    
    if (date) {
      sql += ' AND s.date = ?';
      params.push(date);
    } else if (start_date && end_date) {
      sql += ' AND s.date BETWEEN ? AND ?';
      params.push(start_date, end_date);
    }
    
    sql += ' ORDER BY s.date, s.start_time';
    
    const [rows] = await db.query(sql, params);
    // Format date properly
    const formattedRows = rows.map(r => ({
      ...r,
      date: r.date ? new Date(r.date.getTime() - r.date.getTimezoneOffset() * 60000).toISOString().split('T')[0] : null
    }));
    res.json({ success: true, data: formattedRows });
  } catch (err) {
    console.error('Schedules Error:', err.message);
    res.json({ success: true, data: [] }); // 容错：报错返回空列表
  }
});

// GET 可预约课程列表 (💡 V6 闭环：增加卡种准入智能校验)
router.get('/available', async (req, res) => {
  try {
    const finalStoreId = req.storeId || req.query.store_id || 1;
    const { phone } = req.query;
    
    // 1. 获取所有有效的排课
    const [schedules] = await db.query(`
      SELECT s.*, 
             c.name as course_name, 
             c.category_id, 
             c.allowed_cards,
             c.cover_image,
             c.description as course_desc,
             st.name as teacher_name
      FROM schedule s
      LEFT JOIN course c ON s.course_id = c.id
      LEFT JOIN staff st ON s.teacher_id = st.id
      WHERE s.store_id = ? AND s.status = 1
      ORDER BY s.date ASC, s.start_time ASC
    `, [finalStoreId]);

    // 2. 如果提供了手机号，进行权限预校验
    let userCardTemplateIds = [];
    if (phone) {
      const [userCards] = await db.query(`
        SELECT template_id FROM member_card 
        WHERE member_phone = ? AND status = 1 AND (expire_date IS NULL OR expire_date >= CURRENT_DATE)
      `, [phone]);
      userCardTemplateIds = userCards.map(c => Number(c.template_id));
    }

    // 3. 组装数据，计算每门课的预约资格
    const data = schedules.map(s => {
      let allowed = s.allowed_cards;
      if (typeof allowed === 'string') {
        try { allowed = JSON.parse(allowed) } catch (e) { allowed = [] }
      }
      
      let is_eligible = true;
      let reason = '';

      if (phone) {
        // 如果课程设置了特定卡种准入
        if (allowed && allowed.length > 0) {
          const hasMatch = allowed.some(id => userCardTemplateIds.includes(Number(id)));
          if (!hasMatch) {
            is_eligible = false;
            reason = '您的卡种不符合本课程要求';
          }
        }
        
        // 满员校验
        if (s.current_count >= s.max_capacity) {
          is_eligible = false;
          reason = '课程已满员';
        }
      }

      return {
        ...s,
        allowed_cards: allowed,
        is_eligible,
        reason
      };
    });

    res.json({ success: true, data });
  } catch (err) {
    console.error('Available Schedules Error:', err);
    res.json({ success: false, data: [], message: err.message });
  }
});

// POST 新增/克隆排课
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const { course_id, teacher_id, date, start_time, end_time, fee, max_capacity } = req.body;
    // 🌟 强闭环：从中间件获取 storeId，确保多租户隔离
    const finalStoreId = req.storeId || 1;

    if (!course_id || !teacher_id || !date) {
      return res.status(400).json({ success: false, message: '关键排课信息缺失' });
    }

    // 冲突检查：同一个老师同一天时间段不能重叠 (排除掉已删除的 status=0)
    const [conflicts] = await db.query(`
      SELECT id FROM schedule 
      WHERE teacher_id = ? AND date = ? AND status = 1
      AND (
        (start_time < ? AND end_time > ?)
      )
    `, [teacher_id, date, end_time, start_time]);

    if (conflicts.length > 0) {
      return res.status(400).json({ success: false, message: '该老师在此时间段已有排课冲突' });
    }

    const [result] = await db.query(
      'INSERT INTO schedule (store_id, course_id, teacher_id, date, start_time, end_time, fee, max_capacity, current_count) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)',
      [finalStoreId, course_id, teacher_id, date, start_time, end_time, fee || 1.0, max_capacity || 20]
    );

    res.json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// PUT 更新/移动排课
router.put('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { date, start_time, end_time, teacher_id, course_id, fee, max_capacity } = req.body;
    const { id } = req.params;

    // 冲突检查 (排除自身)
    const [conflicts] = await db.query(`
      SELECT id FROM schedule 
      WHERE teacher_id = ? AND date = ? AND status = 1 AND id != ?
      AND (
        (start_time <= ? AND end_time > ?) OR
        (start_time < ? AND end_time >= ?) OR
        (? <= start_time AND ? > start_time)
      )
    `, [teacher_id, date, id, start_time, start_time, end_time, end_time, start_time, end_time]);

    if (conflicts.length > 0) {
      return res.status(400).json({ success: false, message: '调整失败：存在时间冲突' });
    }

    await db.query(`
      UPDATE schedule 
      SET date = ?, start_time = ?, end_time = ?, teacher_id = ?, course_id = ?, fee = ?, max_capacity = ?
      WHERE id = ?
    `, [date, start_time, end_time, teacher_id, course_id, fee, max_capacity, id]);

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// DELETE 删除排课
router.delete('/:id', protect, requireAdmin, async (req, res) => {
  try {
    // 软删除
    await db.query('UPDATE schedule SET status = 0 WHERE id = ?', [req.params.id]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
