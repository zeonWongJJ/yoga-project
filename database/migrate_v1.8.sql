-- ============================================
-- 数据库迁移 v1.8 - 门店动态内容与模块重组
-- 创建日期: 2026-04-13
-- ============================================

-- 1. 动态内容表（门店发布的图文/视频/跟练动态）
CREATE TABLE IF NOT EXISTS `dynamic` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `type` TINYINT NOT NULL COMMENT '类型: 1-图文 2-视频 3-跟练',
  `title` VARCHAR(200) NOT NULL COMMENT '标题',
  `content` TEXT NOT NULL COMMENT '正文内容(富文本)',
  `images` JSON COMMENT '图片数组(最多6张)',
  `video_url` VARCHAR(500) COMMENT '视频URL',
  `video_size` BIGINT COMMENT '视频文件大小(字节)',
  `location` VARCHAR(200) COMMENT '发布地址',
  `like_count` INT DEFAULT 0 COMMENT '点赞数',
  `comment_count` INT DEFAULT 0 COMMENT '评论数',
  `forward_count` INT DEFAULT 0 COMMENT '转发数',
  `status` TINYINT DEFAULT 0 COMMENT '状态: 0-草稿 1-已发布',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted_at` DATETIME DEFAULT NULL COMMENT '软删除时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='门店动态内容表';

-- 2. 评论表
CREATE TABLE IF NOT EXISTS `comment` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL COMMENT '动态ID',
  `user_id` INT NOT NULL COMMENT '用户ID',
  `parent_id` INT DEFAULT 0 COMMENT '父评论ID(0为一级评论)',
  `reply_to` INT DEFAULT NULL COMMENT '回复的用户ID',
  `content` VARCHAR(1000) NOT NULL COMMENT '评论内容',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `deleted_at` DATETIME DEFAULT NULL COMMENT '软删除时间',
  FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`id`),
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`),
  FOREIGN KEY (`parent_id`) REFERENCES `comment`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`reply_to`) REFERENCES `user`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='评论表';

-- 3. 点赞表
CREATE TABLE IF NOT EXISTS `like_record` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL COMMENT '动态ID',
  `user_id` INT NOT NULL COMMENT '用户ID',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  UNIQUE KEY `uk_dynamic_user` (`dynamic_id`, `user_id`),
  FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='点赞记录表';

-- 4. 转发记录表
CREATE TABLE IF NOT EXISTS `forward` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL COMMENT '动态ID',
  `user_id` INT NOT NULL COMMENT '用户ID',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`user_id`) REFERENCES `user`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='转发记录表';

