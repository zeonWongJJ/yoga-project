-- ============================================
-- 数据库迁移 v1.7 - 预约约束功能
-- 创建日期: 2026-04-12
-- ============================================

-- 1. 门店表增加营业时间字段（用于预约时间约束）
ALTER TABLE `store` 
ADD COLUMN `business_hours_start` TIME DEFAULT '08:00:00' COMMENT '营业开始时间' AFTER `business_hours`,
ADD COLUMN `business_hours_end` TIME DEFAULT '21:00:00' COMMENT '营业结束时间' AFTER `business_hours_start`;

-- 2. 排课表增加预约截止时间字段
ALTER TABLE `schedule`
ADD COLUMN `booking_deadline_minutes` INT DEFAULT 120 COMMENT '预约截止时间(开课前N分钟)' AFTER `status`;

-- 3. 课程表增加私教预约时长限制字段
ALTER TABLE `course`
ADD COLUMN `min_booking_duration` INT DEFAULT 30 COMMENT '私教最短预约时长(分钟)' AFTER `description`,
ADD COLUMN `max_booking_duration` INT DEFAULT 120 COMMENT '私教最长预约时长(分钟)' AFTER `min_booking_duration`,
ADD COLUMN `advance_booking_hours` INT DEFAULT 2 COMMENT '私教提前预约时间(小时)' AFTER `max_booking_duration`;

-- 4. 排课表增加课程状态字段（已取消、已停课）
ALTER TABLE `schedule`
ADD COLUMN `is_cancelled` TINYINT DEFAULT 0 COMMENT '是否取消: 0-正常 1-已取消' AFTER `booking_deadline_minutes`,
ADD COLUMN `is_paused` TINYINT DEFAULT 0 COMMENT '是否停课: 0-正常 1-已停课' AFTER `is_cancelled`;

-- 5. 预约表支持私教预约（允 NULL）
ALTER TABLE `booking`
MODIFY COLUMN `schedule_id` INT NULL COMMENT '排课ID(私教预约可为NULL)',
ADD COLUMN `teacher_id` INT NULL COMMENT '私教老师ID' AFTER `schedule_id`,
ADD COLUMN `course_id` INT NULL COMMENT '私教课程ID' AFTER `teacher_id`,
ADD COLUMN `date` DATE NULL COMMENT '私教预约日期' AFTER `course_id`,
ADD COLUMN `start_time` TIME NULL COMMENT '私教开始时间' AFTER `date`,
ADD COLUMN `end_time` TIME NULL COMMENT '私教结束时间' AFTER `start_time`;

-- 6. 添加外键约束
ALTER TABLE `booking`
ADD CONSTRAINT `fk_booking_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `staff`(`id`),
ADD CONSTRAINT `fk_booking_course` FOREIGN KEY (`course_id`) REFERENCES `course`(`id`);

-- 7. 更新初始门店数据
UPDATE `store` SET `business_hours_start` = '08:00:00', `business_hours_end` = '21:00:00' WHERE `id` = 1;

-- 8. 创建预约验证视图（便于查询）
CREATE OR REPLACE VIEW `v_available_schedule` AS
SELECT 
  s.*,
  c.name as course_name,
  c.category as course_category,
  c.duration as course_duration,
  st.name as teacher_name,
  st.gender as teacher_gender,
  (s.max_capacity - s.current_count) as available_slots,
  CASE 
    WHEN s.is_cancelled = 1 THEN '已取消'
    WHEN s.is_paused = 1 THEN '已停课'
    WHEN s.current_count >= s.max_capacity THEN '已满员'
    WHEN CONCAT(s.date, ' ', s.start_time) <= NOW() THEN '已开始'
    WHEN CONCAT(s.date, ' ', s.start_time) <= DATE_ADD(NOW(), INTERVAL s.booking_deadline_minutes MINUTE) THEN '即将截止'
    ELSE '可预约'
  END as booking_status
FROM `schedule` s
LEFT JOIN `course` c ON s.course_id = c.id
LEFT JOIN `staff` st ON s.teacher_id = st.id;

-- 9. 创建会员卡可用状态视图
CREATE OR REPLACE VIEW `v_member_card_status` AS
SELECT 
  mc.*,
  ct.name as card_name,
  ct.type as card_type,
  m.name as member_name,
  CASE 
    WHEN ct.type = 'duration' AND mc.expire_date < CURDATE() THEN '已过期'
    WHEN ct.type = 'count' AND mc.remaining_count <= 0 THEN '次数不足'
    WHEN ct.type = 'value' AND mc.remaining_value <= 0 THEN '余额不足'
    WHEN mc.status = 0 THEN '已失效'
    ELSE '可用'
  END as card_status
FROM `member_card` mc
LEFT JOIN `card_template` ct ON mc.template_id = ct.id
LEFT JOIN `member` m ON mc.member_phone = m.phone;

-- ============================================
-- 迁移完成提示
-- ============================================
SELECT 'v1.7 预约约束功能迁移完成！' as message;