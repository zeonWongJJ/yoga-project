const express = require('express');
const router = express.Router();
const db = require('../db');
const response = require('../utils/response');
const { protect, requireAdmin } = require('../middlewares/auth.middleware');

router.use(protect, requireAdmin);

const clampPageSize = (value, fallback = 20, max = 100) => {
  const parsed = Number.parseInt(value, 10);
  if (!Number.isFinite(parsed) || parsed <= 0) return fallback;
  return Math.min(parsed, max);
};

const parsePage = (value) => {
  const parsed = Number.parseInt(value, 10);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : 1;
};

const dateRangeClause = (query, expression, params) => {
  let clause = '';
  if (query.start_date) {
    clause += ` AND ${expression} >= ?`;
    params.push(query.start_date);
  }
  if (query.end_date) {
    clause += ` AND ${expression} <= ?`;
    params.push(query.end_date);
  }
  return clause;
};

const cardAssetPositiveSql = `
  CASE
    WHEN ct.type = 'duration' THEN 1
    WHEN ct.type = 'count' THEN IFNULL(mc.remaining_count, 0) > 0
    WHEN ct.type = 'value' THEN IFNULL(mc.remaining_value, 0) > 0
    ELSE (IFNULL(mc.remaining_count, 0) > 0 OR IFNULL(mc.remaining_value, 0) > 0)
  END
`;

const cardZeroBalanceSql = `
  CASE
    WHEN ct.type = 'count' THEN IFNULL(mc.remaining_count, 0) <= 0
    WHEN ct.type = 'value' THEN IFNULL(mc.remaining_value, 0) <= 0
    ELSE 0
  END
`;

const cardStatusSql = `
  CASE
    WHEN mc.status = 0 THEN 'disabled'
    WHEN mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE() THEN 'expired'
    WHEN ${cardZeroBalanceSql} THEN 'zero_balance'
    WHEN NOT EXISTS (
      SELECT 1 FROM consumption c
      WHERE c.member_card_id = mc.id AND c.type = 'consume'
      LIMIT 1
    ) THEN 'unopened'
    ELSE 'valid'
  END
`;

const cardStatusLabelSql = `
  CASE
    WHEN mc.status = 0 THEN '已停用'
    WHEN mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE() THEN '已过期'
    WHEN ${cardZeroBalanceSql} THEN '余额为0'
    WHEN NOT EXISTS (
      SELECT 1 FROM consumption c
      WHERE c.member_card_id = mc.id AND c.type = 'consume'
      LIMIT 1
    ) THEN '未开卡'
    ELSE '有效'
  END
`;

function buildMemberCardInsights(metrics, riskRows) {
  const total = Number(metrics.total_cards || 0);
  const valid = Number(metrics.valid_cards || 0);
  const unopened = Number(metrics.unopened_cards || 0);
  const expiredWithBalance = Number(metrics.expired_with_balance_cards || 0);
  const zeroBalance = Number(metrics.zero_balance_cards || 0);
  const insights = [];

  if (total > 0) {
    insights.push({
      title: '有效卡占比',
      value: `${Math.round((valid / total) * 100)}%`,
      desc: '当前可正常使用的会员卡占比'
    });
  }
  if (expiredWithBalance > 0) {
    insights.push({
      title: '优先处理',
      value: `${expiredWithBalance} 张`,
      desc: '已过期但仍有余额，建议尽快跟进'
    });
  }
  if (unopened > 0) {
    insights.push({
      title: '待激活卡',
      value: `${unopened} 张`,
      desc: '已发卡但未发生消费/核销'
    });
  }
  if (zeroBalance > 0) {
    insights.push({
      title: '清退关注',
      value: `${zeroBalance} 张`,
      desc: '余额或次数为 0'
    });
  }
  if (riskRows?.[0]) {
    insights.push({
      title: '重点卡项',
      value: riskRows[0].card_name,
      desc: `${riskRows[0].member_name} · ${riskRows[0].risk_label}`
    });
  }

  return insights.slice(0, 4);
}