-- 5. 消费记录表（会员详情页用）
CREATE TABLE IF NOT EXISTS `consumption` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `member_phone` VARCHAR(20) NOT NULL COMMENT '会员手机号',
  `type` ENUM('purchase', 'recharge', 'consume', 'refund') NOT NULL COMMENT '类型: 购卡/充值/消费/退款',
  `amount` DECIMAL(10,2) NOT NULL COMMENT '金额',
  `item_name` VARCHAR(200) COMMENT '消费项目名称',
  `payment_method` ENUM('wechat', 'alipay', 'cash', 'card') COMMENT '支付方式: 微信/支付宝/现金/刷卡',
  `member_card_id` INT COMMENT '关联会员卡ID',
  `booking_id` INT COMMENT '关联预约ID(消费时)',
  `notes` TEXT COMMENT '备注信息',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`),
  FOREIGN KEY (`member_phone`) REFERENCES `member`(`phone`),
  FOREIGN KEY (`member_card_id`) REFERENCES `member_card`(`id`),
  FOREIGN KEY (`booking_id`) REFERENCES `booking`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='消费记录表';

-- 6. 视频上传分片表（支持断点续传）
CREATE TABLE IF NOT EXISTS `video_chunk` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `upload_id` VARCHAR(100) NOT NULL COMMENT '上传唯一标识',
  `file_name` VARCHAR(255) NOT NULL COMMENT '原始文件名',
  `file_size` BIGINT NOT NULL COMMENT '文件总大小',
  `chunk_index` INT NOT NULL COMMENT '分片索引',
  `chunk_total` INT NOT NULL COMMENT '分片总数',
  `chunk_hash` VARCHAR(64) COMMENT '分片MD5',
  `status` TINYINT DEFAULT 0 COMMENT '状态: 0-上传中 1-已完成',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  UNIQUE KEY `uk_upload_chunk` (`upload_id`, `chunk_index`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='视频分片上传表';

-- 7. 门店表增加负责人字段（之前版本遗漏）
ALTER TABLE `store` 
ADD COLUMN IF NOT EXISTS `manager_name` VARCHAR(50) COMMENT '负责人姓名' AFTER `phone`,
ADD COLUMN IF NOT EXISTS `manager_phone` VARCHAR(20) COMMENT '负责人电话' AFTER `manager_name`,
ADD COLUMN IF NOT EXISTS `description` TEXT COMMENT '门店描述' AFTER `business_hours_end`,
ADD COLUMN IF NOT EXISTS `latitude` DECIMAL(10,7) COMMENT '纬度' AFTER `description`,
ADD COLUMN IF NOT EXISTS `longitude` DECIMAL(10,7) COMMENT '经度' AFTER `latitude`;

-- 8. 索引优化
CREATE INDEX IF NOT EXISTS `idx_dynamic_store` ON `dynamic`(`store_id`);
CREATE INDEX IF NOT EXISTS `idx_dynamic_status` ON `dynamic`(`status`);
CREATE INDEX IF NOT EXISTS `idx_dynamic_created` ON `dynamic`(`created_at`);
CREATE INDEX IF NOT EXISTS `idx_comment_dynamic` ON `comment`(`dynamic_id`);
CREATE INDEX IF NOT EXISTS `idx_comment_user` ON `comment`(`user_id`);
CREATE INDEX IF NOT EXISTS `idx_comment_parent` ON `comment`(`parent_id`);
CREATE INDEX IF NOT EXISTS `idx_like_dynamic` ON `like_record`(`dynamic_id`);
CREATE INDEX IF NOT EXISTS `idx_like_user` ON `like_record`(`user_id`);
CREATE INDEX IF NOT EXISTS `idx_forward_dynamic` ON `forward`(`dynamic_id`);
CREATE INDEX IF NOT EXISTS `idx_forward_user` ON `forward`(`user_id`);
CREATE INDEX IF NOT EXISTS `idx_consumption_member` ON `consumption`(`member_phone`);
CREATE INDEX IF NOT EXISTS `idx_consumption_type` ON `consumption`(`type`);
CREATE INDEX IF NOT EXISTS `idx_consumption_created` ON `consumption`(`created_at`);

-- 9. 创建动态详情视图（便于查询）
CREATE OR REPLACE VIEW `v_dynamic_detail` AS
SELECT 
  d.*,
  s.name as store_name,
  (SELECT COUNT(*) FROM `like_record` WHERE dynamic_id = d.id) as like_count_actual,
  (SELECT COUNT(*) FROM `comment` WHERE dynamic_id = d.id AND deleted_at IS NULL) as comment_count_actual,
  (SELECT COUNT(*) FROM `forward` WHERE dynamic_id = d.id) as forward_count_actual
FROM `dynamic` d
LEFT JOIN `store` s ON d.store_id = s.id
WHERE d.deleted_at IS NULL;

-- 10. 创建会员消费汇总视图
CREATE OR REPLACE VIEW `v_member_consumption` AS
SELECT 
  m.phone as member_phone,
  m.name as member_name,
  COUNT(*) as total_transactions,
  SUM(CASE WHEN c.type = 'purchase' THEN c.amount ELSE 0 END) as total_purchase,
  SUM(CASE WHEN c.type = 'recharge' THEN c.amount ELSE 0 END) as total_recharge,
  SUM(CASE WHEN c.type = 'consume' THEN c.amount ELSE 0 END) as total_consume,
  SUM(CASE WHEN c.type = 'refund' THEN c.amount ELSE 0 END) as total_refund
FROM `member` m
LEFT JOIN `consumption` c ON m.phone = c.member_phone
GROUP BY m.phone, m.name;

-- ============================================
-- 迁移完成提示
-- ============================================
SELECT 'v1.8 门店动态内容迁移完成！' as message;