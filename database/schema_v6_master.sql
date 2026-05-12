-- 泰泰轻瑜伽智策系统 V6 Master Schema
-- Generated at: 2026/4/24 15:44:22

CREATE DATABASE IF NOT EXISTS `taitai_light` DEFAULT CHARACTER SET utf8mb4;
USE `taitai_light`;

SET FOREIGN_KEY_CHECKS = 0;

-- Table: banner
CREATE TABLE `banner` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT '门店ID',
  `title` varchar(100) DEFAULT NULL COMMENT '标题',
  `image_url` varchar(255) NOT NULL COMMENT '图片URL',
  `link_type` enum('none','course','schedule','url') DEFAULT 'none' COMMENT '链接类型',
  `link_value` varchar(255) DEFAULT NULL COMMENT '链接值',
  `sort_order` int DEFAULT '0' COMMENT '排序',
  `status` tinyint DEFAULT '1' COMMENT '状态: 1-启用 0-停用',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_banner_store` (`store_id`),
  KEY `idx_banner_status` (`status`),
  CONSTRAINT `banner_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='轮播图表';

-- Table: booking
CREATE TABLE `booking` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int DEFAULT '1',
  `member_phone` varchar(20) NOT NULL COMMENT 'ä¼šå‘˜æ‰‹æœºå·',
  `schedule_id` int DEFAULT NULL COMMENT '排课ID',
  `teacher_id` int DEFAULT NULL COMMENT 'ç§æ•™è€å¸ˆID',
  `course_id` int DEFAULT NULL COMMENT 'ç§æ•™è¯¾ç¨‹ID',
  `date` date DEFAULT NULL COMMENT 'ç§æ•™é¢„çº¦æ—¥æœŸ',
  `start_time` time DEFAULT NULL COMMENT 'ç§æ•™é¢„çº¦å¼€å§‹æ—¶é—´',
  `end_time` time DEFAULT NULL COMMENT 'ç§æ•™é¢„çº¦ç»“æŸæ—¶é—´',
  `member_card_id` int NOT NULL COMMENT 'ä¼šå‘˜å¡ID',
  `status` enum('booked','cancelled','checked_in','waiting') DEFAULT 'booked' COMMENT '状态: 已预约/已取消/已签到/等位中',
  `notes` text COMMENT '预约备注',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `store_id` (`store_id`),
  KEY `member_card_id` (`member_card_id`),
  KEY `idx_booking_schedule` (`schedule_id`),
  KEY `idx_booking_member` (`member_phone`),
  CONSTRAINT `booking_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`),
  CONSTRAINT `booking_ibfk_2` FOREIGN KEY (`member_phone`) REFERENCES `member` (`phone`),
  CONSTRAINT `booking_ibfk_3` FOREIGN KEY (`schedule_id`) REFERENCES `schedule` (`id`),
  CONSTRAINT `booking_ibfk_4` FOREIGN KEY (`member_card_id`) REFERENCES `member_card` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='é¢„çº¦è¡¨';

-- Table: card_template
CREATE TABLE `card_template` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int DEFAULT '1',
  `name` varchar(100) NOT NULL COMMENT 'å¡åç§°',
  `description` text COMMENT '卡项详细介绍(权益说明)',
  `image` varchar(500) DEFAULT NULL COMMENT '卡面背景图',
  `type` enum('duration','count','value') NOT NULL COMMENT 'ç±»åž‹: æœŸé™å¡/æ¬¡æ•°å¡/å‚¨å€¼å¡',
  `bound_courses` json DEFAULT NULL COMMENT '绑定课程ID列表(JSON格式, 为空则通用)',
  `price` decimal(10,2) DEFAULT NULL COMMENT 'ä»·æ ¼',
  `validity_days` int DEFAULT NULL COMMENT 'æœ‰æ•ˆæœŸå¤©æ•°(æœŸé™å¡)',
  `total_count` int DEFAULT NULL COMMENT 'æ€»æ¬¡æ•°(æ¬¡æ•°å¡)',
  `total_value` decimal(10,2) DEFAULT NULL COMMENT 'æ€»é‡‘é¢(å‚¨å€¼å¡)',
  `allowed_courses` json DEFAULT NULL,
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-å¯ç”¨ 0-åœç”¨',
  `is_deleted` tinyint DEFAULT '0',
  `is_published` tinyint DEFAULT '1',
  PRIMARY KEY (`id`),
  KEY `idx_card_template_store` (`store_id`),
  CONSTRAINT `card_template_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ä¼šå‘˜å¡æ¨¡æ¿è¡¨';

-- Table: comment
CREATE TABLE `comment` (
  `id` int NOT NULL AUTO_INCREMENT,
  `dynamic_id` int NOT NULL,
  `user_id` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT 'ä¼šå‘˜æ‰‹æœºå·',
  `parent_id` int DEFAULT '0',
  `reply_to` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL COMMENT 'å›žå¤ä¼šå‘˜æ‰‹æœºå·',
  `content` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `deleted_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_dynamic_parent` (`dynamic_id`,`parent_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Table: consumption
