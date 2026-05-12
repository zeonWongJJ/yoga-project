/**
 * 点赞 API
 * V2.1 Schema Alignment
 */
const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireMember } = require('../middlewares/auth.middleware');

// ============================================
// 点赞/取消点赞
// ============================================
router.post('/toggle', protect, requireMember, async (req, res) => {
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
    
    // 检查是否已点赞 (user_id 此时为 phone)
    const [existing] = await db.query(
      'SELECT * FROM like_record WHERE dynamic_id = ? AND user_id = ?',
      [dynamic_id, userId]
    );
    
    if (existing.length > 0) {
      // 已点赞，取消点赞
      await db.query(
        'DELETE FROM like_record WHERE dynamic_id = ? AND user_id = ?',
        [dynamic_id, userId]
      );
      
      // 更新动态点赞数
      await db.query(
        'UPDATE dynamic SET like_count = GREATEST(like_count - 1, 0) WHERE id = ?',
        [dynamic_id]
      );
      
      return response.success(res, { liked: false }, '取消点赞成功');
    } else {
      // 未点赞，添加点赞
      await db.query(
        'INSERT INTO like_record (dynamic_id, user_id) VALUES (?, ?)',
        [dynamic_id, userId]
      );
      
      // 更新动态点赞数
      await db.query(
        'UPDATE dynamic SET like_count = like_count + 1 WHERE id = ?',
        [dynamic_id]
      );
      
      return response.success(res, { liked: true }, '点赞成功');
    }
  } catch (err) {
    console.error('点赞操作失败:', err);
    return response.error(res, err.message);
  }
});

// ============================================
// 检查是否已点赞
// ============================================
router.get('/check', protect, requireMember, async (req, res) => {
  try {
    const { dynamic_id } = req.query;
    const userId = req.user.phone;
    
    if (!dynamic_id) {
      return response.error(res, '缺少必填字段：动态ID', 400);
    }
    
    const [existing] = await db.query(
      'SELECT * FROM like_record WHERE dynamic_id = ? AND user_id = ?',
      [dynamic_id, userId]
    );
    
    return response.success(res, { liked: existing.length > 0 });
  } catch (err) {
    console.error('检查点赞状态失败:', err);
    return response.error(res, err.message);
  }
});

// ============================================
// 获取点赞用户列表
// ============================================
router.get('/dynamic/:dynamic_id', async (req, res) => {
  try {
    const { dynamic_id } = req.params;
    const { page = 1, pageSize = 20 } = req.query;
    
    const [rows] = await db.query(`
      SELECT l.*, m.name as nickname, m.avatar
      FROM like_record l
      LEFT JOIN member m ON l.user_id = m.phone
      WHERE l.dynamic_id = ?
      ORDER BY l.created_at DESC
      LIMIT ? OFFSET ?
    `, [dynamic_id, parseInt(pageSize), (parseInt(page) - 1) * parseInt(pageSize)]);
    
    return response.success(res, rows);
  } catch (err) {
    console.error('获取点赞列表失败:', err);
    return response.error(res, err.message);
  }
});

module.exports = router;