router.get('/summary', async (req, res) => {
  try {
    const storeId = req.storeId || 1;
    const [rows] = await db.query(`
      SELECT
        COUNT(*) AS total_cards,
        SUM(CASE WHEN mc.status = 1
          AND (mc.expire_date IS NULL OR mc.expire_date >= CURDATE())
          AND ${cardAssetPositiveSql}
        THEN 1 ELSE 0 END) AS valid_cards,
        SUM(CASE WHEN mc.status = 0
          OR (mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE())
          OR NOT (${cardAssetPositiveSql})
        THEN 1 ELSE 0 END) AS invalid_cards,
        SUM(CASE WHEN mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE() THEN 1 ELSE 0 END) AS expired_cards,
        SUM(CASE WHEN ${cardZeroBalanceSql} THEN 1 ELSE 0 END) AS zero_balance_cards,
        SUM(CASE WHEN mc.expire_date IS NOT NULL
          AND mc.expire_date < CURDATE()
          AND (IFNULL(mc.remaining_count, 0) > 0 OR IFNULL(mc.remaining_value, 0) > 0)
        THEN 1 ELSE 0 END) AS expired_with_balance_cards,
        SUM(CASE WHEN NOT EXISTS (
          SELECT 1 FROM consumption c
          WHERE c.member_card_id = mc.id AND c.type = 'consume'
          LIMIT 1
        ) THEN 1 ELSE 0 END) AS unopened_cards
      FROM member_card mc
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      WHERE mc.store_id = ?
    `, [storeId]);

    const [statusRows] = await db.query(`
      SELECT
        ${cardStatusSql} AS status_key,
        ${cardStatusLabelSql} AS status_label,
        COUNT(*) AS value
      FROM member_card mc
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      WHERE mc.store_id = ?
      GROUP BY status_key, status_label
      ORDER BY value DESC
    `, [storeId]);

    const [typeRows] = await db.query(`
      SELECT
        COALESCE(ct.type, 'unknown') AS type_key,
        CASE COALESCE(ct.type, 'unknown')
          WHEN 'count' THEN '次卡'
          WHEN 'value' THEN '储值卡'
          WHEN 'duration' THEN '期限卡'
          ELSE '未知卡种'
        END AS type_label,
        COUNT(*) AS value
      FROM member_card mc
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      WHERE mc.store_id = ?
      GROUP BY type_key, type_label
      ORDER BY value DESC
    `, [storeId]);

    const [riskRows] = await db.query(`
      SELECT
        mc.id,
        mc.member_phone,
        COALESCE(m.name, mc.member_phone, '未知会员') AS member_name,
        COALESCE(ct.name, '未知卡项') AS card_name,
        CASE
          WHEN mc.status = 0 THEN '已停用'
          WHEN mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE() THEN '已过期'
          WHEN ${cardZeroBalanceSql} THEN '余额为0'
          WHEN NOT EXISTS (
            SELECT 1 FROM consumption c
            WHERE c.member_card_id = mc.id AND c.type = 'consume'
            LIMIT 1
          ) THEN '未开卡'
          ELSE '正常'
        END AS risk_label
      FROM member_card mc
      LEFT JOIN member m ON mc.member_phone = m.phone
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      WHERE mc.store_id = ?
        AND (
          mc.status = 0
          OR (mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE())
          OR ${cardZeroBalanceSql}
          OR NOT EXISTS (
            SELECT 1 FROM consumption c
            WHERE c.member_card_id = mc.id AND c.type = 'consume'
            LIMIT 1
          )
        )
      ORDER BY mc.created_at DESC
      LIMIT 5
    `, [storeId]);

    const item = rows[0] || {};
    const data = {
      updated_at: new Date().toISOString(),
      metrics: {
        total_cards: Number(item.total_cards || 0),
        valid_cards: Number(item.valid_cards || 0),
        invalid_cards: Number(item.invalid_cards || 0),
        expired_cards: Number(item.expired_cards || 0),
        zero_balance_cards: Number(item.zero_balance_cards || 0),
        expired_with_balance_cards: Number(item.expired_with_balance_cards || 0),
        unopened_cards: Number(item.unopened_cards || 0),
        leave_cards: 0,
        paused_cards: 0
      },
      status_breakdown: statusRows.map(row => ({
        key: row.status_key,
        label: row.status_label,
        value: Number(row.value || 0)
      })),
      type_breakdown: typeRows.map(row => ({
        key: row.type_key,
        label: row.type_label,
        value: Number(row.value || 0)
      })),
      risk_cards: riskRows,
      insights: buildMemberCardInsights({
        total_cards: item.total_cards,
        valid_cards: item.valid_cards,
        expired_with_balance_cards: item.expired_with_balance_cards,
        unopened_cards: item.unopened_cards,
        zero_balance_cards: item.zero_balance_cards
      }, riskRows),
      notes: {
        unopened_cards: '按发卡后没有消费/核销记录推导',
        leave_cards: '当前系统暂无请假状态字段',
        paused_cards: '当前系统暂无停卡状态字段'
      }
    };

    return response.success(res, data, 'Success', req);
  } catch (err) {
    console.error('Reports summary error:', err);
    return response.error(res, err.message);
  }
});

