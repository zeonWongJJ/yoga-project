-- 太太太之光 瑜伽馆约课系统 数据库迁移 v1.5
-- 新增私教老师作息管理功能
-- 日期: 2026-04-11

-- ============================================
-- 1. 课程表新增私教预约限制字段
-- ============================================

ALTER TABLE `course` ADD COLUMN `min_booking_duration` INT DEFAULT 30 COMMENT '最短预约时长(分钟)' AFTER `allowed_cards`;
ALTER TABLE `course` ADD COLUMN `max_booking_duration` INT DEFAULT 120 COMMENT '最长预约时长(分钟)' AFTER `min_booking_duration`;
ALTER TABLE `course` ADD COLUMN `advance_booking_hours` INT DEFAULT NULL COMMENT '提前预约时间(小时)，NULL不限制' AFTER `max_booking_duration`;

-- ============================================
-- 2. 创建老师周作息表
-- ============================================

CREATE TABLE IF NOT EXISTS `teacher_weekly_schedule` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `teacher_id` INT NOT NULL COMMENT '老师ID，关联staff表',
  `day_of_week` TINYINT NOT NULL COMMENT '星期几：1=周一, 2=周二, ..., 7=周日',
  `start_time` TIME NOT NULL COMMENT '开始时间',
  `end_time` TIME NOT NULL COMMENT '结束时间',
  `type` ENUM('work', 'break') DEFAULT 'work' COMMENT 'work=上班时间, break=休息时间',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX `idx_teacher_day` (`teacher_id`, `day_of_week`),
  INDEX `idx_teacher_type` (`teacher_id`, `type`),
  FOREIGN KEY (`teacher_id`) REFERENCES `staff`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='老师周作息表';

-- ============================================
-- 3. 创建老师休息日表
-- ============================================

CREATE TABLE IF NOT EXISTS `teacher_day_off` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `teacher_id` INT NOT NULL COMMENT '老师ID，关联staff表',
  `date` DATE NOT NULL COMMENT '休息日期',
  `start_time` TIME DEFAULT NULL COMMENT '开始时间，NULL表示全天休息',
  `end_time` TIME DEFAULT NULL COMMENT '结束时间，NULL表示全天休息',
  `reason` VARCHAR(100) DEFAULT NULL COMMENT '休息原因备注',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX `idx_teacher_date` (`teacher_id`, `date`),
  FOREIGN KEY (`teacher_id`) REFERENCES `staff`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='老师特殊休息日表';

-- ============================================
-- 4. 插入默认作息示例数据（可选）
-- ============================================

-- 为现有私教老师设置默认作息（周一到周五 9:00-18:00，午休 12:00-13:00）
-- 注意：执行前请确认是否有私教老师

-- ============================================
-- 5. 更新预约表支持私教预约
-- ============================================

-- 预约表已存在，确认字段完整性
-- booking 表应包含：member_id, schedule_id(团课), teacher_id(私教), course_id(私教), date, start_time, end_time, status

-- ============================================
-- 迁移完成提示
-- ============================================

SELECT 'v1.5 迁移完成：私教作息管理功能已添加' AS message;