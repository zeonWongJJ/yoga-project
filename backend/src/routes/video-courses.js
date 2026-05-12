const express = require('express');
const router = express.Router();
const db = require('../db');
const { success, error } = require('../utils/response');

/**
 * 获取视频课程列表 (跟练)
 * GET /api/video-courses
 */
router.get('/', async (req, res) => {
  try {
    const finalStoreId = req.storeId || req.query.store_id || 1;
    const { category, difficulty } = req.query;
    let sql = 'SELECT * FROM video_course WHERE store_id = ? AND status = 1';
    const params = [finalStoreId];

    if (category) {
      sql += ' AND category = ?';
      params.push(category);
    }
    if (difficulty) {
      sql += ' AND difficulty = ?';
      params.push(difficulty);
    }

    sql += ' ORDER BY created_at DESC';
    const [rows] = await db.query(sql, params);
    success(res, rows);
  } catch (err) {
    error(res, '获取视频课程失败: ' + err.message);
  }
});

/**
 * 获取视频详情
 * GET /api/video-courses/:id
 */
router.get('/:id', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM video_course WHERE id = ?', [req.params.id]);
    if (rows.length === 0) return error(res, '视频课程不存在', 404);
    success(res, rows[0]);
  } catch (err) {
    error(res, '获取视频详情失败: ' + err.message);
  }
});

module.exports = router;
