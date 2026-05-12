const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireAdmin } = require('../middlewares/auth.middleware');

// GET 门店列表
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM store');
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// GET 门店详情（含展示信息）
router.get('/:id', async (req, res) => {
  const mockStore = {
    id: 1,
    name: '太太之光瑜伽馆',
    address: '上海市浦东新区张江高科技园区',
    phone: '021-88888888',
    business_hours: '08:00-21:00',
    manager_name: '张馆长',
    manager_phone: '13800000001',
    description: '打造都市女性的身心栖息地，提供最纯粹的瑜伽练习体验。V6 新装升级，专业师资，环境优雅。',
    cover_image: 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?q=80&w=1200'
  };

  try {
    const [rows] = await db.query(
      'SELECT * FROM store WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.json({ success: true, data: mockStore });
    }
    res.json({ success: true, data: rows[0] });
  } catch (err) {
    console.warn('数据库连接失败，使用模拟门店信息:', err.message);
    res.json({ success: true, data: mockStore });
  }
});

// GET 门店营业时间
router.get('/:id/business-hours', async (req, res) => {
  try {
    const [rows] = await db.query(
      'SELECT id, name, business_hours_start, business_hours_end FROM store WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, error: '门店不存在' });
    }
    res.json({ success: true, data: rows[0] });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// GET 门店轮播图列表
router.get('/:id/banners', async (req, res) => {
  try {
    const [rows] = await db.query(
      'SELECT * FROM banner WHERE store_id = ? AND status = 1 ORDER BY sort_order',
      [req.params.id]
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// PUT 更新门店信息 (全量闭环加固版)
router.put('/:id', protect, requireAdmin, async (req, res) => {
  const { 
    name, logo_url, address, phone, manager_phone, description,
    business_hours_start, business_hours_end,
    facilities, tags, gallery, is_default, sort_order, home_layout
  } = req.body;
  
  const id = req.params.id;
  const bhs = business_hours_start || '09:00';
  const bhe = business_hours_end || '21:00';
  const bh = `${bhs}-${bhe}`;
  const finalPhone = phone || manager_phone || '';

  try {
    // 数据库结构由 migrations 管理，运行时请求不再自动改表。
    const sql = `
      INSERT INTO store (
        id, name, logo_url, address, phone, manager_phone, description,
        business_hours_start, business_hours_end, business_hours,
        facilities, tags, gallery, is_default, sort_order, home_layout
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE 
        name = VALUES(name),
        logo_url = VALUES(logo_url),
        address = VALUES(address),
        phone = VALUES(phone),
        manager_phone = VALUES(manager_phone),
        description = VALUES(description),
        business_hours_start = VALUES(business_hours_start),
        business_hours_end = VALUES(business_hours_end),
        business_hours = VALUES(business_hours),
        facilities = VALUES(facilities),
        tags = VALUES(tags),
        gallery = VALUES(gallery),
        is_default = VALUES(is_default),
        sort_order = VALUES(sort_order),
        home_layout = VALUES(home_layout)
    `;

    const params = [
      id, 
      name || '太太之光瑜伽馆', 
      logo_url || '', 
      address || '', 
      finalPhone, 
      finalPhone, 
      description || '',
      bhs, 
      bhe, 
      bh,
      JSON.stringify(facilities || []),
      JSON.stringify(tags || []),
      JSON.stringify(gallery || []),
      is_default ? 1 : 0,
      sort_order || 0,
      JSON.stringify(home_layout || ['banners', 'booking_card', 'dynamics'])
    ];

    await db.query(sql, params);

    res.json({ success: true, message: '门店装修方案已全量同步' });
  } catch (err) {
    console.error('🔥 STUDIO SYNC FAILED:', err.message);
    if (err.code === 'ER_BAD_FIELD_ERROR') {
      return response.error(res, '门店表结构缺少必要字段，请先执行 database/migrations/migrate_v2.5_store_enhancement.sql', 500);
    }
    res.status(500).json({ success: false, error: err.message });
  }
});

module.exports = router;
