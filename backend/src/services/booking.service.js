/**
 * 预约核心服务层 (V6 智策 - 全收敛版)
 */
const db = require('../db');
const CardService = require('./card.service');
const WaitlistService = require('./waitlist.service');

class BookingService {
    /**
     * 核心：创建预约 (含自动等位与预扣)
     */
    async createBooking(data) {
        const { member_phone, schedule_id, member_card_id, course_id, teacher_id, date, start_time, end_time } = data;
        
        const connection = await db.getConnection();
        await connection.beginTransaction();

        try {
            // 1. 获取课程排期详情 (加锁)
            const [schedules] = await connection.query('SELECT * FROM schedule WHERE id = ? FOR UPDATE', [schedule_id]);
            if (schedules.length === 0) throw new Error('该排课已下架或不存在');
            const schedule = schedules[0];

            let status = 'pending';
            
            // 2. 检查人数上限
            if (schedule.current_count >= schedule.max_capacity) {
                // 进入等位逻辑
                status = 'waiting';
                console.log(`名额已满，会员 ${member_phone} 进入等位队列`);
            } else {
                // 正常名额，执行资产预扣
                await CardService.deductAsset(connection, {
                    member_phone,
                    member_card_id,
                    fee: schedule.fee || 1,
                    itemName: '课程预约预扣'
                });
                // 更新实时人数
                await connection.query('UPDATE schedule SET current_count = current_count + 1 WHERE id = ?', [schedule_id]);
            }

            // 3. 记录预约
            const [result] = await connection.query(
                'INSERT INTO booking (member_phone, schedule_id, member_card_id, course_id, teacher_id, date, start_time, end_time, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
                [member_phone, schedule_id, member_card_id, course_id, teacher_id, date, start_time, end_time, status]
            );

            await connection.commit();
            return { id: result.insertId, status };
        } catch (err) {
            await connection.rollback();
            throw err;
        } finally {
            connection.release();
        }
    }

    /**
     * 核心：取消预约 (含超时判定、自动递补)
     */
    async cancelBooking(bookingId, operatorPhone) {
        const connection = await db.getConnection();
        await connection.beginTransaction();

        try {
            // 1. 获取预约详情
            const [bookings] = await connection.query('SELECT * FROM booking WHERE id = ?', [bookingId]);
            if (bookings.length === 0) throw new Error('预约不存在');
            const booking = bookings[0];

            if (operatorPhone && booking.member_phone !== operatorPhone) {
                throw new Error('无权取消该预约');
            }

            if (booking.status === 'cancelled') throw new Error('该预约已是取消状态');

            // 2. 时间判定 (2小时退费墙)
            const scheduleTime = new Date(`${booking.date} ${booking.start_time}`);
            const now = new Date();
            const diffHours = (scheduleTime - now) / (1000 * 60 * 60);
            
            const isRefundable = diffHours >= 2;

            if (booking.status === 'pending') {
                if (isRefundable) {
                    // 可退款：原路退回资产
                    await CardService.refundAsset(connection, {
                        member_card_id: booking.member_card_id,
                        fee: 1 // 简化
                    });
                } else {
                    // 不可退款：记录财务损耗
                    await CardService.recordLoss(connection, {
                        member_phone: booking.member_phone,
                        member_card_id: booking.member_card_id,
                        amount: 1, // 简化的实收价值
                        itemName: '课程违约'
                    });
                }
                // 释放名额并触发递补
                await connection.query('UPDATE schedule SET current_count = current_count - 1 WHERE id = ?', [booking.schedule_id]);
                await WaitlistService.promoteNextMember(connection, booking.schedule_id);
            }

            // 3. 更新状态
            await connection.query(
                'UPDATE booking SET status = "cancelled", notes = ? WHERE id = ?',
                [isRefundable ? '会员主动取消' : '超时取消(不退费)', bookingId]
            );

            await connection.commit();
            return { isRefundable };
        } catch (err) {
            await connection.rollback();
            throw err;
        } finally {
            connection.release();
        }
    }
}

module.exports = new BookingService();
