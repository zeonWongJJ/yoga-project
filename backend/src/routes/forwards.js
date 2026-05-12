/**
 * 转发 API
 * 记录转发行为
 */
const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireMember } = require('../middlewares/auth.middleware');

// ============================================
// 记录转发
// ============================================
router.post('/', protect, requireMember, async (req, res) => {
  try {
    const { dynamic_id } = req.body;
    const userId = req.user.phone;
    
    if (!dynamic_id) {
      return response.error(res, '缺少必填字段：动态ID', 400);
    }
    
    // 验证动态是否存在
    const [dynamics] = await db.query(
      'SELECT * FROM dynamic WHERE id = ? AND deleted_at IS NULL AND status = 1',
      [dynamic_id]
    );
    
    if (dynamics.length === 0) {
      return response.error(res, '动态不存在或未发布', 404);
    }
    
    // 记录转发
    const [result] = await db.query(
      'INSERT INTO forward (dynamic_id, user_id) VALUES (?, ?)',
      [dynamic_id, userId]
    );
    
    // 更新转发数
    await db.query(
      'UPDATE dynamic SET forward_count = forward_count + 1 WHERE id = ?',
      [dynamic_id]
    );
    
    return response.success(res, { id: result.insertId }, '转发成功');
  } catch (err) {
    console.error('记录转发失败:', err);
    return response.error(res, err.message);
  }
});

// ============================================
// 获取转发记录
// ============================================
router.get('/dynamic/:dynamic_id', async (req, res) => {
  try {
    const { dynamic_id } = req.params;
    const { page = 1, pageSize = 20 } = req.query;
    
    const [rows] = await db.query(`
      SELECT f.*, m.name as nickname, m.avatar
      FROM forward f
      LEFT JOIN member m ON f.user_id = m.phone
      WHERE f.dynamic_id = ?
      ORDER BY f.created_at DESC
      LIMIT ? OFFSET ?
    `, [dynamic_id, parseInt(pageSize), (parseInt(page) - 1) * parseInt(pageSize)]);
    
    return response.success(res, rows);
  } catch (err) {
    console.error('获取转发记录失败:', err);
    return response.error(res, err.message);
  }
});

module.exports = router;
