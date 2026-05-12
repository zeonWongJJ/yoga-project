-- 太太太之光 v1.1 数据库迁移脚本
-- 执行日期: 2026-04-10
-- 更新内容: 新增课程分类表、更新课程表和排课表

-- ============================================
-- 1. 新增课程分类表
-- ============================================
CREATE TABLE IF NOT EXISTS `course_category` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `name` VARCHAR(50) NOT NULL COMMENT '分类名称',
  `sort_order` INT DEFAULT 0 COMMENT '排序',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-启用 0-停用',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课程分类表';

CREATE INDEX idx_category_store ON `course_category`(`store_id`);

-- 插入默认分类数据
INSERT INTO `course_category` (`store_id`, `name`, `sort_order`) VALUES
(1, '团课', 1),
(1, '精品课', 2),
(1, '私教', 3);

-- ============================================
-- 2. 更新课程表
-- ============================================
-- 新增 category_id 字段（关联课程分类）
ALTER TABLE `course` ADD COLUMN `category_id` INT COMMENT '课程分类ID' AFTER `store_id`;
ALTER TABLE `course` ADD FOREIGN KEY (`category_id`) REFERENCES `course_category`(`id`);

-- 新增 base_fee 字段（基础课时费）
ALTER TABLE `course` ADD COLUMN `base_fee` DECIMAL(10,2) DEFAULT 0 COMMENT '基础课时费(元)' AFTER `duration`;

-- 新增 allowed_cards 字段（可预约会员卡）
ALTER TABLE `course` ADD COLUMN `allowed_cards` JSON COMMENT '可预约会员卡模板ID列表' AFTER `description`;

-- 创建索引
CREATE INDEX idx_course_category_id ON `course`(`category_id`);

-- 更新现有课程数据：设置 category_id（根据原 category 字段映射）
UPDATE `course` SET `category_id` = 
  CASE 
    WHEN `category` = 'group' THEN 1
    WHEN `category` = 'boutique' THEN 2
    WHEN `category` = 'private' THEN 3
    ELSE 1
  END
WHERE `category_id` IS NULL;

-- 设置默认课时费
UPDATE `course` SET `base_fee` = 100 WHERE `base_fee` = 0 OR `base_fee` IS NULL;

-- ============================================
-- 3. 更新排课表
-- ============================================
-- 新增 fee 字段（本次课时费）
ALTER TABLE `schedule` ADD COLUMN `fee` DECIMAL(10,2) DEFAULT 0 COMMENT '本次课时费(元)' AFTER `end_time`;

-- 新增 booking_deadline_minutes 字段（预约截止分钟数）
ALTER TABLE `schedule` ADD COLUMN `booking_deadline_minutes` INT DEFAULT 60 COMMENT '预约截止时间(上课前多少分钟)' AFTER `fee`;

-- 设置默认值
UPDATE `schedule` SET `fee` = 100 WHERE `fee` = 0 OR `fee` IS NULL;
UPDATE `schedule` SET `booking_deadline_minutes` = 60 WHERE `booking_deadline_minutes` IS NULL;

-- ============================================
-- 4. 清理旧字段（可选，保留兼容性）
-- ============================================
-- 保留原 category 字段用于兼容，但新代码使用 category_id

-- ============================================
-- 迁移完成
-- ============================================
SELECT 'Migration v1.1 completed successfully!' AS message;