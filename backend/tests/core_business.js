const db = require('../src/db');
const BookingService = require('../src/services/booking.service');
const CardService = require('../src/services/card.service');

async function runCoreTests() {
    console.log('🧪 开始业务逻辑核心链路验证...');
    
    const testPhone = '13800138000';
    let testBookingId = null;

    try {
        // 1. 模拟环境检查：确保测试账号有一张卡
        const [cards] = await db.query('SELECT id FROM member_card WHERE member_phone = ? AND status = 1 LIMIT 1', [testPhone]);
        if (cards.length === 0) {
            console.warn('⚠️ 缺少测试卡片，跳过资产测试');
            return;
        }
        const cardId = cards[0].id;

        // 2. 测试预约逻辑
        console.log('🔄 测试点 1: 创建预约...');
        const booking = await BookingService.createBooking({
            member_phone: testPhone,
            schedule_id: 1, // 假设存在 ID 为 1 的排课
            member_card_id: cardId,
            date: '2026-05-01',
            start_time: '10:00:00'
        });
        testBookingId = booking.id;
        console.log(`✅ 预约创建成功，ID: ${testBookingId}, 状态: ${booking.status}`);

        // 3. 测试签到核销逻辑
        console.log('🔄 测试点 2: 核销签到...');
        await BookingService.checkIn(testBookingId);
        console.log('✅ 核销结算成功');

        // 4. 数据清理
        console.log('🧹 清理测试数据...');
        await db.query('DELETE FROM booking WHERE id = ?', [testBookingId]);
        
        console.log('✨ 所有核心链路验证通过！');
    } catch (err) {
        console.error('❌ 验证失败:', err.message);
        if (testBookingId) await db.query('DELETE FROM booking WHERE id = ?', [testBookingId]);
    } finally {
        process.exit(0);
    }
}

runCoreTests();
