const mysql = require('mysql2/promise');
require('dotenv').config();

const STORE_ID = 1;
const MEMBER_PREFIX = 'demo_report_';
const DEMO_MARK = 'report_demo_seed';

function daysFromNow(days) {
  const d = new Date();
  d.setDate(d.getDate() + days);
  return d.toISOString().slice(0, 10);
}

async function upsertRows(connection, sql, rows) {
  for (const row of rows) {
    await connection.query(sql, row);
  }
}

async function seed() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'taitai_light',
    multipleStatements: true
  });

  try {
    await connection.beginTransaction();

    await connection.query(`DELETE FROM consumption WHERE operator = ? OR notes = ?`, [DEMO_MARK, DEMO_MARK]);
    await connection.query(`DELETE FROM booking WHERE notes = ?`, [DEMO_MARK]);
    await connection.query(`DELETE FROM member_card WHERE member_phone LIKE ?`, [`${MEMBER_PREFIX}%`]);
    await connection.query(`DELETE FROM member WHERE phone LIKE ?`, [`${MEMBER_PREFIX}%`]);

    await connection.query(`
      INSERT INTO staff (id, store_id, name, phone, avatar, gender, is_teacher, roles, role_code, teacher_types, teaching_years, expertise, bio, status)
      VALUES
      (11, ?, '林知夏', '13890000011', 'https://api.dicebear.com/7.x/avataaars/svg?seed=林知夏', 'female', 1, '["teacher","sales"]', 'sales', '["group","private"]', 6, '流瑜伽, 私教', '负责课程和会员成交', 1),
      (12, ?, '周予安', '13890000012', 'https://api.dicebear.com/7.x/avataaars/svg?seed=周予安', 'male', 1, '["teacher"]', 'teacher', '["group"]', 4, '普拉提, 体态', '擅长团课与体态调整', 1)
      ON DUPLICATE KEY UPDATE name = VALUES(name)
    `, [STORE_ID, STORE_ID]);

    await connection.query(`
      INSERT INTO course_category (id, store_id, name, description) VALUES
      (21, ?, '私教课', '私教与定制服务'),
      (22, ?, '团课', '常规团课与热门课程')
      ON DUPLICATE KEY UPDATE name = VALUES(name)
    `, [STORE_ID, STORE_ID]);

    await connection.query(`
      INSERT INTO course (id, store_id, category_id, name, duration, base_fee, teacher_id, description, difficulty, capacity, color, status)
      VALUES
      (21, ?, 22, '晨间唤醒流瑜伽', 60, 1.00, 11, '适合早晨的轻流动课程', 1, 18, '#ef8d65', 1),
      (22, ?, 22, '核心雕刻普拉提', 60, 2.00, 12, '核心训练与体态管理', 2, 12, '#74b9ff', 1),
      (23, ?, 21, '会员私教定制课', 45, 3.50, 11, '按目标定制的深度私教', 3, 6, '#a29bfe', 1)
      ON DUPLICATE KEY UPDATE name = VALUES(name)
    `, [STORE_ID, STORE_ID, STORE_ID]);

    await connection.query(`
      INSERT INTO schedule (id, store_id, course_id, teacher_id, date, start_time, end_time, max_capacity, current_count, fee, status)
      VALUES
      (21, ?, 21, 11, CURDATE(), '09:30:00', '10:30:00', 18, 12, 1.00, 1),
      (22, ?, 22, 12, CURDATE(), '14:00:00', '15:00:00', 12, 9, 2.00, 1),
      (23, ?, 23, 11, DATE_ADD(CURDATE(), INTERVAL 1 DAY), '19:00:00', '19:45:00', 6, 2, 3.50, 1)
      ON DUPLICATE KEY UPDATE current_count = VALUES(current_count)
    `, [STORE_ID, STORE_ID, STORE_ID]);

    const members = [
      ['13890001001', STORE_ID, '宋可心', 'https://api.dicebear.com/7.x/avataaars/svg?seed=宋可心', 'female', 'premium'],
      ['13890001002', STORE_ID, '许静宜', 'https://api.dicebear.com/7.x/avataaars/svg?seed=许静宜', 'female', 'regular'],
      ['13890001003', STORE_ID, '陆明远', 'https://api.dicebear.com/7.x/avataaars/svg?seed=陆明远', 'male', 'regular'],
      ['13890001004', STORE_ID, '陈一诺', 'https://api.dicebear.com/7.x/avataaars/svg?seed=陈一诺', 'female', 'premium'],
      ['13890001005', STORE_ID, '赵子昂', 'https://api.dicebear.com/7.x/avataaars/svg?seed=赵子昂', 'male', 'guest']
    ];
    await upsertRows(connection, `
      INSERT INTO member (phone, store_id, name, avatar, gender, member_type, status)
      VALUES (?, ?, ?, ?, ?, ?, 1)
      ON DUPLICATE KEY UPDATE name = VALUES(name), avatar = VALUES(avatar), gender = VALUES(gender), member_type = VALUES(member_type), status = 1
    `, members);

    await connection.query(`
      INSERT INTO card_template (id, store_id, name, type, price, total_count, total_value, validity_days, is_published, status, description)
      VALUES
      (21, ?, '演示3次体验卡', 'count', 99.00, 3, 0.00, 30, 1, 1, '用于演示统计数据'),
      (22, ?, '演示月卡', 'duration', 399.00, 0, 0.00, 30, 1, 1, '用于演示统计数据'),
      (23, ?, '演示储值卡', 'value', 500.00, 0, 800.00, 180, 1, 1, '用于演示统计数据')
      ON DUPLICATE KEY UPDATE name = VALUES(name)
    `, [STORE_ID, STORE_ID, STORE_ID]);

    await connection.query(`
      INSERT INTO member_card (id, store_id, member_phone, template_id, remaining_count, remaining_value, expire_date, status)
      VALUES
      (21, ?, ?, 21, 0, 0, ?, 1),
      (22, ?, ?, 22, 1, 0, ?, 1),
      (23, ?, ?, 23, 0, 320.00, ?, 1),
      (24, ?, ?, 21, 2, 0, ?, 1),
      (25, ?, ?, 22, 0, 0, ?, 0)
      ON DUPLICATE KEY UPDATE remaining_count = VALUES(remaining_count), remaining_value = VALUES(remaining_value), expire_date = VALUES(expire_date), status = VALUES(status)
    `, [
      STORE_ID, '13890001001', daysFromNow(-2),
      STORE_ID, '13890001002', daysFromNow(18),
      STORE_ID, '13890001003', daysFromNow(-10),
      STORE_ID, '13890001004', daysFromNow(12),
      STORE_ID, '13890001005', daysFromNow(40)
    ]);

    await connection.query(`
      INSERT INTO booking (id, store_id, member_phone, schedule_id, course_id, teacher_id, date, start_time, end_time, member_card_id, status, notes)
      VALUES
      (21, ?, ?, 21, 21, 11, CURDATE(), '09:30:00', '10:30:00', 22, 'checked_in', ?),
      (22, ?, ?, 22, 22, 12, CURDATE(), '14:00:00', '15:00:00', 23, 'pending', ?),
      (23, ?, ?, 23, 23, 11, DATE_ADD(CURDATE(), INTERVAL 1 DAY), '19:00:00', '19:45:00', 24, 'waiting', ?)
      ON DUPLICATE KEY UPDATE status = VALUES(status), notes = VALUES(notes)
    `, [
      STORE_ID, '13890001002', DEMO_MARK,
      STORE_ID, '13890001003', DEMO_MARK,
      STORE_ID, '13890001004', DEMO_MARK
    ]);

    await connection.query(`
      INSERT INTO consumption (id, store_id, member_phone, member_card_id, booking_id, amount, type, item_name, payment_method, notes, operator)
      VALUES
      (21, ?, ?, 22, 21, 1.00, 'consume', '晨间唤醒流瑜伽', 'member_card', ?, ?),
      (22, ?, ?, 23, 22, 2.00, 'consume', '核心雕刻普拉提', 'member_card', ?, ?),
      (23, ?, ?, 24, NULL, 99.00, 'purchase', '演示3次体验卡', 'wechat', ?, ?),
      (24, ?, ?, 23, NULL, 500.00, 'purchase', '演示储值卡', 'wechat', ?, ?),
      (25, ?, ?, 22, NULL, 1.00, 'consume', '晨间唤醒流瑜伽', 'member_card', ?, ?)
      ON DUPLICATE KEY UPDATE amount = VALUES(amount), notes = VALUES(notes), operator = VALUES(operator)
    `, [
      STORE_ID, '13890001002', DEMO_MARK, DEMO_MARK,
      STORE_ID, '13890001003', DEMO_MARK, DEMO_MARK,
      STORE_ID, '13890001001', DEMO_MARK, DEMO_MARK,
      STORE_ID, '13890001003', DEMO_MARK, DEMO_MARK,
      STORE_ID, '13890001004', DEMO_MARK, DEMO_MARK
    ]);

    await connection.commit();
    console.log('✅ 统计报表演示数据已准备好');
  } catch (err) {
    await connection.rollback();
    console.error('❌ 注入失败:', err.message);
    process.exitCode = 1;
  } finally {
    await connection.end();
  }
}

seed();
