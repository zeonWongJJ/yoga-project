const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireMember } = require('../middlewares/auth.middleware');

/**
 * @api {post} /api/ratings 提交老师评价
 */
router.post('/', protect, requireMember, async (req, res) => {
  const { booking_id, teacher_id, score, tags, content } = req.body;
  const memberPhone = req.user.phone;

  if (!booking_id || !teacher_id) {
    return response.error(res, '缺少必要参数', 400);
  }

  try {
    // 1. 校验预约记录是否存在且已签到
    const [bookings] = await db.query(
      "SELECT status FROM booking WHERE id = ? AND member_phone = ?", 
      [booking_id, memberPhone]
    );

    if (bookings.length === 0) return response.error(res, '未找到相关预约记录', 404);
    if (bookings[0].status !== 'checked_in') {
      return response.error(res, '只有已完成上课的记录才能评价', 400);
    }

    // 2. 插入评价
    await db.query(
      `INSERT INTO teacher_rating (booking_id, teacher_id, member_phone, score, tags, content) 
       VALUES (?, ?, ?, ?, ?, ?)`,
      [booking_id, teacher_id, memberPhone, score || 5, JSON.stringify(tags || []), content || '']
    );

    return response.success(res, null, '感谢您的评价！');
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      return response.error(res, '您已经评价过这堂课了', 400);
    }
    return response.error(res, err.message);
  }
});

/**
 * @api {get} /api/ratings/teacher/:teacher_id 获取老师的所有评价
 */
router.get('/teacher/:teacher_id', async (req, res) => {
  try {
    const { teacher_id } = req.params;
    const [rows] = await db.query(
      `SELECT r.*, m.name as member_name, m.avatar 
       FROM teacher_rating r
       JOIN member m ON r.member_phone = m.phone
       WHERE r.teacher_id = ? 
       ORDER BY r.created_at DESC`,
      [teacher_id]
    );

    return response.success(res, rows, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

module.exports = router;
