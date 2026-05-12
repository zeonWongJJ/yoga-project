-- 太太之光 V2.1 数据库架构修正 - 统一用户标识为手机号
-- 解决动态内容系统（评论/点赞/转发）与会员系统的关联问题

USE `taitai_light`;

-- 1. 修正评论表
ALTER TABLE `comment` DROP FOREIGN KEY `comment_ibfk_2`; -- 删除对 user(id) 的外键
ALTER TABLE `comment` DROP FOREIGN KEY `comment_ibfk_4`; -- 删除对 user(id) 的回复外键
ALTER TABLE `comment` MODIFY COLUMN `user_id` VARCHAR(20) NOT NULL COMMENT '会员手机号';
ALTER TABLE `comment` MODIFY COLUMN `reply_to` VARCHAR(20) DEFAULT NULL COMMENT '回复会员手机号';
ALTER TABLE `comment` ADD CONSTRAINT `fk_comment_member` FOREIGN KEY (`user_id`) REFERENCES `member`(`phone`);
ALTER TABLE `comment` ADD CONSTRAINT `fk_comment_reply_member` FOREIGN KEY (`reply_to`) REFERENCES `member`(`phone`);

-- 2. 修正点赞表
-- 如果表名为 `like` (v1.8 sql) 或 `like_record` (routes/likes.js)
-- 我们统一为 `like_record` 避开 SQL 关键字
RENAME TABLE `like` TO `like_record`; 
ALTER TABLE `like_record` DROP FOREIGN KEY `like_ibfk_2`;
ALTER TABLE `like_record` MODIFY COLUMN `user_id` VARCHAR(20) NOT NULL COMMENT '会员手机号';
ALTER TABLE `like_record` ADD CONSTRAINT `fk_like_member` FOREIGN KEY (`user_id`) REFERENCES `member`(`phone`);

-- 3. 修正转发表
ALTER TABLE `forward` DROP FOREIGN KEY `forward_ibfk_2`;
ALTER TABLE `forward` MODIFY COLUMN `user_id` VARCHAR(20) NOT NULL COMMENT '会员手机号';
ALTER TABLE `forward` ADD CONSTRAINT `fk_forward_member` FOREIGN KEY (`user_id`) REFERENCES `member`(`phone`);
