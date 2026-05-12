const express = require('express');
const router = express.Router();
const db = require('../db');
const { protect } = require('../middlewares/auth.middleware');
const response = require('../utils/response');

// =============================================
// 1. 协议模板管理 (Admin Only)
// =============================================

// 获取所有模板
router.get('/templates', protect, async (req, res) => {
    try {
        const storeId = req.headers['store-id'] || 1;
        const [rows] = await db.query('SELECT * FROM agreement_template WHERE store_id = ? ORDER BY created_at DESC', [storeId]);
        return response.success(res, rows);
    } catch (err) { return response.error(res, err.message); }
});

// 创建/更新模板
router.post('/templates', protect, async (req, res) => {
    try {
        const { id, title, content, type } = req.body;
        const storeId = req.headers['store-id'] || 1;
        
        if (id) {
            await db.query('UPDATE agreement_template SET title=?, content=?, type=? WHERE id=? AND store_id=?', [title, content, type, id, storeId]);
            return response.success(res, { id }, '更新成功');
        } else {
            const [result] = await db.query('INSERT INTO agreement_template (store_id, title, content, type) VALUES (?, ?, ?, ?)', [storeId, title, content, type]);
            return response.success(res, { id: result.insertId }, '创建成功');
        }
    } catch (err) { return response.error(res, err.message); }
});

// 删除模板
router.delete('/templates/:id', protect, async (req, res) => {
    try {
        const storeId = req.headers['store-id'] || 1;
        await db.query('DELETE FROM agreement_template WHERE id=? AND store_id=?', [req.params.id, storeId]);
        return response.success(res, null, '删除成功');
    } catch (err) { return response.error(res, err.message); }
});

// =============================================
// 2. 协议下发与签署逻辑
// =============================================

// 下发协议给会员 (Admin Only)
router.post('/assign', protect, async (req, res) => {
    try {
        const { memberPhone, templateId } = req.body;
        const storeId = req.headers['store-id'] || 1;
        
        // 检查是否已经存在未签署的相同模板
        const [exists] = await db.query('SELECT id FROM member_agreement WHERE member_phone=? AND template_id=? AND status="pending"', [memberPhone, templateId]);
        if (exists.length > 0) return response.error(res, '该会员尚有未签署的相同协议');

        await db.query('INSERT INTO member_agreement (store_id, member_phone, template_id) VALUES (?, ?, ?)', [storeId, memberPhone, templateId]);
        return response.success(res, null, '协议已下发');
    } catch (err) { return response.error(res, err.message); }
});

// 获取全馆所有协议记录 (Admin Only)
router.get('/member/all', protect, async (req, res) => {
    try {
        const storeId = req.headers['store-id'] || 1;
        const [rows] = await db.query(`
            SELECT ma.*, m.name as member_name, m.avatar, at.title, at.type as template_type 
            FROM member_agreement ma
            JOIN member m ON ma.member_phone = m.phone
            JOIN agreement_template at ON ma.template_id = at.id
            WHERE ma.store_id = ?
            ORDER BY ma.created_at DESC
        `, [storeId]);
        return response.success(res, rows);
    } catch (err) { return response.error(res, err.message); }
});

// 获取会员个人的协议列表 (Member & Admin)
router.get('/member/:phone', protect, async (req, res) => {
    try {
        const [rows] = await db.query(`
            SELECT ma.*, at.title, at.content as template_content, at.type as template_type 
            FROM member_agreement ma
            JOIN agreement_template at ON ma.template_id = at.id
            WHERE ma.member_phone = ?
            ORDER BY ma.created_at DESC
        `, [req.params.phone]);
        return response.success(res, rows);
    } catch (err) { return response.error(res, err.message); }
});

// 会员签署协议 (Member Only)
router.post('/:id/sign', protect, async (req, res) => {
    try {
        const { signature } = req.body; // base64
        const [result] = await db.query(
            'UPDATE member_agreement SET status="signed", signature_base64=?, signed_at=NOW() WHERE id=? AND status="pending"',
            [signature, req.params.id]
        );
        
        if (result.affectedRows === 0) return response.error(res, '协议不可签署或已签署');

        // 🌟 如果是“入会协议”，同步更新 member 表的状态
        const [agree] = await db.query('SELECT at.type FROM member_agreement ma JOIN agreement_template at ON ma.template_id = at.id WHERE ma.id = ?', [req.params.id]);
        if (agree[0]?.type === 'membership') {
            await db.query('UPDATE member SET has_signed_contract = 1 WHERE phone = (SELECT member_phone FROM member_agreement WHERE id = ?)', [req.params.id]);
        }

        return response.success(res, null, '签署成功');
    } catch (err) { return response.error(res, err.message); }
});

module.exports = router;