CREATE TABLE `consumption` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `member_phone` varchar(20) NOT NULL COMMENT 'ä¼šå‘˜æ‰‹æœºå·',
  `type` enum('purchase','recharge','consume','refund') NOT NULL COMMENT 'ç±»åž‹: è´­å¡/å……å€¼/æ¶ˆè´¹/é€€æ¬¾',
  `amount` decimal(10,2) NOT NULL COMMENT 'é‡‘é¢',
  `item_name` varchar(200) DEFAULT NULL COMMENT 'æ¶ˆè´¹é¡¹ç›®åç§°',
  `payment_method` enum('wechat','alipay','cash','other') DEFAULT NULL COMMENT 'æ”¯ä»˜æ–¹å¼',
  `member_card_id` int DEFAULT NULL,
  `notes` text COMMENT 'å¤‡æ³¨ä¿¡æ¯',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_consumption_store` (`store_id`),
  KEY `idx_consumption_member` (`member_phone`),
  KEY `idx_consumption_type` (`type`),
  KEY `idx_consumption_created` (`created_at`),
  CONSTRAINT `consumption_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`),
  CONSTRAINT `consumption_ibfk_2` FOREIGN KEY (`member_phone`) REFERENCES `member` (`phone`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='æ¶ˆè´¹è®°å½•è¡¨';

-- Table: course
CREATE TABLE `course` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `category_id` int DEFAULT NULL COMMENT 'è¯¾ç¨‹åˆ†ç±»ID',
  `name` varchar(100) NOT NULL COMMENT 'è¯¾ç¨‹åç§°',
  `category` enum('group','boutique','private') NOT NULL COMMENT 'åˆ†ç±»: å›¢è¯¾/ç²¾å“è¯¾/ç§æ•™',
  `duration` int DEFAULT '60' COMMENT 'æ—¶é•¿(åˆ†é’Ÿ)',
  `base_fee` decimal(10,2) DEFAULT '0.00' COMMENT 'åŸºç¡€è¯¾æ—¶è´¹(å…ƒ)',
  `teacher_id` int DEFAULT NULL COMMENT 'æŽˆè¯¾è€å¸ˆID',
  `description` text COMMENT 'è¯¾ç¨‹æè¿°',
  `allowed_cards` json DEFAULT NULL COMMENT 'å¯é¢„çº¦ä¼šå‘˜å¡æ¨¡æ¿IDåˆ—è¡¨',
  `min_booking_duration` int DEFAULT '30' COMMENT 'æœ€çŸ­é¢„çº¦æ—¶é•¿(åˆ†é’Ÿ)',
  `max_booking_duration` int DEFAULT '120' COMMENT 'æœ€é•¿é¢„çº¦æ—¶é•¿(åˆ†é’Ÿ)',
  `advance_booking_hours` int DEFAULT NULL COMMENT 'æå‰é¢„çº¦æ—¶é—´(å°æ—¶)ï¼ŒNULLä¸é™åˆ¶',
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-å¯ç”¨ 0-åœç”¨',
  `difficulty` tinyint DEFAULT '3' COMMENT '难度系数 1-5',
  `capacity` int DEFAULT '20' COMMENT '容纳人数',
  `max_waiting_list` int DEFAULT '5' COMMENT '最大排队人数',
  `color` varchar(20) DEFAULT '#EF8D65' COMMENT '课程颜色标识',
  `cover_image` varchar(255) DEFAULT NULL COMMENT '课程封面图',
  `auto_check_in` tinyint DEFAULT '0' COMMENT '是否支持自主签到 1开启 0关闭',
  `allow_cancel` tinyint DEFAULT '1' COMMENT '是否支持自主取消 1开启 0关闭',
  `cancel_before_min` int DEFAULT '60' COMMENT '课前多少分钟可取消',
  `min_people` int DEFAULT '2' COMMENT '最少开课人数',
  `auto_cancel` tinyint DEFAULT '1' COMMENT '人数不足是否自动取消 1开启 0关闭',
  PRIMARY KEY (`id`),
  KEY `teacher_id` (`teacher_id`),
  KEY `idx_course_store` (`store_id`),
  KEY `idx_course_category` (`category`),
  KEY `idx_course_category_id` (`category_id`),
  CONSTRAINT `course_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`),
  CONSTRAINT `course_ibfk_2` FOREIGN KEY (`teacher_id`) REFERENCES `staff` (`id`),
  CONSTRAINT `course_ibfk_3` FOREIGN KEY (`category_id`) REFERENCES `course_category` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='è¯¾ç¨‹è¡¨';

-- Table: course_category
CREATE TABLE `course_category` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `name` varchar(50) NOT NULL COMMENT 'åˆ†ç±»åç§°',
  `sort_order` int DEFAULT '0' COMMENT 'æŽ’åº',
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-å¯ç”¨ 0-åœç”¨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_category_store` (`store_id`),
  CONSTRAINT `course_category_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='è¯¾ç¨‹åˆ†ç±»è¡¨';

-- Table: dynamic
CREATE TABLE `dynamic` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `type` tinyint NOT NULL DEFAULT '1' COMMENT 'ç±»åž‹: 1-å›¾æ–‡ 2-è§†é¢‘ 3-è·Ÿç»ƒ',
  `title` varchar(200) NOT NULL COMMENT 'æ ‡é¢˜',
  `content` text NOT NULL COMMENT 'æ­£æ–‡å†…å®¹',
  `images` json DEFAULT NULL COMMENT 'å›¾ç‰‡æ•°ç»„(å›¾æ–‡ç±»åž‹,æœ€å¤š6å¼ )',
  `video_url` varchar(500) DEFAULT NULL COMMENT 'è§†é¢‘URL(è§†é¢‘/è·Ÿç»ƒç±»åž‹)',
  `video_size` bigint DEFAULT NULL COMMENT 'è§†é¢‘æ–‡ä»¶å¤§å°(å­—èŠ‚)',
  `location` varchar(200) DEFAULT NULL COMMENT 'å‘å¸ƒåœ°å€',
  `like_count` int DEFAULT '0' COMMENT 'ç‚¹èµžæ•°',
  `comment_count` int DEFAULT '0' COMMENT 'è¯„è®ºæ•°',
  `forward_count` int DEFAULT '0' COMMENT 'è½¬å‘æ•°',
  `status` tinyint DEFAULT '0' COMMENT 'çŠ¶æ€: 0-è‰ç¨¿ 1-å‘å¸ƒ',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  `deleted_at` datetime DEFAULT NULL COMMENT 'è½¯åˆ é™¤æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_dynamic_store` (`store_id`),
  KEY `idx_dynamic_status` (`status`),
  KEY `idx_dynamic_created` (`created_at`),
  KEY `idx_status_created` (`status`,`created_at`),
  KEY `idx_store_id` (`store_id`),
  CONSTRAINT `dynamic_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='åŠ¨æ€å†…å®¹è¡¨';

-- Table: forward
CREATE TABLE `forward` (
  `id` int NOT NULL AUTO_INCREMENT,
  `dynamic_id` int NOT NULL COMMENT 'åŠ¨æ€ID',
  `user_id` varchar(20) NOT NULL COMMENT 'ä¼šå‘˜æ‰‹æœºå·',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_forward_dynamic` (`dynamic_id`),
  KEY `idx_forward_user` (`user_id`),
  CONSTRAINT `fk_forward_member_phone` FOREIGN KEY (`user_id`) REFERENCES `member` (`phone`),
  CONSTRAINT `forward_ibfk_1` FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='è½¬å‘è®°å½•è¡¨';

