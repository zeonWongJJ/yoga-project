/**
 * 会员卡资产核心服务 (V6 智策)
 * 专门处理：扣次、扣余额、退费、违约损耗记账
 */
const db = require('../db');

class CardService {
  /**
   * 资产预扣 (预约时执行)
   */
  async deductAsset(connection, { member_phone, member_card_id, fee, itemName }) {
    // 1. 获取最新卡状态 (带行级锁防止并发超扣)
    const [cards] = await connection.query(
      'SELECT * FROM member_card WHERE id = ? AND member_phone = ? AND status = 1 FOR UPDATE',
      [member_card_id, member_phone]
    );

    if (cards.length === 0) throw new Error('会员卡状态异常或已失效');
    const card = cards[0];

    // 2. 根据卡类型执行扣减
    if (card.remaining_count !== null) {
      if (card.remaining_count <= 0) throw new Error('会员卡剩余次数不足');
      await connection.query('UPDATE member_card SET remaining_count = remaining_count - 1 WHERE id = ?', [member_card_id]);
    } else if (card.remaining_value !== null) {
      if (parseFloat(card.remaining_value) < parseFloat(fee)) throw new Error('会员卡余额不足');
      await connection.query('UPDATE member_card SET remaining_value = remaining_value - ? WHERE id = ?', [fee, member_card_id]);
    } else {
      throw new Error('该卡项类型不支持预约扣费');
    }

    // 3. 记录流水
    await connection.query(`
        INSERT INTO consumption (
            store_id, member_phone, member_card_id, 
            amount, type, item_name, payment_method, operator
        ) VALUES (?, ?, ?, ?, 'consume', ?, 'member_card', 'SYSTEM')
    `, [card.store_id, member_phone, member_card_id, fee, itemName]);

    return true;
  }

  /**
   * 资产退还 (符合退费时限时执行)
   */
  async refundAsset(connection, { member_card_id, fee }) {
    const [cards] = await connection.query('SELECT * FROM member_card WHERE id = ?', [member_card_id]);
    if (cards.length === 0) return;
    const card = cards[0];

    if (card.remaining_count !== null) {
      await connection.query('UPDATE member_card SET remaining_count = remaining_count + 1 WHERE id = ?', [member_card_id]);
    } else if (card.remaining_value !== null) {
      await connection.query('UPDATE member_card SET remaining_value = remaining_value + ? WHERE id = ?', [fee, member_card_id]);
    }
  }

  /**
   * 记录违约损耗 (超时取消，资产不退还，转为实收损耗)
   */
  async recordLoss(connection, { member_phone, member_card_id, amount, itemName }) {
    await connection.query(
      'INSERT INTO consumption (member_phone, member_card_id, amount, type, item_name, operator) VALUES (?, ?, ?, ?, ?, ?)',
      [member_phone, member_card_id, -amount, 'consume', `${itemName} (超时取消扣费)`, '系统']
    );
  }
}

module.exports = new CardService();
