/**
 * 预约链路校验层 (V6 智策)
 */
exports.validateCreate = (data) => {
    const { member_phone, schedule_id, member_card_id } = data;
    if (!member_phone || !schedule_id || !member_card_id) {
        throw new Error('缺失核心预约参数 (会员/排课/卡项)');
    }
};

exports.validateCancel = (id) => {
    if (!id || isNaN(id)) {
        throw new Error('预约 ID 格式不正确');
    }
};
