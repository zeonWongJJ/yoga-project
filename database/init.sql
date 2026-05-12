-- 太太太之光 瑜伽馆约课系统 数据库初始化
-- MySQL 8.0
-- 创建日期: 2026-04-10

-- 删除已存在的表（按依赖关系倒序）
DROP TABLE IF EXISTS `user`;
DROP TABLE IF EXISTS `booking`;
DROP TABLE IF EXISTS `member_card`;
DROP TABLE IF EXISTS `card_template`;
DROP TABLE IF EXISTS `member`;
DROP TABLE IF EXISTS `schedule`;
DROP TABLE IF EXISTS `course`;
DROP TABLE IF EXISTS `staff`;
DROP TABLE IF EXISTS `store`;

-- ============================================
-- 1. 门店表
-- ============================================
CREATE TABLE `store` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `name` VARCHAR(100) NOT NULL COMMENT '门店名称',
  `address` VARCHAR(200) COMMENT '地址',
  `phone` VARCHAR(20) COMMENT '联系电话',
  `business_hours` VARCHAR(100) COMMENT '营业时间',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-营业 0-停业',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='门店表';

-- ============================================
-- 2. 员工表
-- ============================================
CREATE TABLE `staff` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `name` VARCHAR(50) NOT NULL COMMENT '姓名',
  `phone` VARCHAR(20) COMMENT '手机号',
  `position` ENUM('teacher','receptionist','manager','admin') DEFAULT 'teacher' COMMENT '职位: 老师/前台/店长/管理员',
  `gender` ENUM('male','female') COMMENT '性别',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-在职 0-离职',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='员工表';

-- ============================================
-- 3. 课程表
-- ============================================
CREATE TABLE `course` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `name` VARCHAR(100) NOT NULL COMMENT '课程名称',
  `category` ENUM('group','boutique','private') NOT NULL COMMENT '分类: 团课/精品课/私教',
  `duration` INT DEFAULT 60 COMMENT '时长(分钟)',
  `teacher_id` INT COMMENT '授课老师ID',
  `description` TEXT COMMENT '课程描述',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-启用 0-停用',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`),
  FOREIGN KEY (`teacher_id`) REFERENCES `staff`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课程表';

-- ============================================
-- 4. 排课表（课程表）
-- ============================================
CREATE TABLE `schedule` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `course_id` INT NOT NULL COMMENT '课程ID',
  `teacher_id` INT NOT NULL COMMENT '授课老师ID',
  `date` DATE NOT NULL COMMENT '排课日期',
  `start_time` TIME NOT NULL COMMENT '开始时间',
  `end_time` TIME NOT NULL COMMENT '结束时间',
  `max_capacity` INT DEFAULT 20 COMMENT '最大人数',
  `current_count` INT DEFAULT 0 COMMENT '当前预约人数',
  `classroom` VARCHAR(50) COMMENT '教室',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-正常 0-取消',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`),
  FOREIGN KEY (`course_id`) REFERENCES `course`(`id`),
  FOREIGN KEY (`teacher_id`) REFERENCES `staff`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='排课表';

