-- 太太之光 V2.0 数据库性能优化
-- 建立复合索引与高频查询优化

USE `taitai_light`;

-- 1. 排课表优化：针对日历查询和老师筛选
CREATE INDEX idx_schedule_date_time ON `schedule`(`date`, `start_time`);
CREATE INDEX idx_schedule_teacher ON `schedule`(`teacher_id`);

-- 2. 预约表优化：针对会员查询和防重复预约检查
CREATE INDEX idx_booking_member_schedule ON `booking`(`member_phone`, `schedule_id`);
CREATE INDEX idx_booking_status ON `booking`(`status`);

-- 3. 会员卡表优化：针对有效性快速检索
CREATE INDEX idx_member_card_expiry ON `member_card`(`status`, `expire_date`);

-- 4. 用户表优化：针对联合登录
CREATE INDEX idx_user_role ON `user`(`role`);
