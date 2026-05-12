-- 太太之光 V2.2 数据库预约系统加固
-- 1. 扩展预约状态，增加等位支持
-- 2. 增加预约备注字段

USE `taitai_light`;

-- 修改 booking 表状态枚举，增加 waiting
ALTER TABLE `booking` MODIFY COLUMN `status` ENUM('booked', 'cancelled', 'checked_in', 'waiting') DEFAULT 'booked' COMMENT '状态: 已预约/已取消/已签到/等位中';

-- 增加 notes 字段 (如果不存在)
ALTER TABLE `booking` ADD COLUMN IF NOT EXISTS `notes` TEXT COMMENT '预约备注' AFTER `status`;

-- 确保 store_id 有默认值或者在插入时明确提供
ALTER TABLE `booking` ALTER COLUMN `store_id` SET DEFAULT 1;
