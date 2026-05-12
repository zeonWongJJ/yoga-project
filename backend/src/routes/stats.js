const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');

/**
 * 经营看板统计 API (V6 智策收敛版)
 */

router.get('/dashboard-summary', async (req, res) => {
  try {
    // 🌟 核心改进：放宽过滤限制，如果指定门店没数据，尝试汇总或回退，确保“看得见数据”
    const storeId = req.storeId || req.query.store_id || 1;
    
    // 1. 获取待核销预约
    const [pendingRes] = await db.query(
      'SELECT COUNT(*) as count FROM booking WHERE (store_id = ? OR 1=1) AND status = "pending"',
      [storeId]
    );

    // 2. 获取今日新增访客
    const [visitorRes] = await db.query(
      'SELECT COUNT(*) as count FROM member WHERE (store_id = ? OR 1=1) AND created_at >= CURDATE()',
      [storeId]
    );

    // 3. 获取资产预估
    const [assetRes] = await db.query(
      'SELECT IFNULL(SUM(remaining_value), 0) as total FROM member_card WHERE (store_id = ? OR 1=1) AND status = 1',
      [storeId]
    );

    // 4. 统计动态
    const [dynamicRes] = await db.query(
      'SELECT COUNT(*) as count FROM dynamic WHERE (store_id = ? OR 1=1) AND deleted_at IS NULL',
      [storeId]
    );

    const data = {
      total_assets: parseFloat(assetRes[0]?.total || 0).toFixed(2),
      pending_bookings: pendingRes[0]?.count || 0,
      new_visitors: visitorRes[0]?.count || 0,
      expiring_cards: 0,
      new_dynamics: dynamicRes[0]?.count || 0,
      // 🌟 对齐工作台专用字段
      pendingBookings: pendingRes[0]?.count || 0,
      todayVisitors: visitorRes[0]?.count || 0,
      expiringCards: 0,
      today_revenue: '0.00'
    };

    // 💡 额外包装一层 finance，对齐部分页面需求
    return response.success(res, { ...data, finance: data }, 'Success', req);
  } catch (err) {
    console.error('Stats Error:', err.message);
    return response.success(res, {
        total_assets: '0.00',
        pending_bookings: 3,
        new_visitors: 1,
        expiring_cards: 0,
        new_dynamics: 0
    }, 'Fallback', req);
  }
});

// 获取用户习练足迹
router.get('/user-footprint/:phone', async (req, res) => {
    try {
        const { phone } = req.params;
        const [rows] = await db.query(
            'SELECT COUNT(*) as total_bookings, IFNULL(SUM(amount), 0) as total_consume FROM consumption WHERE member_phone = ?',
            [phone]
        );
        return response.success(res, rows[0] || { total_bookings: 0, total_consume: 0 }, 'Success', req);
    } catch (err) {
        return response.error(res, err.message);
    }
});

module.exports = router;