-- Table: like_record
CREATE TABLE `like_record` (
  `id` int NOT NULL AUTO_INCREMENT,
  `dynamic_id` int NOT NULL COMMENT 'åŠ¨æ€ID',
  `user_id` varchar(20) NOT NULL COMMENT 'ä¼šå‘˜æ‰‹æœºå·',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dynamic_user` (`dynamic_id`,`user_id`),
  KEY `idx_like_dynamic` (`dynamic_id`),
  KEY `idx_like_user` (`user_id`),
  CONSTRAINT `fk_like_member_phone` FOREIGN KEY (`user_id`) REFERENCES `member` (`phone`),
  CONSTRAINT `like_record_ibfk_1` FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ç‚¹èµžè¡¨';

-- Table: member
CREATE TABLE `member` (
  `phone` varchar(20) NOT NULL COMMENT 'æ‰‹æœºå·(ä¸»é”®)',
  `avatar` varchar(255) DEFAULT NULL,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `name` varchar(50) NOT NULL COMMENT 'å§“å',
  `gender` enum('male','female') DEFAULT NULL COMMENT 'æ€§åˆ«',
  `birthday` date DEFAULT NULL COMMENT 'ç”Ÿæ—¥',
  `notes` text COMMENT 'å¤‡æ³¨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `has_signed_contract` tinyint(1) DEFAULT '0',
  `contract_sign_date` datetime DEFAULT NULL,
  PRIMARY KEY (`phone`),
  KEY `idx_member_store` (`store_id`),
  CONSTRAINT `member_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ä¼šå‘˜è¡¨';

-- Table: member_card
CREATE TABLE `member_card` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `member_phone` varchar(20) NOT NULL COMMENT 'ä¼šå‘˜æ‰‹æœºå·',
  `template_id` int NOT NULL COMMENT 'æ¨¡æ¿ID',
  `remaining_count` int DEFAULT NULL COMMENT 'å‰©ä½™æ¬¡æ•°',
  `remaining_value` decimal(10,2) DEFAULT NULL COMMENT 'å‰©ä½™é‡‘é¢',
  `expire_date` date DEFAULT NULL COMMENT 'è¿‡æœŸæ—¥æœŸ',
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-æœ‰æ•ˆ 0-å¤±æ•ˆ',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `store_id` (`store_id`),
  KEY `template_id` (`template_id`),
  KEY `idx_member_card_member` (`member_phone`),
  CONSTRAINT `member_card_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`),
  CONSTRAINT `member_card_ibfk_2` FOREIGN KEY (`member_phone`) REFERENCES `member` (`phone`),
  CONSTRAINT `member_card_ibfk_3` FOREIGN KEY (`template_id`) REFERENCES `card_template` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ä¼šå‘˜å¡è¡¨';

