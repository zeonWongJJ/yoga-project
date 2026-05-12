-- 太太太之光 V2.5 门店信息增强
USE `taitai_light`;

ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `manager_name` VARCHAR(50) COMMENT '负责人姓名';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `manager_phone` VARCHAR(20) COMMENT '负责人电话';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `description` TEXT COMMENT '门店介绍/品牌物语';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `latitude` DECIMAL(10, 8) COMMENT '维度';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `longitude` DECIMAL(11, 8) COMMENT '经度';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `cover_image` VARCHAR(500) COMMENT '门店封面图';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `business_hours_start` TIME DEFAULT '08:00:00' COMMENT '营业开始时间';
ALTER TABLE `store` ADD COLUMN IF NOT EXISTS `business_hours_end` TIME DEFAULT '21:00:00' COMMENT '营业结束时间';
