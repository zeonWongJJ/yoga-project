-- 太太太之光 瑜伽馆约课系统 数据库迁移
-- 版本: v1.8
-- 创建日期: 2026-04-13
-- 说明: 新增门店动态内容相关表（dynamic/comment/like/forward/consumption）

-- ============================================
-- 1. 动态内容表
-- ============================================
CREATE TABLE `dynamic` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `type` TINYINT NOT NULL DEFAULT 1 COMMENT '类型: 1-图文 2-视频 3-跟练',
  `title` VARCHAR(200) NOT NULL COMMENT '标题',
  `content` TEXT NOT NULL COMMENT '正文内容',
  `images` JSON COMMENT '图片数组(图文类型,最多6张)',
  `video_url` VARCHAR(500) COMMENT '视频URL(视频/跟练类型)',
  `location` VARCHAR(200) COMMENT '发布地址',
  `like_count` INT DEFAULT 0 COMMENT '点赞数',
  `comment_count` INT DEFAULT 0 COMMENT '评论数',
  `forward_count` INT DEFAULT 0 COMMENT '转发数',
  `status` TINYINT DEFAULT 0 COMMENT '状态: 0-草稿 1-发布',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted_at` DATETIME DEFAULT NULL COMMENT '软删除时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='动态内容表';

-- ============================================
-- 2. 评论表
-- ============================================
CREATE TABLE `comment` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL COMMENT '动态ID',
  `user_id` INT NOT NULL COMMENT '用户ID',
  `parent_id` INT DEFAULT 0 COMMENT '父评论ID, 0为一级评论',
  `reply_to` INT COMMENT '回复的用户ID',
  `content` VARCHAR(1000) NOT NULL COMMENT '评论内容',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`),
  FOREIGN KEY (`parent_id`) REFERENCES `comment`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`reply_to`) REFERENCES `user`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='评论表';

-- ============================================
-- 3. 点赞表
-- ============================================
CREATE TABLE `like` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL COMMENT '动态ID',
  `user_id` INT NOT NULL COMMENT '用户ID',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`),
  UNIQUE KEY `uk_dynamic_user` (`dynamic_id`, `user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='点赞表';

-- ============================================
-- 4. 转发记录表
-- ============================================
CREATE TABLE `forward` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL COMMENT '动态ID',
  `user_id` INT NOT NULL COMMENT '用户ID',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='转发记录表';

-- ============================================
-- 5. 消费记录表
-- ============================================
CREATE TABLE `consumption` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `member_phone` VARCHAR(20) NOT NULL COMMENT '会员手机号',
  `type` ENUM('purchase','recharge','consume','refund') NOT NULL COMMENT '类型: 购卡/充值/消费/退款',
  `amount` DECIMAL(10,2) NOT NULL COMMENT '金额',
  `item_name` VARCHAR(200) COMMENT '消费项目名称',
  `payment_method` ENUM('wechat','alipay','cash','other') COMMENT '支付方式',
  `notes` TEXT COMMENT '备注信息',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`),
  FOREIGN KEY (`member_phone`) REFERENCES `member`(`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='消费记录表';

-- ============================================
-- 索引（提高查询性能）
-- ============================================
CREATE INDEX idx_dynamic_store ON `dynamic`(`store_id`);
CREATE INDEX idx_dynamic_status ON `dynamic`(`status`);
CREATE INDEX idx_dynamic_created ON `dynamic`(`created_at`);
CREATE INDEX idx_comment_dynamic ON `comment`(`dynamic_id`);
CREATE INDEX idx_comment_user ON `comment`(`user_id`);
CREATE INDEX idx_comment_parent ON `comment`(`parent_id`);
CREATE INDEX idx_like_dynamic ON `like`(`dynamic_id`);
CREATE INDEX idx_like_user ON `like`(`user_id`);
CREATE INDEX idx_forward_dynamic ON `forward`(`dynamic_id`);
CREATE INDEX idx_forward_user ON `forward`(`user_id`);
CREATE INDEX idx_consumption_store ON `consumption`(`store_id`);
CREATE INDEX idx_consumption_member ON `consumption`(`member_phone`);
CREATE INDEX idx_consumption_type ON `consumption`(`type`);
CREATE INDEX idx_consumption_created ON `consumption`(`created_at`);