-- Table: product
CREATE TABLE `product` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL DEFAULT '1' COMMENT '门店ID',
  `name` varchar(200) NOT NULL COMMENT '商品名称',
  `price` decimal(10,2) NOT NULL COMMENT '价格',
  `original_price` decimal(10,2) DEFAULT NULL COMMENT '原价',
  `image` varchar(500) DEFAULT NULL COMMENT '商品主图',
  `images` json DEFAULT NULL COMMENT '详情图片轮播',
  `description` text COMMENT '商品描述',
  `stock` int DEFAULT '99' COMMENT '库存',
  `sales` int DEFAULT '0' COMMENT '销量',
  `category` varchar(50) DEFAULT 'peripheral' COMMENT '分类: 周边/器材/服饰',
  `status` tinyint DEFAULT '1' COMMENT '状态: 1-上架 0-下架',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `store_id` (`store_id`),
  CONSTRAINT `product_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='商城商品表';

-- Table: schedule
CREATE TABLE `schedule` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `course_id` int NOT NULL COMMENT 'è¯¾ç¨‹ID',
  `teacher_id` int NOT NULL COMMENT 'æŽˆè¯¾è€å¸ˆID',
  `date` date NOT NULL COMMENT 'æŽ’è¯¾æ—¥æœŸ',
  `start_time` time NOT NULL COMMENT 'å¼€å§‹æ—¶é—´',
  `end_time` time NOT NULL COMMENT 'ç»“æŸæ—¶é—´',
  `fee` decimal(10,2) DEFAULT '0.00' COMMENT 'æœ¬æ¬¡è¯¾æ—¶è´¹(å…ƒ)',
  `booking_deadline_minutes` int DEFAULT '60' COMMENT 'é¢„çº¦æˆªæ­¢æ—¶é—´(ä¸Šè¯¾å‰å¤šå°‘åˆ†é’Ÿ)',
  `max_capacity` int DEFAULT '20' COMMENT 'æœ€å¤§äººæ•°',
  `current_count` int DEFAULT '0' COMMENT 'å½“å‰é¢„çº¦äººæ•°',
  `classroom` varchar(50) DEFAULT NULL COMMENT 'æ•™å®¤',
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-æ­£å¸¸ 0-å–æ¶ˆ',
  PRIMARY KEY (`id`),
  KEY `teacher_id` (`teacher_id`),
  KEY `idx_schedule_store` (`store_id`),
  KEY `idx_schedule_date` (`date`),
  KEY `idx_schedule_course` (`course_id`),
  CONSTRAINT `schedule_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`),
  CONSTRAINT `schedule_ibfk_2` FOREIGN KEY (`course_id`) REFERENCES `course` (`id`),
  CONSTRAINT `schedule_ibfk_3` FOREIGN KEY (`teacher_id`) REFERENCES `staff` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='æŽ’è¯¾è¡¨';

-- Table: staff
CREATE TABLE `staff` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL COMMENT 'é—¨åº—ID',
  `name` varchar(50) NOT NULL COMMENT 'å§“å',
  `avatar` varchar(255) DEFAULT NULL COMMENT 'å‘˜å·¥å¤´åƒURL',
  `phone` varchar(20) DEFAULT NULL COMMENT 'æ‰‹æœºå·',
  `roles` json DEFAULT NULL COMMENT 'è§’è‰²åˆ—è¡¨: manager/teacher/receptionist/parttime/sales',
  `is_teacher` tinyint(1) DEFAULT '0' COMMENT 'æ˜¯å¦ä¸ºè€å¸ˆè§’è‰²',
  `teacher_types` json DEFAULT NULL COMMENT 'æ•™å­¦ç±»åž‹: group/private',
  `teaching_years` int DEFAULT NULL COMMENT 'æ•™å­¦å¹´é™',
  `expertise` text COMMENT 'æ“…é•¿é¢†åŸŸæè¿°',
  `bio` text COMMENT 'è€å¸ˆç®€ä»‹',
  `gender` enum('male','female') DEFAULT NULL COMMENT 'æ€§åˆ«',
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-åœ¨èŒ 0-ç¦»èŒ',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_staff_store` (`store_id`),
  CONSTRAINT `staff_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='å‘˜å·¥è¡¨';

-- Table: store
CREATE TABLE `store` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(100) NOT NULL COMMENT 'é—¨åº—åç§°',
  `logo_url` varchar(255) DEFAULT NULL,
  `address` varchar(200) DEFAULT NULL COMMENT 'åœ°å€',
  `phone` varchar(20) DEFAULT NULL COMMENT 'è”ç³»ç”µè¯',
  `business_hours` varchar(100) DEFAULT NULL COMMENT 'è¥ä¸šæ—¶é—´',
  `manager_name` varchar(50) DEFAULT NULL COMMENT '负责人姓名',
  `manager_phone` varchar(20) DEFAULT NULL COMMENT '负责人电话',
  `description` text COMMENT '门店描述',
  `latitude` decimal(10,7) DEFAULT NULL COMMENT '纬度',
  `longitude` decimal(10,7) DEFAULT NULL COMMENT '经度',
  `cover_image` varchar(255) DEFAULT NULL COMMENT '门店封面图',
  `status` tinyint DEFAULT '1' COMMENT 'çŠ¶æ€: 1-è¥ä¸š 0-åœä¸š',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='é—¨åº—è¡¨';

-- Table: teacher_day_off
CREATE TABLE `teacher_day_off` (
  `id` int NOT NULL AUTO_INCREMENT,
  `teacher_id` int NOT NULL COMMENT 'è€å¸ˆIDï¼Œå…³è”staffè¡¨',
  `date` date NOT NULL COMMENT 'ä¼‘æ¯æ—¥æœŸ',
  `start_time` time DEFAULT NULL COMMENT 'å¼€å§‹æ—¶é—´ï¼ŒNULLè¡¨ç¤ºå…¨å¤©ä¼‘æ¯',
  `end_time` time DEFAULT NULL COMMENT 'ç»“æŸæ—¶é—´ï¼ŒNULLè¡¨ç¤ºå…¨å¤©ä¼‘æ¯',
  `reason` varchar(100) DEFAULT NULL COMMENT 'ä¼‘æ¯åŽŸå› å¤‡æ³¨',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_teacher_date` (`teacher_id`,`date`),
  CONSTRAINT `teacher_day_off_ibfk_1` FOREIGN KEY (`teacher_id`) REFERENCES `staff` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='è€å¸ˆç‰¹æ®Šä¼‘æ¯æ—¥è¡¨';

