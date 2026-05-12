-- 太太太之光 V2.4 管理后台业务闭环升级
USE `taitai_light`;

-- 1. 会员卡增加发布控制
ALTER TABLE `card_template` ADD COLUMN IF NOT EXISTS `is_published` TINYINT DEFAULT 1 COMMENT '是否发布到用户端购卡页: 1-是 0-否';

-- 2. 视频课程增加排序和热门标记
ALTER TABLE `video_course` ADD COLUMN IF NOT EXISTS `sort_order` INT DEFAULT 0 COMMENT '排序权重';
ALTER TABLE `video_course` ADD COLUMN IF NOT EXISTS `is_hot` TINYINT DEFAULT 0 COMMENT '是否推荐到首页';

-- 3. 商品表增加排序
ALTER TABLE `product` ADD COLUMN IF NOT EXISTS `sort_order` INT DEFAULT 0 COMMENT '排序权重';
