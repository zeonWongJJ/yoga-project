const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireAdmin } = require('../middlewares/auth.middleware');

/**
 * 轮播图管理 API (V6 智策版)
 */

// 获取指定门店的轮播图
router.get('/', async (req, res) => {
  try {
    const storeId = req.storeId || req.query.store_id || 1;
    const [rows] = await db.query(
      'SELECT * FROM banner WHERE store_id = ? AND status = 1 ORDER BY sort_order ASC',
      [storeId]
    );
    return response.success(res, rows, 'Success', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 保存/更新轮播图
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const { image_url, link_url, sort_order } = req.body;
    const storeId = req.storeId || 1;
    const [result] = await db.query(
      'INSERT INTO banner (store_id, image_url, link_url, sort_order) VALUES (?, ?, ?, ?)',
      [storeId, image_url, link_url, sort_order || 0]
    );
    return response.success(res, { id: result.insertId }, '上传成功', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

// 批量同步/保存轮播图
router.post('/sync', protect, requireAdmin, async (req, res) => {
  try {
    const { banners } = req.body;
    const storeId = req.storeId || 1;
    
    // 💡 简单实现：先删后插，保证顺序
    await db.query('DELETE FROM banner WHERE store_id = ?', [storeId]);
    
    if (banners && banners.length > 0) {
      const values = banners.map((b, idx) => [storeId, b.image_url, b.link_url || '', idx]);
      await db.query(
        'INSERT INTO banner (store_id, image_url, link_url, sort_order) VALUES ?',
        [values]
      );
    }
    
    return response.success(res, null, '同步成功', req);
  } catch (err) {
    return response.error(res, err.message);
  }
});

module.exports = router;
