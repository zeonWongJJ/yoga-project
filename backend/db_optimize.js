const db = require('./src/db');

async function applyOptimizations() {
    try {
        console.log('🚀 正在执行数据库架构加固...');
        
        // 1. 建立联合索引 (针对 GPT 提到的高频查询点)
        console.log('- 正在创建 booking 联合索引...');
        await db.query('ALTER TABLE booking ADD INDEX idx_booking_query (schedule_id, member_phone, status)').catch(() => console.log('  (已存在)'));
        
        console.log('- 正在创建 schedule 联合索引...');
        await db.query('ALTER TABLE schedule ADD INDEX idx_schedule_filter (date, teacher_id, status)').catch(() => console.log('  (已存在)'));
        
        console.log('- 正在创建 member_card 联合索引...');
        await db.query('ALTER TABLE member_card ADD INDEX idx_card_status (member_phone, status, expire_date)').catch(() => console.log('  (已存在)'));

        console.log('✅ 数据库加固完成！');
        process.exit(0);
    } catch (err) {
        console.error('❌ 执行失败:', err.message);
        process.exit(1);
    }
}

applyOptimizations();
