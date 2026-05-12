const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const BookingService = require('../services/booking.service');
const BookingValidator = require('../validators/booking');
const { protect } = require('../middlewares/auth.middleware');

function requireAdmin(req, res, next) {
    if (req.user?.type !== 'admin') return response.error(res, '仅管理员可操作', 403);
    next();
}

/**
 * @api {post} /api/bookings 创建预约
 */
router.post('/', protect, async (req, res) => {
    try {
        const bookingData = {
            ...req.body,
            member_phone: req.user.type === 'member' ? req.user.phone : req.body.member_phone
        };

        // 1. 参数校验
        BookingValidator.validateCreate(bookingData);

        // 2. 调用服务层逻辑 (含扣费、等位、事务)
        const result = await BookingService.createBooking(bookingData);

        const message = result.status === 'waiting' ? '名额已满，已为您加入等位队列' : '预约成功';
        return response.success(res, result, message, req);
    } catch (err) {
        console.error('Create Booking Error:', err.message);
        return response.error(res, err.message);
    }
});

/**
 * @api {put} /api/bookings/:id/cancel 取消预约
 */
router.put('/:id/cancel', protect, async (req, res) => {
    try {
        const { id } = req.params;
        BookingValidator.validateCancel(id);

        const result = await BookingService.cancelBooking(id, req.user.type === 'member' ? req.user.phone : undefined);

        const message = result.isRefundable ? '取消成功，资产已原路退回' : '取消成功，因超过退费时限，资产已扣除';
        return response.success(res, result, message, req);
    } catch (err) {
        console.error('Cancel Booking Error:', err.message);
        return response.error(res, err.message);
    }
});

/**
 * @api {put} /api/bookings/:id/check-in 确认核销
 */
router.put('/:id/check-in', protect, requireAdmin, async (req, res) => {
    try {
        const { id } = req.params;
        await BookingService.checkIn(id);
        return response.success(res, null, '核销成功', req);
    } catch (err) {
        return response.error(res, err.message);
    }
});

/**
 * @api {get} /api/bookings/my 获取我的预约
 */
router.get('/my', protect, async (req, res) => {
    try {
        const phone = req.user.type === 'member' ? req.user.phone : req.query.phone;
        if (!phone) throw new Error('手机号不能为空');

        const [rows] = await db.query(`
            SELECT b.*, c.name as course_name, s.name as teacher_name, sch.date as sch_date, sch.start_time as sch_start
            FROM booking b
            JOIN course c ON b.course_id = c.id
            JOIN staff s ON b.teacher_id = s.id
            JOIN schedule sch ON b.schedule_id = sch.id
            WHERE b.member_phone = ?
            ORDER BY b.created_at DESC
        `, [phone]);

        return response.success(res, rows, 'Success', req);
    } catch (err) {
        return response.error(res, err.message);
    }
});

/**
 * @api {get} /api/bookings 获取预约列表 (带筛选)
 */
router.get('/', protect, requireAdmin, async (req, res) => {
    try {
        const { phone, date, status, store_id } = req.query;
        let sql = `
            SELECT b.*, c.name as course_name, s.name as teacher_name, sch.date as sch_date, sch.start_time as sch_start,
                   m.name as member_name
            FROM booking b
            LEFT JOIN course c ON (b.course_id = c.id OR (b.schedule_id IS NOT NULL AND c.id = (SELECT course_id FROM schedule WHERE id = b.schedule_id)))
            LEFT JOIN staff s ON (b.teacher_id = s.id OR (b.schedule_id IS NOT NULL AND s.id = (SELECT teacher_id FROM schedule WHERE id = b.schedule_id)))
            LEFT JOIN schedule sch ON b.schedule_id = sch.id
            LEFT JOIN member m ON b.member_phone = m.phone
            WHERE 1=1
        `;
        const params = [];

        // 💡 考虑到旧数据的孤立预约(没有 schedule_id)，统一使用 COALESCE(sch.date, b.date) 等。
        sql = `
            SELECT b.*, 
                   COALESCE(c.name, c2.name) as course_name, 
                   COALESCE(st.name, st2.name) as teacher_name, 
                   COALESCE(sch.date, b.date) as date,
                   COALESCE(sch.start_time, '00:00:00') as start_time,
                   COALESCE(sch.end_time, '00:00:00') as end_time,
                   m.name as member_name
            FROM booking b
            LEFT JOIN schedule sch ON b.schedule_id = sch.id
            LEFT JOIN course c ON sch.course_id = c.id
            LEFT JOIN course c2 ON b.course_id = c2.id
            LEFT JOIN staff st ON sch.teacher_id = st.id
            LEFT JOIN staff st2 ON b.teacher_id = st2.id
            LEFT JOIN member m ON b.member_phone = m.phone
            WHERE 1=1
        `;

        if (phone) {
            sql += ' AND b.member_phone = ?';
            params.push(phone);
        }
        if (date) {
            sql += ' AND COALESCE(sch.date, b.date) = ?';
            params.push(date);
        }
        if (status) {
            sql += ' AND b.status = ?';
            params.push(status);
        }
        
        sql += ' ORDER BY b.created_at DESC LIMIT 100';

        const [rows] = await db.query(sql, params);
        return response.success(res, rows, 'Success', req);
    } catch (err) {
        return response.error(res, err.message);
    }
});

/**
 * @api {get} /api/bookings/schedule/:schedule_id 获取某排课下的所有预约 (工作台专用)
 */
router.get('/schedule/:schedule_id', protect, requireAdmin, async (req, res) => {
    try {
        const { schedule_id } = req.params;
        const [rows] = await db.query(`
            SELECT b.*, m.name as member_name, m.avatar, m.phone as member_phone
            FROM booking b
            JOIN member m ON b.member_phone = m.phone
            WHERE b.schedule_id = ? AND b.status != 'cancelled'
        `, [schedule_id]);

        // 补全头像
        const data = rows.map(r => ({
            ...r,
            avatar: r.avatar ? (r.avatar.startsWith('http') ? r.avatar : `https://api.dicebear.com/7.x/avataaars/svg?seed=${r.member_phone}`) : `https://api.dicebear.com/7.x/avataaars/svg?seed=${r.member_phone}`
        }));

        return response.success(res, data, 'Success', req);
    } catch (err) {
        return response.error(res, err.message);
    }
});

module.exports = router;