router.get('/member-cards', async (req, res) => {
  try {
    const storeId = req.storeId || 1;
    const { status, keyword } = req.query;
    const page = parsePage(req.query.page);
    const pageSize = clampPageSize(req.query.pageSize);
    const offset = (page - 1) * pageSize;

    let where = 'WHERE mc.store_id = ?';
    const params = [storeId];

    if (keyword) {
      where += ' AND (m.name LIKE ? OR m.phone LIKE ? OR ct.name LIKE ? OR mc.member_phone LIKE ?)';
      const like = `%${keyword}%`;
      params.push(like, like, like, like);
    }

    if (status === 'valid') {
      where += ` AND mc.status = 1 AND (mc.expire_date IS NULL OR mc.expire_date >= CURDATE()) AND ${cardAssetPositiveSql}`;
    } else if (status === 'invalid') {
      where += ` AND (mc.status = 0 OR (mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE()) OR NOT (${cardAssetPositiveSql}))`;
    } else if (status === 'expired') {
      where += ' AND mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE()';
    } else if (status === 'zero_balance') {
      where += ` AND ${cardZeroBalanceSql}`;
    } else if (status === 'expired_with_balance') {
      where += ' AND mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE() AND (IFNULL(mc.remaining_count, 0) > 0 OR IFNULL(mc.remaining_value, 0) > 0)';
    } else if (status === 'unopened') {
      where += ` AND NOT EXISTS (
        SELECT 1 FROM consumption c
        WHERE c.member_card_id = mc.id AND c.type = 'consume'
        LIMIT 1
      )`;
    }

    const [countRows] = await db.query(`
      SELECT COUNT(*) AS total
      FROM member_card mc
      LEFT JOIN member m ON mc.member_phone = m.phone
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      ${where}
    `, params);

    const [rows] = await db.query(`
      SELECT
        mc.id,
        mc.member_phone,
        mc.remaining_count,
        mc.remaining_value,
        mc.expire_date,
        mc.status,
        mc.created_at,
        m.name AS member_name,
        ct.name AS template_name,
        ct.type AS card_type,
        CASE
          WHEN NOT EXISTS (
            SELECT 1 FROM consumption c
            WHERE c.member_card_id = mc.id AND c.type = 'consume'
            LIMIT 1
          ) THEN 1 ELSE 0
        END AS is_unopened,
        CASE
          WHEN mc.expire_date IS NOT NULL AND mc.expire_date < CURDATE() THEN 'expired'
          WHEN mc.status = 0 THEN 'disabled'
          WHEN ${cardZeroBalanceSql} THEN 'zero_balance'
          WHEN mc.status = 1 AND (mc.expire_date IS NULL OR mc.expire_date >= CURDATE()) AND ${cardAssetPositiveSql} THEN 'valid'
          ELSE 'invalid'
        END AS report_status
      FROM member_card mc
      LEFT JOIN member m ON mc.member_phone = m.phone
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      ${where}
      ORDER BY mc.created_at DESC
      LIMIT ? OFFSET ?
    `, [...params, pageSize, offset]);

    return response.success(res, {
      list: rows,
      pagination: {
        total: Number(countRows[0]?.total || 0),
        page,
        pageSize,
        totalPages: Math.ceil(Number(countRows[0]?.total || 0) / pageSize)
      }
    }, 'Success', req);
  } catch (err) {
    console.error('Reports member cards error:', err);
    return response.error(res, err.message);
  }
});

