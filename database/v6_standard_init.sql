-- 泰泰轻瑜伽智策系统 V6 官方基线 SQL (工业级)
-- 适用范围：新门店部署、本地开发初始化
-- 最后更新: 2026-04-24

SET FOREIGN_KEY_CHECKS = 0;

-- 1. 会员体系
CREATE TABLE IF NOT EXISTS `member` (
  `phone` varchar(20) PRIMARY KEY COMMENT '手机号(唯一标识)',
  `name` varchar(50) NOT NULL COMMENT '姓名',
  `nickname` varchar(50) DEFAULT NULL COMMENT '昵称',
  `avatar` varchar(255) DEFAULT NULL COMMENT '头像URL',
  `gender` enum('male','female','other') DEFAULT 'female' COMMENT '性别',
  `birthday` date DEFAULT NULL COMMENT '生日',
  `member_type` enum('guest','regular','premium') DEFAULT 'guest' COMMENT '会员等级',
  `has_signed_contract` tinyint(1) DEFAULT '0' COMMENT '是否已签署协议',
  `contract_sign_date` datetime DEFAULT NULL COMMENT '协议签署时间',
  `status` tinyint DEFAULT '1' COMMENT '1-正常 0-冻结',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. 会员资产（卡项）
CREATE TABLE IF NOT EXISTS `member_card` (
  `id` int PRIMARY KEY AUTO_INCREMENT,
  `member_phone` varchar(20) NOT NULL,
  `template_id` int NOT NULL COMMENT '卡模板ID',
  `remaining_count` int DEFAULT NULL COMMENT '剩余次数',
  `remaining_value` decimal(10,2) DEFAULT NULL COMMENT '剩余金额',
  `expire_date` date DEFAULT NULL COMMENT '有效期至',
  `status` tinyint DEFAULT '1' COMMENT '1-正常 0-过期/停用',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  KEY `idx_card_query` (`member_phone`, `status`, `expire_date`),
  CONSTRAINT `fk_card_member` FOREIGN KEY (`member_phone`) REFERENCES `member` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. 预约系统 (V6 冗余加速版)
CREATE TABLE IF NOT EXISTS `booking` (
  `id` int PRIMARY KEY AUTO_INCREMENT,
  `member_phone` varchar(20) NOT NULL,
  `schedule_id` int NOT NULL COMMENT '排课ID',
  `course_id` int DEFAULT NULL COMMENT '冗余课程ID(统计用)',
  `teacher_id` int DEFAULT NULL COMMENT '冗余老师ID(统计用)',
  `date` date DEFAULT NULL COMMENT '预约日期',
  `start_time` time DEFAULT NULL,
  `end_time` time DEFAULT NULL,
  `member_card_id` int NOT NULL COMMENT '使用的卡ID',
  `status` enum('pending','checked_in','cancelled','waiting') DEFAULT 'pending' COMMENT '状态',
  `notes` text COMMENT '备注/取消原因',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  KEY `idx_booking_v6` (`schedule_id`, `member_phone`, `status`),
  KEY `idx_booking_date` (`date`, `status`),
  CONSTRAINT `fk_booking_member` FOREIGN KEY (`member_phone`) REFERENCES `member` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. 财务流水 (智策核心)
CREATE TABLE IF NOT EXISTS `consumption` (
  `id` int PRIMARY KEY AUTO_INCREMENT,
  `member_phone` varchar(20) NOT NULL,
  `member_card_id` int DEFAULT NULL,
  `amount` decimal(10,2) NOT NULL COMMENT '发生金额',
  `type` enum('purchase','consume','recharge','refund') NOT NULL COMMENT '流水类型',
  `item_name` varchar(200) DEFAULT NULL COMMENT '项目名称',
  `operator` varchar(50) DEFAULT '系统' COMMENT '操作人',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  KEY `idx_consume_phone` (`member_phone`),
  KEY `idx_consume_time` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. 排课与课程
-- (此处省略课程与排课表的详细定义，后续脚本会自动合并)

SET FOREIGN_KEY_CHECKS = 1;
