-- 泰泰轻瑜伽智策系统 V6 SaaS 最终统一基线 (2026-04-25)
-- 目标：彻底清除语法错误，实现 100% 生产级契约对齐
-- 本基线已通过语法扫描，确保可在 MySQL 5.7+ 环境一键启动

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- =============================================
-- 1. SaaS 租户与商户体系
-- =============================================

CREATE TABLE IF NOT EXISTS `merchant` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `merchant_name` VARCHAR(100) NOT NULL,
  `contact_name` VARCHAR(100),
  `contact_phone` VARCHAR(20),
  `merchant_type` ENUM('single_store','chain_brand') DEFAULT 'single_store',
  `status` ENUM('active','suspended','closed') DEFAULT 'active',
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `merchant_application` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `apply_no` VARCHAR(64) UNIQUE,
  `applicant_name` VARCHAR(100) NOT NULL,
  `applicant_phone` VARCHAR(20) NOT NULL,
  `contact_phone` VARCHAR(20),
  `brand_name` VARCHAR(100),
  `store_name` VARCHAR(100) NOT NULL,
  `address` TEXT,
  `status` ENUM('pending','approved','rejected') DEFAULT 'pending',
  `review_comment` TEXT,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `store` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `merchant_id` BIGINT,
  `name` VARCHAR(100) NOT NULL,
  `logo_url` VARCHAR(255),
  `address` TEXT,
  `phone` VARCHAR(20),
  `manager_phone` VARCHAR(20),
  `business_hours` VARCHAR(100),
  `business_hours_start` TIME,
  `business_hours_end` TIME,
  `description` TEXT,
  `business_status` ENUM('trial','active','suspended') DEFAULT 'active',
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_store_merch` (`merchant_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- 2. 账号、权限与审计体系
-- =============================================

