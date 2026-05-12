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
 * 课程分类管理 API (V6 智策版)
 * 职责：提供带课程计数的分类列表
 */

// GET 课程分类列表 (带课程统计)
router.get('/', async (req, res) => {
  try {
    const storeId = req.storeId || req.query.store_id || 1;
    
    // 🌟 核心改进：联表查询课程总数，对齐前端 V6 视觉需求
    const [rows] = await db.query(`
      SELECT cc.*, 
        (SELECT COUNT(*) FROM course WHERE category_id = cc.id AND status = 1) as courseCount
      FROM course_category cc
      WHERE cc.store_id = ?
    `, [storeId]);

    // 如果数据库为空，提供基础分类支持
    if (rows.length === 0) {
      const defaultCats = [
        { id: 1, name: '流瑜伽', courseCount: 0 },
        { id: 2, name: '阴瑜伽', courseCount: 0 },
        { id: 3, name: '普拉提', courseCount: 0 },
        { id: 4, name: '冥想', courseCount: 0 }
      ];
      return response.success(res, defaultCats, 'Default Categories', req);
    }

    return response.success(res, rows, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 新增分类
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const { name, description, sort_order } = req.body;
    const storeId = req.storeId || 1;
    const [result] = await db.query(
      'INSERT INTO course_category (store_id, name, description) VALUES (?, ?, ?)',
      [storeId, name, description || '']
    );
    return response.success(res, { id: result.insertId }, '创建成功', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 删除分类
router.delete('/:id', protect, requireAdmin, async (req, res) => {
  try {
    const { id } = req.params;
    // 检查是否有课程正在使用该分类
    const [courses] = await db.query('SELECT id FROM course WHERE category_id = ? LIMIT 1', [id]);
    if (courses.length > 0) {
      return response.error(res, '该分类下已有课程，无法删除', 400);
    }
    await db.query('DELETE FROM course_category WHERE id = ?', [id]);
    return response.success(res, null, '删除成功', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

module.exports = router;