router.get('/booking-rank', async (req, res) => {
  try {
    const storeId = req.storeId || 1;
    const dimension = ['member', 'course', 'teacher'].includes(req.query.dimension)
      ? req.query.dimension
      : 'member';
    const limit = clampPageSize(req.query.limit, 20, 50);
    const dateExpression = 'DATE(COALESCE(sch.date, b.date, b.created_at))';
    const params = [storeId];
    const rangeSql = dateRangeClause(req.query, dateExpression, params);

    const dimensions = {
      member: {
        id: 'b.member_phone',
        name: 'MAX(COALESCE(m.name, b.member_phone, "未知会员"))',
        sub: 'MAX(b.member_phone)'
      },
      course: {
        id: 'COALESCE(c.id, c2.id, 0)',
        name: 'MAX(COALESCE(c.name, c2.name, "未知课程"))',
        sub: 'COUNT(DISTINCT b.member_phone)'
      },
      teacher: {
        id: 'COALESCE(st.id, st2.id, 0)',
        name: 'MAX(COALESCE(st.name, st2.name, "未知老师"))',
        sub: 'COUNT(DISTINCT b.member_phone)'
      }
    };
    const selected = dimensions[dimension];

    const [rows] = await db.query(`
      SELECT
        ${selected.id} AS id,
        ${selected.name} AS name,
        ${selected.sub} AS subtitle,
        COUNT(*) AS booking_count,
        SUM(CASE WHEN b.status = 'checked_in' THEN 1 ELSE 0 END) AS checked_in_count,
        MAX(b.created_at) AS last_booking_at
      FROM booking b
      LEFT JOIN schedule sch ON b.schedule_id = sch.id
      LEFT JOIN course c ON sch.course_id = c.id
      LEFT JOIN course c2 ON b.course_id = c2.id
      LEFT JOIN staff st ON sch.teacher_id = st.id
      LEFT JOIN staff st2 ON b.teacher_id = st2.id
      LEFT JOIN member m ON b.member_phone = m.phone
      WHERE b.store_id = ?
        AND b.status IN ('pending', 'booked', 'checked_in')
        ${rangeSql}
      GROUP BY id
      ORDER BY booking_count DESC, checked_in_count DESC
      LIMIT ?
    `, [...params, limit]);

    return response.success(res, { dimension, list: rows }, 'Success', req);
  } catch (err) {
    console.error('Reports booking rank error:', err);
    return response.error(res, err.message);
  }
});

router.get('/card-consumption-rank', async (req, res) => {
  try {
    const storeId = req.storeId || 1;
    const dimension = ['member', 'card', 'template'].includes(req.query.dimension)
      ? req.query.dimension
      : 'member';
    const limit = clampPageSize(req.query.limit, 20, 50);
    const params = [storeId];
    const rangeSql = dateRangeClause(req.query, 'DATE(c.created_at)', params);

    const dimensions = {
      member: {
        id: 'c.member_phone',
        name: 'MAX(COALESCE(m.name, c.member_phone, "未知会员"))',
        sub: 'MAX(c.member_phone)'
      },
      card: {
        id: 'mc.id',
        name: 'MAX(CONCAT(COALESCE(ct.name, "未知卡项"), " #", COALESCE(mc.id, 0)))',
        sub: 'MAX(COALESCE(m.name, c.member_phone, "未知会员"))'
      },
      template: {
        id: 'ct.id',
        name: 'MAX(COALESCE(ct.name, "未知卡项"))',
        sub: 'MAX(ct.type)'
      }
    };
    const selected = dimensions[dimension];

    const [rows] = await db.query(`
      SELECT
        ${selected.id} AS id,
        ${selected.name} AS name,
        ${selected.sub} AS subtitle,
        COUNT(*) AS consume_count,
        SUM(ABS(IFNULL(c.amount, 0))) AS consume_amount,
        MAX(c.created_at) AS last_consume_at
      FROM consumption c
      LEFT JOIN member_card mc ON c.member_card_id = mc.id
      LEFT JOIN card_template ct ON mc.template_id = ct.id
      LEFT JOIN member m ON c.member_phone = m.phone
      WHERE c.store_id = ?
        AND c.type = 'consume'
        ${rangeSql}
      GROUP BY id
      ORDER BY consume_count DESC, consume_amount DESC
      LIMIT ?
    `, [...params, limit]);

    return response.success(res, { dimension, list: rows }, 'Success', req);
  } catch (err) {
    console.error('Reports card consumption rank error:', err);
    return response.error(res, err.message);
  }
});

