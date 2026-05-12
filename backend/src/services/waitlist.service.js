/**
 * 等位递补逻辑服务 (V6 智策)
 * 专门处理名额空缺后的“排队顺延”
 */
const db = require('../db');
const CardService = require('./card.service');

class WaitlistService {
    /**
     * 触发递补逻辑
     * 当有人取消预约时，自动寻找下一个等位者并转正
     */
    async promoteNextMember(connection, scheduleId) {
        // 1. 查找该排课下最早进入等位的人
        const [waiters] = await connection.query(
            'SELECT * FROM booking WHERE schedule_id = ? AND status = "waiting" ORDER BY created_at ASC LIMIT 1',
            [scheduleId]
        );

        if (waiters.length === 0) return null;
        const nextBooking = waiters[0];

        // 2. 尝试为递补者扣费 (逻辑复用 CardService)
        // 注意：这里需要根据具体的卡项再次校验
        try {
            await CardService.deductAsset(connection, {
                member_phone: nextBooking.member_phone,
                member_card_id: nextBooking.member_card_id,
                fee: 1, // 简化的逻辑，实战中需从 schedule 查出具体 fee
                itemName: '等位成功自动转正'
            });

            // 3. 更新状态为已预约 (pending)
            await connection.query('UPDATE booking SET status = "pending" WHERE id = ?', [nextBooking.id]);
            
            return nextBooking.member_phone; // 返回被递补的人，用于后续通知逻辑
        } catch (err) {
            // 如果递补者扣费失败（如卡余额刚好不足），则跳过此人，递归处理下一位
            console.warn(`递补失败 (会员: ${nextBooking.member_phone}): ${err.message}`);
            await connection.query('UPDATE booking SET status = "cancelled", notes = "递补扣费失败" WHERE id = ?', [nextBooking.id]);
            return this.promoteNextMember(connection, scheduleId);
        }
    }
}

module.exports = new WaitlistService();