-- Table: teacher_rating
CREATE TABLE `teacher_rating` (
  `id` int NOT NULL AUTO_INCREMENT,
  `booking_id` int NOT NULL,
  `teacher_id` int NOT NULL,
  `member_phone` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `score` int DEFAULT '5',
  `tags` json DEFAULT NULL,
  `content` text COLLATE utf8mb4_unicode_ci,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `unique_booking` (`booking_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Table: teacher_weekly_schedule
CREATE TABLE `teacher_weekly_schedule` (
  `id` int NOT NULL AUTO_INCREMENT,
  `teacher_id` int NOT NULL COMMENT 'è€å¸ˆIDï¼Œå…³è”staffè¡¨',
  `day_of_week` tinyint NOT NULL COMMENT 'æ˜ŸæœŸå‡ ï¼š1=å‘¨ä¸€, 2=å‘¨äºŒ, ..., 7=å‘¨æ—¥',
  `start_time` time NOT NULL COMMENT 'å¼€å§‹æ—¶é—´',
  `end_time` time NOT NULL COMMENT 'ç»“æŸæ—¶é—´',
  `type` enum('work','break') DEFAULT 'work' COMMENT 'work=ä¸Šç­æ—¶é—´, break=ä¼‘æ¯æ—¶é—´',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_teacher_day` (`teacher_id`,`day_of_week`),
  KEY `idx_teacher_type` (`teacher_id`,`type`),
  CONSTRAINT `teacher_weekly_schedule_ibfk_1` FOREIGN KEY (`teacher_id`) REFERENCES `staff` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='è€å¸ˆå‘¨ä½œæ¯è¡¨';

-- Table: user
CREATE TABLE `user` (
  `id` int NOT NULL AUTO_INCREMENT,
  `openid` varchar(100) NOT NULL COMMENT 'å¾®ä¿¡openid',
  `unionid` varchar(100) DEFAULT NULL COMMENT 'å¾®ä¿¡unionid',
  `nickname` varchar(100) DEFAULT NULL COMMENT 'æ˜µç§°',
  `avatar` varchar(255) DEFAULT NULL COMMENT 'å¤´åƒURL',
  `role` enum('admin','member') DEFAULT 'member' COMMENT 'è§’è‰²: ç®¡ç†å‘˜/ä¼šå‘˜',
  `member_phone` varchar(20) DEFAULT NULL COMMENT 'å…³è”ä¼šå‘˜æ‰‹æœºå·',
  `store_id` int DEFAULT NULL COMMENT 'å…³è”é—¨åº—ID',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `store_id` (`store_id`),
  KEY `idx_user_openid` (`openid`),
  KEY `idx_user_member` (`member_phone`),
  CONSTRAINT `user_ibfk_1` FOREIGN KEY (`member_phone`) REFERENCES `member` (`phone`),
  CONSTRAINT `user_ibfk_2` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ç”¨æˆ·è¡¨(å¾®ä¿¡ç™»å½•)';

-- Table: video_course
CREATE TABLE `video_course` (
  `id` int NOT NULL AUTO_INCREMENT,
  `store_id` int NOT NULL DEFAULT '1' COMMENT '门店ID',
  `title` varchar(200) NOT NULL COMMENT '标题',
  `cover` varchar(500) DEFAULT NULL COMMENT '封面图',
  `video_url` varchar(500) NOT NULL COMMENT '视频URL',
  `duration` int DEFAULT NULL COMMENT '时长(秒)',
  `difficulty` enum('beginner','intermediate','advanced') DEFAULT 'beginner' COMMENT '难度',
  `category` varchar(50) DEFAULT 'yoga' COMMENT '分类: 瑜伽/普拉提/冥想',
  `view_count` int DEFAULT '0' COMMENT '播放次数',
  `description` text COMMENT '描述',
  `status` tinyint DEFAULT '1' COMMENT '状态: 1-发布 0-隐藏',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `store_id` (`store_id`),
  CONSTRAINT `video_course_ibfk_1` FOREIGN KEY (`store_id`) REFERENCES `store` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='视频课程表';

SET FOREIGN_KEY_CHECKS = 1;
