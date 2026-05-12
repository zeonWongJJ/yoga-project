-- 太太太之光 V2.3 数据库基础底座升级 (V6 UI 联动)
-- 1. 新增商城商品表
-- 2. 新增视频课程表
-- 3. 增强会员卡描述能力

USE `taitai_light`;

-- ============================================
-- 1. 商城商品表
-- ============================================
CREATE TABLE IF NOT EXISTS `product` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1 COMMENT '门店ID',
  `name` VARCHAR(200) NOT NULL COMMENT '商品名称',
  `price` DECIMAL(10,2) NOT NULL COMMENT '价格',
  `original_price` DECIMAL(10,2) COMMENT '原价',
  `image` VARCHAR(500) COMMENT '商品主图',
  `images` JSON COMMENT '详情图片轮播',
  `description` TEXT COMMENT '商品描述',
  `stock` INT DEFAULT 99 COMMENT '库存',
  `sales` INT DEFAULT 0 COMMENT '销量',
  `category` VARCHAR(50) DEFAULT 'peripheral' COMMENT '分类: 周边/器材/服饰',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-上架 0-下架',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='商城商品表';

-- ============================================
-- 2. 视频课程表 (跟练)
-- ============================================
CREATE TABLE IF NOT EXISTS `video_course` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1 COMMENT '门店ID',
  `title` VARCHAR(200) NOT NULL COMMENT '标题',
  `cover` VARCHAR(500) COMMENT '封面图',
  `video_url` VARCHAR(500) NOT NULL COMMENT '视频URL',
  `duration` INT COMMENT '时长(秒)',
  `difficulty` ENUM('beginner', 'intermediate', 'advanced') DEFAULT 'beginner' COMMENT '难度',
  `category` VARCHAR(50) DEFAULT 'yoga' COMMENT '分类: 瑜伽/普拉提/冥想',
  `view_count` INT DEFAULT 0 COMMENT '播放次数',
  `description` TEXT COMMENT '描述',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-发布 0-隐藏',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='视频课程表';

-- ============================================
-- 3. 增强会员卡模板
-- ============================================
ALTER TABLE `card_template` ADD COLUMN `description` TEXT COMMENT '卡项详细介绍(权益说明)' AFTER `name`;
ALTER TABLE `card_template` ADD COLUMN `image` VARCHAR(500) COMMENT '卡面背景图' AFTER `description`;

-- 初始一些 V6 测试数据
INSERT INTO `product` (`name`, `price`, `original_price`, `category`, `image`, `description`) VALUES 
('专业加厚瑜伽垫', 199.00, 299.00, '器材', 'https://images.unsplash.com/photo-1592432676556-38174f0bd9f1?q=80&w=400', '防滑耐磨，专业级品质'),
('品牌定制运动水壶', 59.00, 89.00, '周边', 'https://images.unsplash.com/photo-1523362622745-120067644265?q=80&w=400', '不锈钢材质，保温保冷');

INSERT INTO `video_course` (`title`, `video_url`, `cover`, `duration`, `difficulty`, `category`) VALUES 
('晨间唤醒：20分钟流瑜伽', 'https://www.w3schools.com/html/mov_bbb.mp4', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?q=80&w=400', 1200, 'beginner', 'yoga'),
('普拉提核心塑形入门', 'https://www.w3schools.com/html/mov_bbb.mp4', 'https://images.unsplash.com/photo-1518310383802-640c2de311b2?q=80&w=400', 900, 'intermediate', '普拉提');