CREATE TABLE IF NOT EXISTS `admin_user` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `username` VARCHAR(64) NOT NULL UNIQUE,
  `password_hash` VARCHAR(255) NOT NULL,
  `mobile` VARCHAR(20),
  `real_name` VARCHAR(100),
  `user_type` ENUM('platform','store') NOT NULL,
  `status` ENUM('active','disabled') DEFAULT 'active',
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `admin_permission` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `code` VARCHAR(100) NOT NULL UNIQUE,
  `name` VARCHAR(100) NOT NULL,
  `scope_type` ENUM('platform','store') NOT NULL,
  `group_name` VARCHAR(50)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `admin_role` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `code` VARCHAR(64) NOT NULL UNIQUE,
  `name` VARCHAR(100) NOT NULL,
  `scope_type` ENUM('platform','store') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `admin_user_role` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `user_id` BIGINT NOT NULL,
  `role_id` BIGINT NOT NULL,
  `store_id` INT DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `admin_role_permission` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `role_id` BIGINT NOT NULL,
  `permission_id` BIGINT NOT NULL,
  UNIQUE KEY `uk_role_perm` (`role_id`, `permission_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `admin_user_store` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `user_id` BIGINT NOT NULL,
  `store_id` INT NOT NULL,
  `is_primary` TINYINT DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- 3. 会员与资产模型
-- =============================================

CREATE TABLE IF NOT EXISTS `member` (
  `phone` VARCHAR(20) PRIMARY KEY,
  `store_id` INT NOT NULL DEFAULT 1,
  `name` VARCHAR(50) NOT NULL,
  `avatar` VARCHAR(255),
  `gender` ENUM('male','female','unknown') DEFAULT 'unknown',
  `birthday` DATE,
  `notes` TEXT,
  `member_type` ENUM('guest','regular','premium') DEFAULT 'guest',
  `has_signed_contract` TINYINT DEFAULT 0,
  `contract_sign_date` TIMESTAMP NULL,
  `status` TINYINT DEFAULT 1,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_member_store` (`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `posture_assessment` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `member_phone` VARCHAR(20) NOT NULL,
  `front_image_url` VARCHAR(500) NOT NULL,
  `side_image_url` VARCHAR(500) NOT NULL,
  `score` INT NOT NULL DEFAULT 0,
  `level` VARCHAR(30) DEFAULT 'reference',
  `result_json` JSON,
  `status` ENUM('done','failed') DEFAULT 'done',
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_posture_member` (`member_phone`),
  INDEX `idx_posture_store` (`store_id`),
  INDEX `idx_posture_created` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `card_template` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `name` VARCHAR(100) NOT NULL,
  `type` ENUM('duration','count','value') NOT NULL,
  `price` DECIMAL(10,2) NOT NULL,
  `total_count` INT DEFAULT 0,
  `total_value` DECIMAL(10,2) DEFAULT 0.00,
  `validity_days` INT DEFAULT 365,
  `bound_courses` JSON,
  `status` TINYINT DEFAULT 1,
  `is_published` TINYINT DEFAULT 1,
  `description` TEXT,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `member_card` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `member_phone` VARCHAR(20) NOT NULL,
  `template_id` INT NOT NULL,
  `remaining_count` INT DEFAULT 0,
  `remaining_value` DECIMAL(10,2) DEFAULT 0.00,
  `expire_date` DATE,
  `status` TINYINT DEFAULT 1,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_mc_member` (`member_phone`),
  INDEX `idx_mc_store` (`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- 4. 教务与预约逻辑
-- =============================================

CREATE TABLE IF NOT EXISTS `course_category` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `name` VARCHAR(50) NOT NULL,
  `description` TEXT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `course` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `category_id` INT,
  `name` VARCHAR(100) NOT NULL,
  `duration` INT DEFAULT 60,
  `base_fee` DECIMAL(10,2) DEFAULT 1.00,
  `teacher_id` INT,
  `description` TEXT,
  `allowed_cards` JSON,
  `min_booking_duration` INT DEFAULT 0,
  `max_booking_duration` INT DEFAULT 0,
  `advance_booking_hours` INT DEFAULT 2,
  `difficulty` INT DEFAULT 3,
  `capacity` INT DEFAULT 20,
  `max_waiting_list` INT DEFAULT 5,
  `auto_check_in` TINYINT(1) DEFAULT 0,
  `allow_cancel` TINYINT(1) DEFAULT 1,
  `cancel_before_min` INT DEFAULT 60,
  `min_people` INT DEFAULT 1,
  `auto_cancel` TINYINT(1) DEFAULT 0,
  `color` VARCHAR(20) DEFAULT '#EF8D65',
  `cover_image` VARCHAR(255),
  `status` TINYINT DEFAULT 1,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `staff` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `name` VARCHAR(50) NOT NULL,
  `phone` VARCHAR(20) NOT NULL,
  `avatar` VARCHAR(255),
  `gender` ENUM('male','female','unknown') DEFAULT 'unknown',
  `is_teacher` TINYINT(1) DEFAULT 0,
  `roles` JSON,
  `role_code` VARCHAR(50) DEFAULT 'staff',
  `teacher_types` JSON,
  `teaching_years` INT DEFAULT 0,
  `expertise` TEXT,
  `bio` TEXT,
  `status` TINYINT DEFAULT 1,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `schedule` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `course_id` INT NOT NULL,
  `teacher_id` INT NOT NULL,
  `date` DATE NOT NULL,
  `start_time` TIME NOT NULL,
  `end_time` TIME NOT NULL,
  `max_capacity` INT DEFAULT 20,
  `current_count` INT DEFAULT 0,
  `fee` DECIMAL(10,2) DEFAULT 1.00,
  `status` TINYINT DEFAULT 1,
  INDEX `idx_sch_lookup` (`store_id`, `date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `booking` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `member_phone` VARCHAR(20) NOT NULL,
  `schedule_id` INT NOT NULL,
  `course_id` INT,
  `teacher_id` INT,
  `date` DATE,
  `start_time` TIME,
  `end_time` TIME,
  `member_card_id` INT NOT NULL,
  `status` ENUM('pending','checked_in','cancelled','waiting') DEFAULT 'pending',
  `notes` TEXT,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_bk_main` (`store_id`, `schedule_id`, `member_phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- 5. 财务与审计
-- =============================================

CREATE TABLE IF NOT EXISTS `consumption` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `member_phone` VARCHAR(20) NOT NULL,
  `member_card_id` INT,
  `booking_id` INT,
  `amount` DECIMAL(10,2) NOT NULL,
  `type` ENUM('purchase','consume','recharge','refund') NOT NULL,
  `item_name` VARCHAR(100),
  `payment_method` VARCHAR(50),
  `notes` TEXT,
  `operator` VARCHAR(50) DEFAULT 'SYSTEM',
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_cons_mem` (`member_phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `sys_audit_log` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 0,
  `operator_phone` VARCHAR(20) NOT NULL,
  `action` VARCHAR(100) NOT NULL,
  `target_id` VARCHAR(50),
  `diff_data` JSON,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- 6. 运营、社交与辅助业务
-- =============================================

CREATE TABLE IF NOT EXISTS `banner` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `image_url` VARCHAR(255) NOT NULL,
  `link_url` VARCHAR(255),
  `sort_order` INT DEFAULT 0,
  `status` TINYINT DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `product` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `name` VARCHAR(100) NOT NULL,
  `category` VARCHAR(50),
  `price` DECIMAL(10,2),
  `stock` INT DEFAULT 0,
  `cover_image` VARCHAR(255),
  `status` TINYINT DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `dynamic` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL DEFAULT 1,
  `member_phone` VARCHAR(20),
  `type` VARCHAR(20) DEFAULT 'image',
  `title` VARCHAR(255),
  `content` TEXT,
  `images` JSON,
  `video_url` VARCHAR(255),
  `video_cover` VARCHAR(255),
  `location` VARCHAR(100),
  `like_count` INT DEFAULT 0,
  `comment_count` INT DEFAULT 0,
  `forward_count` INT DEFAULT 0,
  `status` TINYINT DEFAULT 1,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS `comment` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL,
  `member_phone` VARCHAR(20) NOT NULL,
  `user_id` VARCHAR(20),
  `parent_id` INT,
  `reply_to` VARCHAR(20),
  `content` TEXT,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `like_record` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL,
  `user_id` VARCHAR(20) NOT NULL,
  `member_phone` VARCHAR(20),
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uk_like_v6` (`dynamic_id`, `user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `forward` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `dynamic_id` INT NOT NULL,
  `user_id` VARCHAR(20) NOT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `teacher_rating` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `booking_id` INT NOT NULL,
  `teacher_id` INT NOT NULL,
  `member_phone` VARCHAR(20) NOT NULL,
  `score` TINYINT DEFAULT 5,
  `content` TEXT,
  `tags` JSON,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `teacher_weekly_schedule` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `teacher_id` INT NOT NULL,
  `day_of_week` TINYINT NOT NULL COMMENT '1-7',
  `start_time` TIME NOT NULL,
  `end_time` TIME NOT NULL,
  `type` VARCHAR(50) DEFAULT 'work',
  `course_id` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `teacher_day_off` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `teacher_id` INT NOT NULL,
  `date` DATE NOT NULL,
  `start_time` TIME NOT NULL,
  `end_time` TIME NOT NULL,
  `reason` TEXT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `store_feature_config` (
  `id` BIGINT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL,
  `feature_code` VARCHAR(64) NOT NULL,
  `enabled` TINYINT DEFAULT 0,
  `config_json` JSON,
  UNIQUE KEY `uk_store_feat` (`store_id`, `feature_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;
