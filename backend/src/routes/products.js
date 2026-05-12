const express = require('express');
const router = express.Router();
const db = require('../db');
const { success, error } = require('../utils/response');

/**
 * 获取商品列表
 * GET /api/products
 */
router.get('/', async (req, res) => {
  try {
    const storeId = req.storeId || req.query.store_id || 1;
    const { category } = req.query;
    let sql = 'SELECT * FROM product WHERE store_id = ? AND status = 1';
    const params = [storeId];

    if (category) {
      sql += ' AND category = ?';
      params.push(category);
    }

    sql += ' ORDER BY created_at DESC';
    const [rows] = await db.query(sql, params);
    success(res, rows);
  } catch (err) {
    error(res, '获取商品列表失败: ' + err.message);
  }
});

/**
 * 获取商品详情
 * GET /api/products/:id
 */
router.get('/:id', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM product WHERE id = ?', [req.params.id]);
    if (rows.length === 0) return error(res, '商品不存在', 404);
    success(res, rows[0]);
  } catch (err) {
    error(res, '获取商品详情失败: ' + err.message);
  }
});

module.exports = router;
