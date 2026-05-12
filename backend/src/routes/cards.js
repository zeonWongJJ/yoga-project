const express = require('express');
const router = express.Router();
const db = require('../db');
const { success, error } = require('../utils/response');
const { protect, requireAdmin, requireMember } = require('../middlewares/auth.middleware');

/**
 * 获取会员卡列表
 * - 如果带有 phone 参数：返回该会员已持有的卡片 (用于移动端卡包)
 * - 否则：返回卡片模板列表 (用于选购)
 */
router.get('/', async (req, res) => {
  try {
    const storeId = req.storeId || req.query.store_id || 1;
    const { published_only, phone } = req.query;

    if (phone) {
      // 💡 智能路由：返回会员已持有的卡
      const [cards] = await db.query(`
        SELECT 
          mc.id, mc.expire_date, mc.status,
          ct.name as template_name, 
          ct.type as card_type,
          ct.bound_courses,
          mc.remaining_count,
          mc.remaining_value
        FROM member_card mc
        JOIN card_template ct ON mc.template_id = ct.id
        WHERE mc.member_phone = ? AND mc.status = 1
      `, [phone]);
      
      const formatted = cards.map(c => ({
        ...c,
        expire_date: c.expire_date ? (typeof c.expire_date === 'string' ? c.expire_date.split(' ')[0] : c.expire_date.toISOString().split('T')[0]) : '未设置'
      }));
      return res.json({ success: true, data: formatted });
    }

    // 原有模板查询逻辑
    let sql = 'SELECT * FROM card_template WHERE store_id = ? AND status = 1';
    const params = [storeId];
    if (published_only === 'true') sql += ' AND is_published = 1';
    sql += ' ORDER BY price ASC';
    
    const [rows] = await db.query(sql, params);
    const formatted = rows.map(r => ({
      ...r,
      id: Number(r.id),
      price: Number(r.price),
      bound_courses: typeof r.bound_courses === 'string' ? JSON.parse(r.bound_courses) : (r.bound_courses || [])
    }));
    
    success(res, formatted);
  } catch (err) {
    error(res, '获取会员卡列表失败: ' + err.message);
  }
});

/**
 * 获取会员卡详情
 * GET /api/cards/:id
 */
router.get('/:id', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM card_template WHERE id = ?', [req.params.id]);
    if (rows.length === 0) return error(res, '卡模板不存在', 404);
    
    const card = rows[0];
    card.bound_courses = typeof card.bound_courses === 'string' ? JSON.parse(card.bound_courses) : (card.bound_courses || []);
    
    success(res, card);
  } catch (err) {
    error(res, '获取会员卡详情失败: ' + err.message);
  }
});

/**
 * 保存或更新会员卡模板
 * POST /api/cards
 */
router.post('/', protect, requireAdmin, async (req, res) => {
  try {
    const { 
      id, name, description, type, price, 
      validity_days, total_count, total_value, 
      bound_courses, is_published = 1
    } = req.body;
    const finalStoreId = req.storeId || req.body.store_id || 1;

    const bc = JSON.stringify(bound_courses || []);

    if (id) {
      await db.query(
        `UPDATE card_template SET 
          name=?, description=?, type=?, price=?, 
          validity_days=?, total_count=?, total_value=?, 
          bound_courses=?, is_published=? 
        WHERE id=?`,
        [name, description, type, price, validity_days, total_count, total_value, bc, is_published, id]
      );
      success(res, null, '更新成功');
    } else {
      const [result] = await db.query(
        `INSERT INTO card_template (
          store_id, name, description, type, price, 
          validity_days, total_count, total_value, 
          bound_courses, is_published
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [finalStoreId, name, description, type, price, validity_days, total_count, total_value, bc, is_published]
      );
      success(res, { id: result.insertId }, '创建成功');
    }
  } catch (err) {
    error(res, '保存会员卡失败: ' + err.message);
  }
});

/**
 * 删除会员卡模板 (软删除)
 */
router.delete('/:id', protect, requireAdmin, async (req, res) => {
  try {
    await db.query('UPDATE card_template SET status = 0 WHERE id = ?', [req.params.id]);
    success(res, null, '已删除');
  } catch (err) {
    error(res, '删除失败: ' + err.message);
  }
});

/**
 * 会员购卡/在线办卡
 * POST /api/cards/purchase
 */
router.post('/purchase', protect, requireMember, async (req, res) => {
  const connection = await db.getConnection();
  await connection.beginTransaction();
  
  try {
    const { template_id, payment_method = 'wechat' } = req.body;
    const memberPhone = req.user.phone;

    // 1. 获取模板详情
    const [templates] = await connection.query('SELECT * FROM card_template WHERE id = ? AND status = 1', [template_id]);
    if (templates.length === 0) throw new Error('该会员卡已下架或不存在');
    const template = templates[0];

    // 2. 计算有效期
    let expireDate = null;
    if (template.validity_days && template.validity_days > 0) {
      const d = new Date();
      d.setDate(d.getDate() + template.validity_days);
      expireDate = d.toISOString().split('T')[0];
    }

    // 3. 创建会员卡资产
    const [cardResult] = await connection.query(`
      INSERT INTO member_card (
        store_id, member_phone, template_id, 
        remaining_count, remaining_value, 
        expire_date, status, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, 1, NOW())
    `, [
      template.store_id || 1,
      memberPhone,
      template_id,
      template.total_count || 0,
      template.total_value || 0,
      expireDate
    ]);

    const memberCardId = cardResult.insertId;

    // 4. 生成消费流水
    await connection.query(`
      INSERT INTO consumption (
        store_id, member_phone, type, amount, 
        item_name, payment_method, member_card_id, notes
      ) VALUES (?, ?, 'purchase', ?, ?, ?, ?, ?)
    `, [
      template.store_id || 1,
      memberPhone,
      template.price || 0,
      `购买会员卡: ${template.name}`,
      payment_method,
      memberCardId,
      `在线自助购卡`
    ]);

    await connection.commit();
    success(res, { member_card_id: memberCardId }, '购卡成功');
  } catch (err) {
    if (connection) await connection.rollback();
    error(res, err.message);
  } finally {
    if (connection) connection.release();
  }
});

module.exports = router;
