-- 太太太之光 瑜伽馆约课系统 数据库迁移 v1.4
-- 更新员工表结构，支持多角色和老师详细信息
-- 日期: 2026-04-11

-- ============================================
-- 1. 更新 staff 表结构
-- ============================================

-- 添加新的角色字段（JSON数组，支持多选）
ALTER TABLE `staff` ADD COLUMN `roles` JSON DEFAULT NULL COMMENT '角色列表: manager/teacher/receptionist/parttime/sales' AFTER `phone`;

-- 添加老师标识字段
ALTER TABLE `staff` ADD COLUMN `is_teacher` BOOLEAN DEFAULT FALSE COMMENT '是否为老师角色' AFTER `roles`;

-- 添加老师类型字段（团课/私教，可多选）
ALTER TABLE `staff` ADD COLUMN `teacher_types` JSON DEFAULT NULL COMMENT '教学类型: group/private' AFTER `is_teacher`;

-- 添加教学年限字段
ALTER TABLE `staff` ADD COLUMN `teaching_years` INT DEFAULT NULL COMMENT '教学年限' AFTER `teacher_types`;

-- 添加擅长领域字段
ALTER TABLE `staff` ADD COLUMN `expertise` TEXT DEFAULT NULL COMMENT '擅长领域描述' AFTER `teaching_years`;

-- 添加老师简介字段
ALTER TABLE `staff` ADD COLUMN `bio` TEXT DEFAULT NULL COMMENT '老师简介' AFTER `expertise`;

-- 添加更新时间字段
ALTER TABLE `staff` ADD COLUMN `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间' AFTER `created_at`;

-- ============================================
-- 2. 迁移原有 position 数据到 roles
-- ============================================

-- 将原有的 position 单选值迁移到 roles 多选数组
UPDATE `staff` SET `roles` = JSON_ARRAY(`position`) WHERE `position` IS NOT NULL;

-- 设置 is_teacher 标识
UPDATE `staff` SET `is_teacher` = TRUE WHERE `position` = 'teacher';

-- ============================================
-- 3. 删除原有的 position 字段
-- ============================================

ALTER TABLE `staff` DROP COLUMN `position`;

-- ============================================
-- 4. 添加索引优化查询
-- ============================================

CREATE INDEX idx_staff_is_teacher ON `staff`(`is_teacher`);

-- ============================================
-- 5. 更新注释
-- ============================================

ALTER TABLE `staff` COMMENT '员工表（v1.4更新：支持多角色和老师详细信息）';

-- ============================================
-- 6. 角色枚举说明
-- ============================================
-- roles 字段为 JSON 数组，可包含以下值：
-- - 'manager' - 店长
-- - 'teacher' - 老师
-- - 'receptionist' - 前台
-- - 'parttime' - 兼职
-- - 'sales' - 销售

-- teacher_types 字段为 JSON 数组，可包含以下值：
-- - 'group' - 团课老师
-- - 'private' - 私教老师

-- ============================================
-- 7. 测试数据更新（可选）
-- ============================================

-- 更新测试老师数据
UPDATE `staff` SET 
  `teacher_types` = JSON_ARRAY('group', 'private'),
  `teaching_years` = 5,
  `expertise` = '擅长普拉提、瑜伽基础、冥想疗愈',
  `bio` = '拥有国际瑜伽认证，专注于身心平衡练习，授课风格温柔细致'
WHERE `name` LIKE '%老师%' AND `is_teacher` = TRUE;