router.get('/sales-analysis', async (req, res) => {
  try {
    const storeId = req.storeId || 1;
    const [operatorRows] = await db.query(`
      SELECT
        COALESCE(NULLIF(TRIM(c.operator), ''), '未分配') AS operator_name,
        COUNT(*) AS purchase_count,
        IFNULL(SUM(c.amount), 0) AS purchase_amount,
        COUNT(DISTINCT c.member_phone) AS buyer_count,
        MAX(c.created_at) AS last_purchase_at
      FROM consumption c
      WHERE c.store_id = ?
        AND c.type = 'purchase'
        AND c.created_at >= DATE_SUB(CURDATE(), INTERVAL 180 DAY)
      GROUP BY operator_name
      ORDER BY purchase_amount DESC, purchase_count DESC
    `, [storeId]);

    const totalPurchaseAmount = operatorRows.reduce((sum, row) => sum + Number(row.purchase_amount || 0), 0);
    const totalPurchaseCount = operatorRows.reduce((sum, row) => sum + Number(row.purchase_count || 0), 0);
    const avgTicket = totalPurchaseCount > 0 ? totalPurchaseAmount / totalPurchaseCount : 0;

    return response.success(res, {
      relation_available: false,
      method: 'purchase_operator',
      note: '当前系统没有单独的会员会籍归属字段，第一版按购卡操作人做成交归因；如要做严格会籍分析，需要补会员归属字段。',
      metrics: {
        total_purchase_amount: Number(totalPurchaseAmount.toFixed(2)),
        total_purchase_count: totalPurchaseCount,
        operator_count: operatorRows.length,
        avg_ticket: Number(avgTicket.toFixed(2))
      },
      operator_rank: operatorRows.map(row => ({
        operator_name: row.operator_name,
        purchase_count: Number(row.purchase_count || 0),
        purchase_amount: Number(row.purchase_amount || 0),
        buyer_count: Number(row.buyer_count || 0),
        last_purchase_at: row.last_purchase_at
      })),
      insights: operatorRows.length ? [
        {
          title: '头部成交人',
          value: operatorRows[0].operator_name,
          desc: `贡献 ¥${Number(operatorRows[0].purchase_amount || 0).toFixed(2)}`
        },
        {
          title: '平均单笔',
          value: `¥${avgTicket.toFixed(2)}`,
          desc: '购卡单均金额'
        }
      ] : []
    }, 'Success', req);
  } catch (err) {
    console.error('Reports sales analysis error:', err);
    return response.error(res, err.message);
  }
});

router.get('/card-change-log', async (req, res) => {
  try {
    const storeId = req.storeId || 1;
    const page = parsePage(req.query.page);
    const pageSize = clampPageSize(req.query.pageSize);
    const offset = (page - 1) * pageSize;
    const params = [storeId];
    const initParams = [storeId];
    const consumptionRangeSql = dateRangeClause(req.query, 'DATE(c.created_at)', params);
    const initRangeSql = dateRangeClause(req.query, 'DATE(mc.created_at)', initParams);

    const [countRows] = await db.query(`
      SELECT SUM(total) AS total FROM (
        SELECT COUNT(*) AS total FROM consumption c WHERE c.store_id = ? ${consumptionRangeSql}
        UNION ALL
        SELECT COUNT(*) AS total FROM member_card mc WHERE mc.store_id = ? ${initRangeSql}
      ) t
    `, [...params, ...initParams]);

    const [rows] = await db.query(`
      SELECT * FROM (
        SELECT
          CONCAT('consumption-', c.id) AS id,
          c.member_card_id,
          c.member_phone,
          COALESCE(m.name, c.member_phone, '未知会员') AS member_name,
          COALESCE(ct.name, '未知卡项') AS card_name,
          c.type AS change_type,
          c.item_name,
          c.amount,
          c.operator,
          c.created_at
        FROM consumption c
        LEFT JOIN member m ON c.member_phone = m.phone
        LEFT JOIN member_card mc ON c.member_card_id = mc.id
        LEFT JOIN card_template ct ON mc.template_id = ct.id
        WHERE c.store_id = ? ${consumptionRangeSql}
        UNION ALL
        SELECT
          CONCAT('init-', mc.id) AS id,
          mc.id AS member_card_id,
          mc.member_phone,
          COALESCE(m.name, mc.member_phone, '未知会员') AS member_name,
          COALESCE(ct.name, '未知卡项') AS card_name,
          'init' AS change_type,
          '开卡/系统同步' AS item_name,
          CASE WHEN ct.type = 'count' THEN mc.remaining_count ELSE mc.remaining_value END AS amount,
          '系统' AS operator,
          mc.created_at
        FROM member_card mc
        LEFT JOIN member m ON mc.member_phone = m.phone
        LEFT JOIN card_template ct ON mc.template_id = ct.id
        WHERE mc.store_id = ? ${initRangeSql}
      ) logs
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?
    `, [...params, ...initParams, pageSize, offset]);

    const total = Number(countRows[0]?.total || 0);
    return response.success(res, {
      list: rows,
      pagination: {
        total,
        page,
        pageSize,
        totalPages: Math.ceil(total / pageSize)
      }
    }, 'Success', req);
  } catch (err) {
    console.error('Reports card change log error:', err);
    return response.error(res, err.message);
  }
});

module.exports = router;
