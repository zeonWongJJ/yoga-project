-- 太太太之光 v1.3 数据库迁移脚本
-- 执行日期: 2026-04-10
-- 更新内容: 新增轮播图表、更新门店表

-- ============================================
-- 1. 更新门店表
-- ============================================
ALTER TABLE `store` ADD COLUMN `manager_name` VARCHAR(50) COMMENT '负责人姓名' AFTER `business_hours`;
ALTER TABLE `store` ADD COLUMN `manager_phone` VARCHAR(20) COMMENT '负责人电话' AFTER `manager_name`;
ALTER TABLE `store` ADD COLUMN `description` TEXT COMMENT '门店描述' AFTER `manager_phone`;
ALTER TABLE `store` ADD COLUMN `latitude` DECIMAL(10, 7) COMMENT '纬度' AFTER `description`;
ALTER TABLE `store` ADD COLUMN `longitude` DECIMAL(10, 7) COMMENT '经度' AFTER `latitude`;
ALTER TABLE `store` ADD COLUMN `cover_image` VARCHAR(255) COMMENT '门店封面图' AFTER `longitude`;

-- ============================================
-- 2. 新增轮播图表
-- ============================================
CREATE TABLE IF NOT EXISTS `banner` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `title` VARCHAR(100) COMMENT '标题',
  `image_url` VARCHAR(255) NOT NULL COMMENT '图片URL',
  `link_type` ENUM('none', 'course', 'schedule', 'url') DEFAULT 'none' COMMENT '链接类型',
  `link_value` VARCHAR(255) COMMENT '链接值',
  `sort_order` INT DEFAULT 0 COMMENT '排序',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-启用 0-停用',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='轮播图表';

CREATE INDEX idx_banner_store ON `banner`(`store_id`);
CREATE INDEX idx_banner_status ON `banner`(`status`);

-- ============================================
-- 3. 更新门店数据
-- ============================================
UPDATE `store` SET 
  `manager_name` = '张经理',
  `manager_phone` = '13800000001',
  `description` = '太太之光瑜伽馆，专注瑜伽健身10年，提供专业的瑜伽课程和舒适的练习环境。',
  `business_hours` = '08:00-21:00'
WHERE `id` = 1;

-- 插入测试轮播图
INSERT INTO `banner` (`store_id`, `title`, `image_url`, `sort_order`) VALUES
(1, '新店开业优惠', 'https://picsum.photos/800/400?random=1', 1),
(1, '瑜伽体验课', 'https://picsum.photos/800/400?random=2', 2),
(1, '会员专享福利', 'https://picsum.photos/800/400?random=3', 3);

-- ============================================
-- 迁移完成
-- ============================================
SELECT 'Migration v1.3 completed successfully!' AS message;