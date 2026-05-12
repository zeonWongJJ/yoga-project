const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireAdmin } = require('../middlewares/auth.middleware');

/**
 * 课程管理 API (V6 智策版)
 */

// 获取课程列表
router.get('/', async (req, res) => {
  try {
    const storeId = req.storeId || req.query.store_id || 1;
    // 🌟 联表查询：带上分类名称，对齐前端展示需求
    const [rows] = await db.query(`
      SELECT c.*, cc.name as category_name
      FROM course c
      LEFT JOIN course_category cc ON c.category_id = cc.id
      WHERE c.store_id = ? AND c.status = 1
    `, [storeId]);
    return response.success(res, rows, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 创建课程
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const {
      store_id, category_id, name, duration, base_fee,
      teacher_id, description, allowed_cards,
      min_booking_duration, max_booking_duration, advance_booking_hours,
      difficulty, capacity, max_waiting_list, color, cover_image,
      auto_check_in, allow_cancel, cancel_before_min, min_people, auto_cancel
    } = req.body;

    const finalStoreId = req.storeId || store_id || 1;
    
    const [result] = await db.query(`
      INSERT INTO course (
        store_id, category_id, name, duration, base_fee, teacher_id, description, 
        allowed_cards, min_booking_duration, max_booking_duration, advance_booking_hours,
        difficulty, capacity, max_waiting_list, color, cover_image,
        auto_check_in, allow_cancel, cancel_before_min, min_people, auto_cancel
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      finalStoreId, category_id, name, duration || 60, base_fee || 0, teacher_id, description || '',
      JSON.stringify(allowed_cards || []),
      min_booking_duration || 30, max_booking_duration || 120, advance_booking_hours || null,
      difficulty || 3, capacity || 20, max_waiting_list || 5,
      color || '#EF8D65', cover_image || null,
      auto_check_in || 0, allow_cancel || 1, cancel_before_min || 60,
      min_people || 2, auto_cancel || 1
    ]);
    
    return response.success(res, { id: result.insertId }, '课程创建成功', req);
  } catch (err) {
    console.error('Course Create Error:', err);
    return response.error(res, err.message);
  }
});

// 获取课程详情 (使用显式路径，防止冲突)
router.get('/detail/:id', async (req, res) => {
  const { id } = req.params;
  console.log(`🔍 [DEBUG] 获取课程详情: id=${id}`);
  try {
    const [rows] = await db.query('SELECT * FROM course WHERE id = ?', [id]);
    console.log(`📊 [DEBUG] 查询结果: ${rows.length} 行`);
    if (rows.length === 0) {
      console.warn(`⚠️ [WARN] 课程不存在: id=${id}`);
      return response.error(res, '课程不存在', 404);
    }
    
    const course = rows[0];
    // 处理 JSON 字段
    if (typeof course.allowed_cards === 'string') {
      try { course.allowed_cards = JSON.parse(course.allowed_cards); } catch (e) { course.allowed_cards = []; }
    }
    
    return response.success(res, course, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 更新课程
router.put('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;
    const {
      category_id, name, duration, base_fee,
      teacher_id, description, allowed_cards,
      min_booking_duration, max_booking_duration, advance_booking_hours,
      difficulty, capacity, max_waiting_list, color, cover_image,
      auto_check_in, allow_cancel, cancel_before_min, min_people, auto_cancel
    } = req.body;

    await db.query(`
      UPDATE course SET 
        category_id = ?, name = ?, duration = ?, base_fee = ?, teacher_id = ?, 
        description = ?, allowed_cards = ?, min_booking_duration = ?, 
        max_booking_duration = ?, advance_booking_hours = ?, difficulty = ?, 
        capacity = ?, max_waiting_list = ?, color = ?, cover_image = ?,
        auto_check_in = ?, allow_cancel = ?, cancel_before_min = ?, 
        min_people = ?, auto_cancel = ?
      WHERE id = ?
    `, [
      category_id, name, duration, base_fee, teacher_id, description,
      JSON.stringify(allowed_cards || []),
      min_booking_duration, max_booking_duration, advance_booking_hours,
      difficulty, capacity, max_waiting_list, color, cover_image,
      auto_check_in, allow_cancel, cancel_before_min, min_people, auto_cancel,
      id
    ]);
    
    return response.success(res, null, '课程更新成功', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});
module.exports = router;
