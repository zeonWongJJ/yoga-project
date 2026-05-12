/**
 * 智策系统业务常量库 (V6 统一版)
 */

// 1. 预约状态映射
export const BOOKING_STATUS = {
    PENDING: 'pending',
    CHECKED_IN: 'checked_in',
    CANCELLED: 'cancelled',
    WAITING: 'waiting'
};

export const BOOKING_STATUS_TEXT = {
    [BOOKING_STATUS.PENDING]: '待核销',
    [BOOKING_STATUS.CHECKED_IN]: '已签到',
    [BOOKING_STATUS.CANCELLED]: '已取消',
    [BOOKING_STATUS.WAITING]: '等位中'
};

export const BOOKING_STATUS_COLOR = {
    [BOOKING_STATUS.PENDING]: '#EF8D65', // 品牌橙
    [BOOKING_STATUS.CHECKED_IN]: '#67C23A', // 成功绿
    [BOOKING_STATUS.CANCELLED]: '#909399', // 灰
    [BOOKING_STATUS.WAITING]: '#409EFF'   // 蓝
};

// 2. 会员卡类型映射
export const CARD_TYPE = {
    DURATION: 'duration', // 期限卡
    COUNT: 'count',       // 次数卡
    VALUE: 'value'        // 储值卡
};

export const CARD_TYPE_TEXT = {
    [CARD_TYPE.DURATION]: '期限卡',
    [CARD_TYPE.COUNT]: '次数卡',
    [CARD_TYPE.VALUE]: '储值卡'
};

// 3. 财务交易类型
export const CONSUME_TYPE = {
    PURCHASE: 'purchase',
    RECHARGE: 'recharge',
    CONSUME: 'consume',
    REFUND: 'refund'
};

export const CONSUME_TYPE_TEXT = {
    [CONSUME_TYPE.PURCHASE]: '购卡',
    [CONSUME_TYPE.RECHARGE]: '充值',
    [CONSUME_TYPE.CONSUME]: '消费扣除',
    [CONSUME_TYPE.REFUND]: '退费'
};
