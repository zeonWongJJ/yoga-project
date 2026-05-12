/**
 * 消费记录 API
 * 用于会员详情页展示消费历史
 */
const express = require('express');
const router = express.Router();
const db = require('../db');
const { protect, requireAdmin } = require('../middlewares/auth.middleware');

// ============================================
// 获取会员消费记录
// ============================================
router.get('/member/:phone', async (req, res) => {
  try {
    const { phone } = req.params;
    const { type, page = 1, pageSize = 20 } = req.query;
    
    // 基础查询条件
    let whereClause = 'WHERE c.member_phone = ?';
    const params = [phone];
    
    if (type) {
      whereClause += ' AND c.type = ?';
      params.push(type);
    }

    // 1. 获取总数 (使用独立的稳健查询)
    const [countResult] = await db.query(
      `SELECT COUNT(*) as total FROM consumption c ${whereClause}`, 
      params
    );
    const total = countResult && countResult[0] ? countResult[0].total : 0;
    
    // 2. 获取列表数据
    let sql = `
      SELECT c.*, ct.name as card_name
      FROM consumption c
      LEFT JOIN member_card mc ON c.member_card_id = mc.id
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      ${whereClause}
      ORDER BY c.created_at DESC 
      LIMIT ? OFFSET ?
    `;
    
    const limit = parseInt(pageSize);
    const offset = (parseInt(page) - 1) * limit;
    const listParams = [...params, limit, offset];
    
    const [rows] = await db.query(sql, listParams);
    
    // 格式化数据 (增加防御性处理)
    const formattedRows = rows.map(row => {
      const amount = Number(row.amount || 0);
      return {
        ...row,
        amount: amount,
        amount_formatted: `¥${amount.toFixed(2)}`,
        type_text: {
          'purchase': '购卡',
          'recharge': '充值',
          'consume': '消费',
          'refund': '退款'
        }[row.type] || row.type,
        payment_method_text: {
          'wechat': '微信支付',
          'alipay': '支付宝',
          'cash': '现金',
          'card': '刷卡',
          'member_card': '会员卡扣除'
        }[row.payment_method] || '其他'
      };
    });
    
    res.json({
      success: true,
      data: {
        list: formattedRows,
        pagination: {
          total: Number(total),
          page: parseInt(page),
          pageSize: limit,
          totalPages: Math.ceil(total / limit)
        }
      }
    });
  } catch (err) {
    console.error('获取消费记录失败:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 创建消费记录
// ============================================
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const {
      store_id,
      member_phone,
      type,
      amount,
      item_name,
      payment_method,
      member_card_id,
      booking_id,
      notes
    } = req.body;
    
    const [result] = await db.query(`
      INSERT INTO consumption (store_id, member_phone, type, amount, item_name, payment_method, member_card_id, booking_id, notes)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      store_id || 1,
      member_phone,
      type,
      amount,
      item_name || null,
      payment_method || null,
      member_card_id || null,
      booking_id || null,
      notes || null
    ]);
    
    res.json({
      success: true,
      data: { id: result.insertId }
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// ============================================
// 获取会员消费统计汇总
// ============================================
router.get('/summary/:phone', async (req, res) => {
  try {
    const { phone } = req.params;
    const [summary] = await db.query(`
      SELECT 
        COUNT(*) as total_transactions,
        SUM(CASE WHEN type = 'purchase' THEN amount ELSE 0 END) as total_purchase,
        SUM(CASE WHEN type = 'recharge' THEN amount ELSE 0 END) as total_recharge,
        SUM(CASE WHEN type = 'consume' THEN amount ELSE 0 END) as total_consume,
        SUM(CASE WHEN type = 'refund' THEN amount ELSE 0 END) as total_refund,
        MAX(created_at) as last_transaction_time
      FROM consumption
      WHERE member_phone = ?
    `, [phone]);
    
    res.json({ success: true, data: summary[0] || {} });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

module.exports = router;