-- ============================================
-- 5. 会员表
-- ============================================
CREATE TABLE `member` (
  `phone` VARCHAR(20) PRIMARY KEY COMMENT '手机号(主键)',
  `store_id` INT NOT NULL COMMENT '门店ID',
  `name` VARCHAR(50) NOT NULL COMMENT '姓名',
  `gender` ENUM('male','female') COMMENT '性别',
  `birthday` DATE COMMENT '生日',
  `notes` TEXT COMMENT '备注',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='会员表';

-- ============================================
-- 6. 会员卡模板表
-- ============================================
CREATE TABLE `card_template` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `name` VARCHAR(100) NOT NULL COMMENT '卡名称',
  `type` ENUM('duration','count','value') NOT NULL COMMENT '类型: 期限卡/次数卡/储值卡',
  `price` DECIMAL(10,2) COMMENT '价格',
  `validity_days` INT COMMENT '有效期天数(期限卡)',
  `total_count` INT COMMENT '总次数(次数卡)',
  `total_value` DECIMAL(10,2) COMMENT '总金额(储值卡)',
  `bound_courses` JSON COMMENT '绑定课程ID列表',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-启用 0-停用',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='会员卡模板表';

-- ============================================
-- 7. 会员卡表（发放给会员的卡）
-- ============================================
CREATE TABLE `member_card` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `member_phone` VARCHAR(20) NOT NULL COMMENT '会员手机号',
  `template_id` INT NOT NULL COMMENT '模板ID',
  `remaining_count` INT COMMENT '剩余次数',
  `remaining_value` DECIMAL(10,2) COMMENT '剩余金额',
  `expire_date` DATE COMMENT '过期日期',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 1-有效 0-失效',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`),
  FOREIGN KEY (`member_phone`) REFERENCES `member`(`phone`),
  FOREIGN KEY (`template_id`) REFERENCES `card_template`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='会员卡表';

-- ============================================
-- 8. 预约表
-- ============================================
CREATE TABLE `booking` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `store_id` INT NOT NULL COMMENT '门店ID',
  `member_phone` VARCHAR(20) NOT NULL COMMENT '会员手机号',
  `schedule_id` INT NOT NULL COMMENT '排课ID',
  `member_card_id` INT NOT NULL COMMENT '会员卡ID',
  `status` ENUM('booked','cancelled','checked_in') DEFAULT 'booked' COMMENT '状态: 已预约/已取消/已签到',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`),
  FOREIGN KEY (`member_phone`) REFERENCES `member`(`phone`),
  FOREIGN KEY (`schedule_id`) REFERENCES `schedule`(`id`),
  FOREIGN KEY (`member_card_id`) REFERENCES `member_card`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='预约表';

-- ============================================
-- 9. 用户表（微信登录）
-- ============================================
CREATE TABLE `user` (
  `id` INT PRIMARY KEY AUTO_INCREMENT,
  `openid` VARCHAR(100) NOT NULL COMMENT '微信openid',
  `unionid` VARCHAR(100) COMMENT '微信unionid',
  `nickname` VARCHAR(100) COMMENT '昵称',
  `avatar` VARCHAR(255) COMMENT '头像URL',
  `role` ENUM('admin','member') DEFAULT 'member' COMMENT '角色: 管理员/会员',
  `member_phone` VARCHAR(20) COMMENT '关联会员手机号',
  `store_id` INT COMMENT '关联门店ID',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  FOREIGN KEY (`member_phone`) REFERENCES `member`(`phone`),
  FOREIGN KEY (`store_id`) REFERENCES `store`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表(微信登录)';

-- ============================================
-- 索引（提高查询性能）
-- ============================================
CREATE INDEX idx_staff_store ON `staff`(`store_id`);
CREATE INDEX idx_staff_position ON `staff`(`position`);
CREATE INDEX idx_course_store ON `course`(`store_id`);
CREATE INDEX idx_course_category ON `course`(`category`);
CREATE INDEX idx_schedule_store ON `schedule`(`store_id`);
CREATE INDEX idx_schedule_date ON `schedule`(`date`);
CREATE INDEX idx_schedule_course ON `schedule`(`course_id`);
CREATE INDEX idx_member_store ON `member`(`store_id`);
CREATE INDEX idx_card_template_store ON `card_template`(`store_id`);
CREATE INDEX idx_member_card_member ON `member_card`(`member_phone`);
CREATE INDEX idx_booking_schedule ON `booking`(`schedule_id`);
CREATE INDEX idx_booking_member ON `booking`(`member_phone`);
CREATE INDEX idx_user_openid ON `user`(`openid`);
CREATE INDEX idx_user_member ON `user`(`member_phone`);

-- ============================================
-- 初始数据（测试数据）
-- ============================================
-- 插入默认门店
INSERT INTO `store` (`name`, `address`, `phone`, `business_hours`) VALUES
('太太之光瑜伽馆', '上海市浦东新区张江高科技园区', '021-12345678', '08:00-21:00');

-- 插入默认管理员
INSERT INTO `staff` (`store_id`, `name`, `phone`, `position`, `gender`) VALUES
(1, '系统管理员', '13800000000', 'admin', 'female');

-- 插入测试老师
INSERT INTO `staff` (`store_id`, `name`, `phone`, `position`, `gender`) VALUES
(1, '小美老师', '13800000001', 'teacher', 'female'),
(1, '阿强老师', '13800000002', 'teacher', 'male');

-- 插入测试课程
INSERT INTO `course` (`store_id`, `name`, `category`, `duration`, `teacher_id`, `description`) VALUES
(1, '晨间瑜伽', 'group', 60, 1, '适合早起的瑜伽课程，唤醒身体'),
(1, '普拉提精品课', 'boutique', 45, 2, '小班精品普拉提课程'),
(1, '私教定制', 'private', 60, 1, '一对一私教课程');