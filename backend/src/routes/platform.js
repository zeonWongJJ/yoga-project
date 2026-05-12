const express = require('express');
const router = express.Router();
const db = require('../db');
const PlatformService = require('../services/platform.service');
const { protect } = require('../middlewares/auth.middleware');
const response = require('../utils/response');

/**
 * SaaS 平台总部管理接口 (V6 智策收敛版)
 */
router.use(protect);
router.use((req, res, next) => {
    if (!req.user.is_platform_user) {
        return res.status(403).json({ success: false, message: '权限不足，仅限平台总部人员访问' });
    }
    next();
});

// --- 1. 申请管理 ---
router.get('/applications', async (req, res) => {
    try {
        const [rows] = await db.query('SELECT * FROM merchant_application ORDER BY created_at DESC');
        return response.success(res, rows, 'Success', req);
    } catch (err) { return response.error(res, err.message); }
});

router.post('/applications/:id/approve', async (req, res) => {
    try {
        const result = await PlatformService.approveApplication(req.params.id, req.user.id);
        return response.success(res, result, '门店已自动化开通', req);
    } catch (err) { return response.error(res, err.message); }
});

// --- 2. 门店管理 ---
router.get('/stores', async (req, res) => {
    try {
        // 联查商户信息和门店状态
        const [rows] = await db.query(`
            SELECT s.*, m.merchant_name, m.contact_name 
            FROM store s
            LEFT JOIN merchant m ON s.merchant_id = m.id
            ORDER BY s.created_at DESC
        `);
        return response.success(res, rows, 'Success', req);
    } catch (err) { return response.error(res, err.message); }
});

// 更新门店业务状态 (trial/active/suspended)
router.put('/stores/:id/status', async (req, res) => {
    try {
        const { status } = req.body;
        await db.query('UPDATE store SET business_status = ? WHERE id = ?', [status, req.params.id]);
        return response.success(res, null, '状态已更新', req);
    } catch (err) { return response.error(res, err.message); }
});

// --- 3. 功能包配置 (SaaS 核心) ---
router.get('/stores/:id/features', async (req, res) => {
    try {
        const [rows] = await db.query('SELECT * FROM store_feature_config WHERE store_id = ?', [req.params.id]);
        return response.success(res, rows, 'Success', req);
    } catch (err) { return response.error(res, err.message); }
});

router.put('/stores/:id/features', async (req, res) => {
    try {
        const { features } = req.body; // 格式: { mall: true, flash_sale: false }
        for (const [code, enabled] of Object.entries(features)) {
            await db.query(
                'INSERT INTO store_feature_config (store_id, feature_code, enabled) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE enabled = ?',
                [req.params.id, code, enabled ? 1 : 0, enabled ? 1 : 0]
            );
        }
        return response.success(res, null, '功能包配置已下发', req);
    } catch (err) { return response.error(res, err.message); }
});

// --- 4. 平台数据统计 ---
router.get('/stats/overview', async (req, res) => {
    try {
        const stats = await PlatformService.getGlobalStats();
        return response.success(res, stats, 'Success', req);
    } catch (err) { return response.error(res, err.message); }
});

module.exports = router;
