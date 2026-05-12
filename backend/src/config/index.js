/**
 * 应用配置
 */

module.exports = {
  // 服务器配置
  server: {
    port: process.env.PORT || 3000,
    host: process.env.HOST || 'localhost'
  },
  
  // 预约配置
  booking: {
    // 默认预约截止时间（开课前多少分钟）
    defaultDeadlineMinutes: 30,
    // 最大可预约天数
    maxAdvanceDays: 30,
    // 取消预约时限（开课前多少分钟）
    cancelDeadlineMinutes: 60
  },
  
  // 错误码定义
  errorCodes: {
    COURSE_STARTED: 'COURSE_STARTED',           // 课程已开始
    BOOKING_DEADLINE_PASSED: 'BOOKING_DEADLINE_PASSED',  // 已过预约截止时间
    CARD_INSUFFICIENT: 'CARD_INSUFFICIENT',     // 会员卡余额不足
    ALREADY_BOOKED: 'ALREADY_BOOKED',           // 已预约该课程
    STORE_CLOSED: 'STORE_CLOSED',               // 门店未营业
    COURSE_CANCELLED: 'COURSE_CANCELLED',       // 课程已取消
    COURSE_STOPPED: 'COURSE_STOPPED',           // 课程已停课
    CARD_EXPIRED: 'CARD_EXPIRED',               // 会员卡已过期
    CARD_NOT_ACTIVE: 'CARD_NOT_ACTIVE',         // 会员卡未激活
    SCHEDULE_FULL: 'SCHEDULE_FULL'              // 课程已满
  }
};