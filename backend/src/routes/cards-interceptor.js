const express = require('express');
const router = express.Router();
const db = require('../db');

router.get('/', async (req, res, next) => {
    const phone = req.query.phone;
    if (!phone) return next();
    
    try {
        const [cards] = await db.query(`
            SELECT 
                mc.id, mc.expire_date, mc.status,
                ct.name as name, 
                CASE WHEN ct.type = 'duration' THEN 'period' ELSE ct.type END as type,
                mc.remaining_count as balance_count,
                mc.remaining_value as balance_value
            FROM member_card mc
            JOIN card_template ct ON mc.template_id = ct.id
            WHERE mc.member_phone = ? AND mc.status = 1
        `, [phone]);

        if (cards && cards.length > 0) {
            const formatted = cards.map(c => ({
                ...c,
                balance_count: parseInt(c.balance_count || 0),
                balance_value: parseFloat(c.balance_value || 0),
                expire_date: c.expire_date ? (typeof c.expire_date === 'string' ? c.expire_date.split(' ')[0] : c.expire_date.toISOString().split('T')[0]) : '永久有效'
            }));
            return res.json({ success: true, data: formatted });
        }
    } catch (e) {
        console.error('Cards Interceptor Error:', e.message);
    }
    next();
});

module.exports = router;
