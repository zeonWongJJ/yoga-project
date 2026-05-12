const mysql = require('mysql2/promise');
require('dotenv').config();

async function seed() {
  console.log('🌱 开始注入 V6 演示业务数据...');
  const c = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'taitai_light',
    multipleStatements: true
  });

  try {
    // 1. 注入老师数据 (Staff)
    await c.query(`
      INSERT INTO staff (id, store_id, name, phone, avatar, gender, is_teacher, roles, role_code, teacher_types, teaching_years, expertise, bio, status) 
      VALUES 
      (1, 1, 'Elena', '13811112222', 'https://api.dicebear.com/7.x/avataaars/svg?seed=Elena', 'female', 1, '["teacher"]', 'teacher', '["group", "private"]', 5, '阿斯汤加, 流瑜伽', '资深瑜伽导师，RYT500认证', 1),
      (2, 1, 'Michael', '13833334444', 'https://api.dicebear.com/7.x/avataaars/svg?seed=Michael', 'male', 1, '["teacher"]', 'teacher', '["private"]', 8, '普拉提器械, 康复理疗', '专注于运动康复与核心力量训练', 1),
      (3, 1, 'Sarah', '13855556666', 'https://api.dicebear.com/7.x/avataaars/svg?seed=Sarah', 'female', 1, '["teacher"]', 'teacher', '["group"]', 3, '阴瑜伽, 冥想放松', '声音治愈，带你进入深层放松状态', 1)
      ON DUPLICATE KEY UPDATE name=name;
    `);

    // 2. 注入分类数据 (Category)
    await c.query(`
      INSERT INTO course_category (id, store_id, name, description) VALUES
      (1, 1, '流瑜伽', '动态连接呼吸与动作的流动练习'),
      (2, 1, '阴瑜伽', '深层筋膜拉伸与静态冥想'),
      (3, 1, '普拉提', '核心床与垫上核心力量训练'),
      (4, 1, '特色工坊', '倒立后弯等进阶技巧攻克')
      ON DUPLICATE KEY UPDATE name=name;
    `);

    // 3. 注入课程数据 (Course)
    await c.query(`
      INSERT INTO course (id, store_id, category_id, name, duration, base_fee, teacher_id, description, difficulty, capacity, color, cover_image, status) VALUES
      (1, 1, 1, '晨间唤醒：流瑜伽初阶', 60, 1.00, 1, '适合早晨的温和流动，唤醒身体能量', 1, 15, '#ef8d65', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=400&q=80', 1),
      (2, 1, 2, '深眠拉伸：阴瑜伽', 75, 1.50, 3, '通过长时间保持体式，释放深层压力', 2, 12, '#a29bfe', 'https://images.unsplash.com/photo-1593811167562-9cef47bfc4d7?auto=format&fit=crop&w=400&q=80', 1),
      (3, 1, 3, '核心雕刻：塑形普拉提', 60, 2.00, 2, '精准激活核心肌群，改善体态', 2, 8, '#74b9ff', 'https://images.unsplash.com/photo-1518611012118-696072aa579a?auto=format&fit=crop&w=400&q=80', 1),
      (4, 1, 4, '进阶挑战：手面倒立工坊', 90, 3.00, 1, '系统解析倒立发力机制，安全解锁高阶体式', 3, 6, '#ff7675', 'https://images.unsplash.com/photo-1552196563-552592596137?auto=format&fit=crop&w=400&q=80', 1)
      ON DUPLICATE KEY UPDATE 
        category_id=VALUES(category_id), 
        name=VALUES(name), 
        duration=VALUES(duration),
        base_fee=VALUES(base_fee),
        teacher_id=VALUES(teacher_id),
        difficulty=VALUES(difficulty),
        capacity=VALUES(capacity),
        status=1;
    `);

    // 4. 注入排课数据 (Schedule) - 安排在今天和明天
    await c.query(`
      INSERT INTO schedule (id, store_id, course_id, teacher_id, date, start_time, end_time, max_capacity, current_count, fee, status) VALUES
      (1, 1, 1, 1, CURDATE(), '10:00:00', '11:00:00', 15, 3, 1.00, 1),
      (2, 1, 2, 3, CURDATE(), '14:30:00', '15:45:00', 12, 1, 1.50, 1),
      (3, 1, 3, 2, CURDATE(), '18:00:00', '19:00:00', 8, 0, 2.00, 1),
      (4, 1, 4, 1, DATE_ADD(CURDATE(), INTERVAL 1 DAY), '10:00:00', '11:30:00', 6, 0, 3.00, 1)
      ON DUPLICATE KEY UPDATE date=VALUES(date);
    `);

    // 5. 注入会员数据 (Member)
    await c.query(`
      INSERT INTO member (phone, store_id, name, avatar, gender, member_type, status) VALUES
      ('13800138000', 1, '体验会员', 'https://api.dicebear.com/7.x/avataaars/svg?seed=Guest', 'female', 'guest', 1),
      ('13912345678', 1, '金牌VIP', 'https://api.dicebear.com/7.x/avataaars/svg?seed=VIP', 'female', 'premium', 1),
      ('18888888888', 1, '张三', 'https://api.dicebear.com/7.x/avataaars/svg?seed=ZhangSan', 'male', 'premium', 1)
      ON DUPLICATE KEY UPDATE name=name;
    `);

    // 6. 注入卡项模板 (Card Template)
    await c.query(`
      INSERT INTO card_template (id, store_id, name, type, price, total_count, total_value, validity_days, is_published, status, description) VALUES
      (1, 1, '新人体验3次卡', 'count', 99.00, 3, 0.00, 30, 1, 1, '限时特惠，仅限首次到店新客购买'),
      (2, 1, '季度畅练卡', 'duration', 1999.00, 0, 0.00, 90, 1, 1, '90天内不限次数畅练所有基础团课'),
      (3, 1, 'VIP尊享储值卡', 'value', 5000.00, 0, 5800.00, 365, 1, 1, '充5000得5800，可用于私教及工作坊扣费')
      ON DUPLICATE KEY UPDATE name=name;
    `);

    // 7. 注入会员卡数据 (Member Card) - 核心修复点：强制 store_id = 1
    await c.query(`
      INSERT INTO member_card (id, store_id, member_phone, template_id, remaining_count, remaining_value, expire_date, status) VALUES
      (1, 1, '18888888888', 1, 3, 0, DATE_ADD(CURDATE(), INTERVAL 30 DAY), 1),
      (2, 1, '18888888888', 2, 0, 0, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 1),
      (3, 1, '18888888888', 3, 0, 5800.00, DATE_ADD(CURDATE(), INTERVAL 365 DAY), 1),
      (4, 1, '13912345678', 2, 0, 0, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 1),
      (5, 1, '13800138000', 1, 10, 0, NULL, 1),
      (6, 1, '13800138000', 2, 8, 0, NULL, 1),
      (7, 1, '13800138000', 3, 9, 0, NULL, 1)
      ON DUPLICATE KEY UPDATE store_id=1, member_phone=VALUES(member_phone);
    `);

    // 7. 注入社交动态 (Dynamics)
    await c.query(`
      INSERT INTO dynamic (id, store_id, member_phone, type, title, content, images, video_url, location, like_count, comment_count, status) VALUES
      (1, 1, '13912345678', 'image', '今日份的流汗与拉伸', '阴瑜伽真的太舒服了，感觉全身经络都被打开了！感谢 Sarah 老师的温柔指导。', '["https://images.unsplash.com/photo-1599901860904-17e6ed7083a0?auto=format&fit=crop&w=800&q=80"]', NULL, '智策旗舰店', 12, 3, 1),
      (2, 1, '13811112222', 'video', '10分钟晨间肩颈理疗跟练', '早上起床不知道练什么？跟着这套动作，快速激活肩颈，告别僵硬！', NULL, 'https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/720/Big_Buck_Bunny_720_10s_1MB.mp4', '主理人发布', 45, 8, 1)
      ON DUPLICATE KEY UPDATE title=title;
    `);

    // 8. 重置 Admin 密码为哈希版 (确保能登录)
    const bcrypt = require('bcryptjs');
    const salt = await bcrypt.genSalt(10);
    const hash = await bcrypt.hash('root123', salt);
    await c.query('UPDATE admin_user SET password_hash = ? WHERE username = "admin"', [hash]);

    console.log('✅ 数据注入成功！');
  } catch (err) {
    console.error('❌ 注入失败:', err);
  } finally {
    await c.end();
  }
}

seed();
