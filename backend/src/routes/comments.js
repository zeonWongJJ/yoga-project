const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireAdmin, requireMember } = require('../middlewares/auth.middleware');

// 获取某动态的评论列表
router.get('/dynamic/:dynamic_id', async (req, res) => {
  const { dynamic_id } = req.params;
  console.log(`[Comments] Fetching list for dynamic_id: ${dynamic_id}`);
  try {
    // 🌟 修正：关联字段改为 member_phone
    const [rows] = await db.query(`
      SELECT c.*, m.name as nickname, m.avatar as avatar,
             rm.name as reply_to_name
      FROM comment c
      LEFT JOIN member m ON c.member_phone = m.phone
      LEFT JOIN member rm ON c.reply_to = rm.phone
      WHERE c.dynamic_id = ? AND c.deleted_at IS NULL
      ORDER BY c.created_at ASC
    `, [dynamic_id]);

    // 整理结构：一级评论和它们的回复
    const parents = rows.filter(r => (r.parent_id === 0 || r.parent_id === null));
    const children = rows.filter(r => (r.parent_id !== 0 && r.parent_id !== null));

    const data = parents.map(p => ({
      ...p,
      replies: children.filter(c => c.parent_id === p.id)
    }));

    console.log(`[Comments] Found ${data.length} parent comments`);
    return response.success(res, data);
  } catch (err) {
    console.error('[Comments] Get error:', err);
    return response.error(res, '获取评论失败: ' + err.message);
  }
});

// 发表新评论
router.post('/', protect, requireMember, async (req, res) => {
  const { dynamic_id, content, parent_id = 0, reply_to = null } = req.body;
  const finalPhone = req.user.phone;
  
  console.log('[Comments] Posting new comment:', req.body);
  
  try {
    if (!dynamic_id || !finalPhone || !content) {
      return response.error(res, '必填信息缺失: 动态ID、手机号或内容不能为空', 400);
    }

    // 🌟 执行插入：同时填入 member_phone 和 user_id 以兼容旧表结构
    const [result] = await db.query(`
      INSERT INTO comment (dynamic_id, member_phone, user_id, content, parent_id, reply_to)
      VALUES (?, ?, ?, ?, ?, ?)
    `, [dynamic_id, finalPhone, finalPhone, content, parent_id || 0, reply_to]);

    console.log('[Comments] Insert success, ID:', result.insertId);

    // 返回刚刚插入的这条数据
    const [newRows] = await db.query(`
      SELECT c.*, m.name as nickname, m.avatar FROM comment c 
      LEFT JOIN member m ON c.member_phone = m.phone 
      WHERE c.id = ?
    `, [result.insertId]);

    return response.success(res, newRows[0], '评论发布成功');
  } catch (err) {
    console.error('[Comments] Post error:', err);
    return response.error(res, '数据库写入失败: ' + err.message);
  }
});

// 删除评论
router.delete('/:id', protect, async (req, res) => {
  const { id } = req.params;
  try {
    if (req.user?.type === 'admin') {
      requireAdmin(req, res, async () => {
        await db.query('UPDATE comment SET deleted_at = NOW() WHERE id = ?', [id]);
        return response.success(res, null, '评论已删除');
      });
      return;
    }

    const [result] = await db.query(
      'UPDATE comment SET deleted_at = NOW() WHERE id = ? AND member_phone = ?',
      [id, req.user?.phone]
    );
    if (result.affectedRows === 0) {
      return response.error(res, '评论不存在或无权删除', 404);
    }
    return response.success(res, null, '评论已删除');
  } catch (err) {
    return response.error(res, '删除失败');
  }
});

module.exports = router;
