<template>
  <div class="reports-page">
    <header class="reports-hero">
      <div>
        <button v-if="!isHome" class="back-link" type="button" @click="goHome">
          <el-icon><ArrowLeft /></el-icon>
          统计报表
        </button>
        <h2>{{ pageTitle }}</h2>
        <p>{{ pageSubtitle }}</p>
      </div>
      <el-button class="refresh-btn" :icon="Refresh" :loading="loading" @click="reload">
        刷新
      </el-button>
    </header>

    <template v-if="isHome">
      <section class="report-section member-summary">
        <div class="section-head">
          <div>
            <h3>会员卡分析</h3>
            <p>更新时间：{{ formatDateTime(summary.updated_at) }}</p>
          </div>
          <el-tooltip content="未开卡按无消费/核销记录推导；请假中、停卡中当前暂无独立状态字段。">
            <el-icon class="hint-icon"><InfoFilled /></el-icon>
          </el-tooltip>
        </div>

        <div class="metrics-grid" v-loading="loading">
          <button
            v-for="metric in metricCards"
            :key="metric.key"
            type="button"
            class="metric-tile"
            @click="openMetric(metric)"
          >
            <span class="metric-label">{{ metric.label }}</span>
            <strong>{{ metric.value }}</strong>
            <small v-if="metric.note">{{ metric.note }}</small>
          </button>
        </div>
      </section>

      <section class="report-section">
        <div class="section-head">
          <div>
            <h3>排行与分析</h3>
            <p>不包含充值排行和积分排行</p>
          </div>
        </div>

        <div class="analysis-grid">
          <button
            v-for="entry in analysisEntries"
            :key="entry.path"
            type="button"
            class="analysis-action"
            @click="router.push(entry.path)"
          >
            <span class="action-icon">
              <el-icon><component :is="entry.icon" /></el-icon>
            </span>
            <span>
              <strong>{{ entry.title }}</strong>
              <small>{{ entry.desc }}</small>
            </span>
            <el-icon class="action-arrow"><ArrowRight /></el-icon>
          </button>
        </div>
      </section>

      <section class="preview-grid">
        <div class="report-section preview-panel">
          <div class="section-head compact">
            <div>
              <h3>约课排行</h3>
              <p>近 30 天会员约课次数</p>
            </div>
            <el-button link type="primary" @click="router.push('/reports/booking-rank')">详情</el-button>
          </div>
          <RankList :rows="bookingRankPreview" count-label="约课" empty-text="暂无约课数据" />
        </div>

        <div class="report-section preview-panel">
          <div class="section-head compact">
            <div>
              <h3>耗卡排行</h3>
              <p>近 30 天会员耗卡次数</p>
            </div>
            <el-button link type="primary" @click="router.push('/reports/card-consumption-rank')">详情</el-button>
          </div>
          <RankList :rows="consumeRankPreview" count-label="耗卡" empty-text="暂无耗卡数据" />
        </div>
      </section>
    </template>

    <template v-else>
      <section class="report-section detail-toolbar">
        <div v-if="currentSection === 'member-cards'" class="filters-row">
          <el-select v-model="memberCardFilters.status" placeholder="全部状态" clearable class="filter-control" @change="loadDetail">
            <el-option v-for="item in memberStatusOptions" :key="item.value" :label="item.label" :value="item.value" />
          </el-select>
          <el-input
            v-model="memberCardFilters.keyword"
            placeholder="搜索会员/手机号/卡项"
            clearable
            class="search-control"
            @clear="loadDetail"
            @keyup.enter="loadDetail"
          >
            <template #prefix><el-icon><Search /></el-icon></template>
          </el-input>
        </div>

        <div v-if="currentSection === 'booking-rank'" class="filters-row">
          <el-segmented v-model="bookingFilters.dimension" :options="bookingDimensionOptions" @change="loadDetail" />
          <el-segmented v-model="periodDays" :options="periodOptions" @change="loadDetail" />
        </div>

        <div v-if="currentSection === 'card-consumption-rank'" class="filters-row">
          <el-segmented v-model="consumeFilters.dimension" :options="consumeDimensionOptions" @change="loadDetail" />
          <el-segmented v-model="periodDays" :options="periodOptions" @change="loadDetail" />
        </div>

        <div v-if="currentSection === 'card-change-log'" class="filters-row">
          <el-segmented v-model="periodDays" :options="periodOptions" @change="loadDetail" />
        </div>
      </section>

      <section v-if="currentSection === 'member-cards'" class="report-section">
        <div class="analysis-overview-grid">
          <article v-for="item in memberCardInsights" :key="item.title" class="insight-card">
            <span>{{ item.title }}</span>
            <strong>{{ item.value }}</strong>
            <small>{{ item.desc }}</small>
          </article>
        </div>

        <div class="analysis-panels">
          <div class="analysis-panel">
            <div class="panel-title">卡状态分布</div>
            <div class="bar-list">
              <div v-for="item in summary.status_breakdown" :key="item.key" class="bar-row">
                <div class="bar-head">
                  <span>{{ item.label }}</span>
                  <strong>{{ item.value }} 张</strong>
                </div>
                <div class="bar-track">
                  <i :style="{ width: percentWidth(item.value, summary.metrics?.total_cards) }"></i>
                </div>
              </div>
              <el-empty v-if="!summary.status_breakdown?.length" description="暂无状态分布" />
            </div>
          </div>

          <div class="analysis-panel">
            <div class="panel-title">卡种结构</div>
            <div class="donut-shell">
              <div class="donut-center">
                <strong>{{ summary.metrics?.total_cards || 0 }}</strong>
                <span>总卡数</span>
              </div>
              <div class="legend-list">
                <div v-for="item in summary.type_breakdown" :key="item.key">
                  <span class="legend-dot"></span>
                  <span>{{ item.label }}</span>
                  <strong>{{ item.value }}</strong>
                </div>
              </div>
            </div>
          </div>
        </div>

        <div class="analysis-panel risk-panel">
          <div class="section-head compact">
            <div>
              <h3>风险卡提醒</h3>
              <p>过期、余额为 0、停用或未开卡的会员卡</p>
            </div>
          </div>
          <div class="risk-list">
            <article v-for="card in summary.risk_cards" :key="card.id" class="risk-item">
              <div>
                <strong>{{ card.member_name }}</strong>
                <span>{{ card.member_phone }}</span>
              </div>
              <div>
                <strong>{{ card.card_name }}</strong>
                <el-tag type="warning" round>{{ card.risk_label }}</el-tag>
              </div>
            </article>
            <el-empty v-if="!summary.risk_cards?.length" description="暂无风险卡" />
          </div>
        </div>

        <div class="desktop-table">
          <el-table :data="memberCards" v-loading="loading" class="report-table">
            <el-table-column prop="member_name" label="会员" min-width="140" />
            <el-table-column prop="member_phone" label="手机号" min-width="130" />
            <el-table-column prop="template_name" label="会员卡" min-width="160" />
            <el-table-column label="类型" width="100">
              <template #default="{ row }">{{ cardTypeText(row.card_type) }}</template>
            </el-table-column>
            <el-table-column label="余额" width="140">
              <template #default="{ row }">{{ assetText(row) }}</template>
            </el-table-column>
            <el-table-column label="状态" width="120">
              <template #default="{ row }">
                <el-tag :type="statusTagType(row.report_status)" round>{{ reportStatusText(row.report_status) }}</el-tag>
              </template>
            </el-table-column>
            <el-table-column label="到期日" width="130">
              <template #default="{ row }">{{ formatDate(row.expire_date) || '永久有效' }}</template>
            </el-table-column>
          </el-table>
        </div>
        <div class="mobile-card-list" v-loading="loading">
          <article v-for="card in memberCards" :key="card.id" class="mobile-record">
            <div class="record-main">
              <strong>{{ card.member_name || '未知会员' }}</strong>
              <span>{{ card.member_phone }}</span>
            </div>
            <div class="record-title">{{ card.template_name || '未知卡项' }}</div>
            <div class="record-meta">
              <span>{{ cardTypeText(card.card_type) }}</span>
              <span>{{ assetText(card) }}</span>
              <span>{{ formatDate(card.expire_date) || '永久有效' }}</span>
            </div>
            <el-tag :type="statusTagType(card.report_status)" round>{{ reportStatusText(card.report_status) }}</el-tag>
          </article>
          <el-empty v-if="!loading && memberCards.length === 0" description="暂无会员卡数据" />
        </div>
        <ReportPagination :pagination="memberCardPagination" @change="handleMemberCardPage" />
      </section>

      <section v-if="currentSection === 'booking-rank'" class="report-section">
        <RankList :rows="bookingRankRows" count-label="约课" empty-text="暂无约课排行" />
      </section>

      <section v-if="currentSection === 'card-consumption-rank'" class="report-section">
        <RankList :rows="consumeRankRows" count-label="耗卡" value-key="consume_count" empty-text="暂无耗卡排行" />
      </section>

      <section v-if="currentSection === 'sales-analysis'" class="report-section">
        <el-alert
          v-if="salesAnalysis.note"
          :title="salesAnalysis.note"
          type="warning"
          :closable="false"
          show-icon
          class="analysis-note"
        />
        <div class="analysis-overview-grid" v-loading="loading">
          <article class="insight-card">
            <span>购卡总额</span>
            <strong>¥{{ money(salesAnalysis.metrics?.total_purchase_amount) }}</strong>
            <small>近 180 天购卡成交</small>
          </article>
          <article class="insight-card">
            <span>购卡笔数</span>
            <strong>{{ salesAnalysis.metrics?.total_purchase_count || 0 }}</strong>
            <small>成交订单数量</small>
          </article>
          <article class="insight-card">
            <span>成交人员</span>
            <strong>{{ salesAnalysis.metrics?.operator_count || 0 }}</strong>
            <small>按操作人归因</small>
          </article>
          <article class="insight-card">
            <span>平均单笔</span>
            <strong>¥{{ money(salesAnalysis.metrics?.avg_ticket) }}</strong>
            <small>购卡单均金额</small>
          </article>
        </div>

        <div class="analysis-panels">
          <div class="analysis-panel">
            <div class="panel-title">成交归因排行</div>
            <div class="sales-rank-list">
              <article v-for="row in salesAnalysis.operator_rank" :key="row.operator_name" class="sales-rank-item">
                <div>
                  <strong>{{ row.operator_name }}</strong>
                  <span>{{ row.buyer_count }} 位会员 · {{ row.purchase_count }} 笔</span>
                </div>
                <div>
                  <strong>¥{{ money(row.purchase_amount) }}</strong>
                  <small>{{ formatDate(row.last_purchase_at) }}</small>
                </div>
              </article>
              <el-empty v-if="!salesAnalysis.operator_rank?.length" description="暂无成交归因数据" />
            </div>
          </div>

          <div class="analysis-panel">
            <div class="panel-title">分析结论</div>
            <div class="insight-list">
              <article v-for="item in salesAnalysis.insights" :key="item.title">
                <strong>{{ item.title }}：{{ item.value }}</strong>
                <span>{{ item.desc }}</span>
              </article>
              <article>
                <strong>数据口径说明</strong>
                <span>当前按购卡流水的操作人做成交归因，不等同于真实会员归属。</span>
              </article>
            </div>
          </div>
        </div>
      </section>

      <section v-if="currentSection === 'card-change-log'" class="report-section">
        <div class="desktop-table">
          <el-table :data="changeLogs" v-loading="loading" class="report-table">
            <el-table-column prop="created_at" label="时间" min-width="170">
              <template #default="{ row }">{{ formatDateTime(row.created_at) }}</template>
            </el-table-column>
            <el-table-column prop="member_name" label="会员" min-width="130" />
            <el-table-column prop="card_name" label="卡项" min-width="160" />
            <el-table-column label="类型" width="110">
              <template #default="{ row }">{{ changeTypeText(row.change_type) }}</template>
            </el-table-column>
            <el-table-column prop="item_name" label="内容" min-width="180" />
            <el-table-column label="金额/次数" width="120">
              <template #default="{ row }">{{ row.amount ?? '-' }}</template>
            </el-table-column>
            <el-table-column prop="operator" label="操作人" width="110" />
          </el-table>
        </div>
        <div class="mobile-card-list" v-loading="loading">
          <article v-for="log in changeLogs" :key="log.id" class="mobile-record">
            <div class="record-main">
              <strong>{{ changeTypeText(log.change_type) }}</strong>
              <span>{{ formatDateTime(log.created_at) }}</span>
            </div>
            <div class="record-title">{{ log.item_name || log.card_name }}</div>
            <div class="record-meta">
              <span>{{ log.member_name }}</span>
              <span>{{ log.card_name }}</span>
              <span>{{ log.amount ?? '-' }}</span>
            </div>
          </article>
          <el-empty v-if="!loading && changeLogs.length === 0" description="暂无变更记录" />
        </div>
        <ReportPagination :pagination="changeLogPagination" @change="handleChangeLogPage" />
      </section>
    </template>
  </div>
</template>

<script setup>
import { computed, defineComponent, h, onMounted, reactive, ref, resolveComponent, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import {
  ArrowLeft,
  ArrowRight,
  Calendar,
  Collection,
  Document,
  InfoFilled,
  PieChart,
  Refresh,
  Search,
  Tickets,
  TrendCharts,
  UserFilled
} from '@element-plus/icons-vue'
import {
  getBookingRank,
  getCardChangeLog,
  getCardConsumptionRank,
  getReportMemberCards,
  getReportSummary,
  getSalesAnalysis
} from '../api/reports'

const RankList = defineComponent({
  name: 'RankList',
  props: {
    rows: { type: Array, default: () => [] },
    countLabel: { type: String, default: '次数' },
    valueKey: { type: String, default: 'booking_count' },
    emptyText: { type: String, default: '暂无数据' }
  },
  setup(props) {
    return () => h('div', { class: 'rank-list' }, [
      props.rows.length === 0
        ? h('div', { class: 'rank-empty' }, props.emptyText)
        : props.rows.map((row, index) => h('div', { class: 'rank-row', key: `${row.id}-${index}` }, [
          h('span', { class: ['rank-index', index < 3 ? 'top' : ''] }, index + 1),
          h('span', { class: 'rank-info' }, [
            h('strong', row.name || '未知'),
            h('small', row.subtitle || row.member_phone || '')
          ]),
          h('span', { class: 'rank-count' }, [
            h('strong', row[props.valueKey] ?? row.consume_count ?? row.booking_count ?? 0),
            h('small', props.countLabel)
          ])
        ]))
    ])
  }
})

const ReportPagination = defineComponent({
  name: 'ReportPagination',
  props: {
    pagination: { type: Object, default: () => ({ total: 0, page: 1, pageSize: 20 }) }
  },
  emits: ['change'],
  setup(props, { emit }) {
    return () => props.pagination.total > props.pagination.pageSize
      ? h('div', { class: 'report-pagination' }, [
        h(resolvePagination(), {
          currentPage: props.pagination.page,
          pageSize: props.pagination.pageSize,
          total: props.pagination.total,
          layout: 'prev, pager, next',
          onCurrentChange: (page) => emit('change', page)
        })
      ])
      : null
  }
})

const resolvePagination = () => resolveComponent('el-pagination')

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const summary = ref({ metrics: {}, notes: {}, updated_at: '' })
const bookingRankPreview = ref([])
const consumeRankPreview = ref([])
const bookingRankRows = ref([])
const consumeRankRows = ref([])
const memberCards = ref([])
const changeLogs = ref([])
const salesAnalysis = ref({ list: [], note: '' })
const periodDays = ref(30)

const memberCardPagination = ref({ total: 0, page: 1, pageSize: 20 })
const changeLogPagination = ref({ total: 0, page: 1, pageSize: 20 })

const memberCardFilters = reactive({ status: '', keyword: '' })
const bookingFilters = reactive({ dimension: 'member' })
const consumeFilters = reactive({ dimension: 'member' })

const currentSection = computed(() => route.params.section || '')
const isHome = computed(() => !currentSection.value)

const sectionMeta = {
  'member-cards': { title: '会员卡分析', subtitle: '查看不同状态的会员卡明细与余额情况' },
  'booking-rank': { title: '约课排行', subtitle: '按会员、课程、老师查看约课活跃度' },
  'card-consumption-rank': { title: '耗卡排行', subtitle: '按会员、会员卡、卡项查看核销消耗' },
  'sales-analysis': { title: '按会籍分析', subtitle: '当前系统暂无会员会籍归属，先按未分配归集' },
  'card-change-log': { title: '变更记录', subtitle: '汇总开卡、购卡、耗卡和调整流水' }
}

const pageTitle = computed(() => isHome.value ? '统计报表' : sectionMeta[currentSection.value]?.title || '统计报表')
const pageSubtitle = computed(() => isHome.value
  ? '汇总会员卡、约课、耗卡与会籍相关数据'
  : sectionMeta[currentSection.value]?.subtitle || '查看统计明细')

const metricDefinitions = [
  { key: 'total_cards', label: '总发卡张数', status: '' },
  { key: 'valid_cards', label: '有效卡张数', status: 'valid' },
  { key: 'invalid_cards', label: '无效卡张数', status: 'invalid' },
  { key: 'expired_cards', label: '已过期张数', status: 'expired' },
  { key: 'zero_balance_cards', label: '余额为0张数', status: 'zero_balance' },
  { key: 'expired_with_balance_cards', label: '已过期但有余额', status: 'expired_with_balance' },
  { key: 'unopened_cards', label: '未开卡', status: 'unopened', note: '推导' },
  { key: 'leave_cards', label: '请假中', note: '暂无字段' },
  { key: 'paused_cards', label: '停卡中', note: '暂无字段' }
]

const metricCards = computed(() => metricDefinitions.map(item => ({
  ...item,
  value: Number(summary.value.metrics?.[item.key] || 0)
})))

const memberCardInsights = computed(() => {
  if (summary.value.insights?.length) return summary.value.insights
  const total = Number(summary.value.metrics?.total_cards || 0)
  const valid = Number(summary.value.metrics?.valid_cards || 0)
  return [
    {
      title: '有效卡占比',
      value: total ? `${Math.round((valid / total) * 100)}%` : '0%',
      desc: '当前可正常使用的会员卡占比'
    },
    {
      title: '风险卡数量',
      value: `${Number(summary.value.metrics?.invalid_cards || 0)} 张`,
      desc: '包含无效、过期和余额异常卡'
    }
  ]
})

const analysisEntries = [
  { title: '约课排行', desc: '会员/课程/老师', path: '/reports/booking-rank', icon: Calendar },
  { title: '耗卡排行', desc: '核销消耗统计', path: '/reports/card-consumption-rank', icon: TrendCharts },
  { title: '会员卡分析', desc: '卡状态与余额', path: '/reports/member-cards', icon: Tickets },
  { title: '按会籍分析', desc: '会员归属汇总', path: '/reports/sales-analysis', icon: UserFilled },
  { title: '变更记录', desc: '卡项流水追踪', path: '/reports/card-change-log', icon: Document }
]

const memberStatusOptions = [
  { label: '有效卡', value: 'valid' },
  { label: '无效卡', value: 'invalid' },
  { label: '已过期', value: 'expired' },
  { label: '余额为0', value: 'zero_balance' },
  { label: '过期有余额', value: 'expired_with_balance' },
  { label: '未开卡', value: 'unopened' }
]
const bookingDimensionOptions = [
  { label: '会员', value: 'member' },
  { label: '课程', value: 'course' },
  { label: '老师', value: 'teacher' }
]
const consumeDimensionOptions = [
  { label: '会员', value: 'member' },
  { label: '会员卡', value: 'card' },
  { label: '卡项', value: 'template' }
]
const periodOptions = [
  { label: '7天', value: 7 },
  { label: '30天', value: 30 },
  { label: '90天', value: 90 }
]

const formatDate = (value) => {
  if (!value) return ''
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return String(value).slice(0, 10)
  return date.toISOString().slice(0, 10)
}

const formatDateTime = (value) => {
  if (!value) return '-'
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return String(value)
  return date.toLocaleString('zh-CN', { hour12: false })
}

const money = (value) => Number(value || 0).toFixed(2)
const percentWidth = (value, total) => {
  const base = Number(total || 0)
  if (!base) return '0%'
  return `${Math.min(100, Math.round((Number(value || 0) / base) * 100))}%`
}

const getDateRangeParams = () => {
  const end = new Date()
  const start = new Date()
  start.setDate(end.getDate() - Number(periodDays.value || 30) + 1)
  return {
    start_date: formatDate(start),
    end_date: formatDate(end)
  }
}

const cardTypeText = (type) => ({ count: '次卡', value: '储值卡', duration: '期限卡' }[type] || '会员卡')
const reportStatusText = (status) => ({
  valid: '有效',
  disabled: '已停用',
  expired: '已过期',
  zero_balance: '余额为0',
  invalid: '无效'
}[status] || '未知')
const statusTagType = (status) => ({
  valid: 'success',
  expired: 'warning',
  zero_balance: 'danger',
  disabled: 'info',
  invalid: 'info'
}[status] || 'info')
const assetText = (row) => {
  if (row.card_type === 'count') return `${Number(row.remaining_count || 0)} 次`
  if (row.card_type === 'value') return `¥${money(row.remaining_value)}`
  return '期限权益'
}
const changeTypeText = (type) => ({
  init: '开卡',
  purchase: '购卡',
  consume: '耗卡',
  recharge: '充值',
  refund: '退款'
}[type] || type || '变更')

const loadHome = async () => {
  loading.value = true
  try {
    const range = getDateRangeParams()
    const [summaryRes, bookingRes, consumeRes] = await Promise.allSettled([
      getReportSummary(),
      getBookingRank({ ...range, dimension: 'member', limit: 5 }),
      getCardConsumptionRank({ ...range, dimension: 'member', limit: 5 })
    ])
    summary.value = summaryRes.status === 'fulfilled' ? summaryRes.value : { metrics: {}, notes: {} }
    bookingRankPreview.value = bookingRes.status === 'fulfilled' ? bookingRes.value?.list || [] : []
    consumeRankPreview.value = consumeRes.status === 'fulfilled' ? consumeRes.value?.list || [] : []
  } finally {
    loading.value = false
  }
}

const loadMemberCards = async () => {
  loading.value = true
  try {
    const [summaryRes, listRes] = await Promise.allSettled([
      getReportSummary(),
      getReportMemberCards({
        page: memberCardPagination.value.page,
        pageSize: memberCardPagination.value.pageSize,
        status: memberCardFilters.status,
        keyword: memberCardFilters.keyword
      })
    ])
    if (summaryRes.status === 'fulfilled') summary.value = summaryRes.value || summary.value
    const res = listRes.status === 'fulfilled' ? listRes.value : null
    memberCards.value = res?.list || []
    memberCardPagination.value = res?.pagination || memberCardPagination.value
  } catch (err) {
    memberCards.value = []
  } finally {
    loading.value = false
  }
}

const loadBookingRank = async () => {
  loading.value = true
  try {
    const res = await getBookingRank({ ...getDateRangeParams(), dimension: bookingFilters.dimension, limit: 50 })
    bookingRankRows.value = res?.list || []
  } catch (err) {
    bookingRankRows.value = []
  } finally {
    loading.value = false
  }
}

const loadConsumeRank = async () => {
  loading.value = true
  try {
    const res = await getCardConsumptionRank({ ...getDateRangeParams(), dimension: consumeFilters.dimension, limit: 50 })
    consumeRankRows.value = res?.list || []
  } catch (err) {
    consumeRankRows.value = []
  } finally {
    loading.value = false
  }
}

const loadSalesAnalysis = async () => {
  loading.value = true
  try {
    salesAnalysis.value = await getSalesAnalysis() || { list: [], note: '' }
  } catch (err) {
    salesAnalysis.value = { list: [], note: '按会籍分析暂时无法加载，请稍后重试。' }
  } finally {
    loading.value = false
  }
}

const loadChangeLogs = async () => {
  loading.value = true
  try {
    const res = await getCardChangeLog({
      ...getDateRangeParams(),
      page: changeLogPagination.value.page,
      pageSize: changeLogPagination.value.pageSize
    })
    changeLogs.value = res?.list || []
    changeLogPagination.value = res?.pagination || changeLogPagination.value
  } catch (err) {
    changeLogs.value = []
  } finally {
    loading.value = false
  }
}

const loadDetail = async () => {
  try {
    if (currentSection.value === 'member-cards') return await loadMemberCards()
    if (currentSection.value === 'booking-rank') return await loadBookingRank()
    if (currentSection.value === 'card-consumption-rank') return await loadConsumeRank()
    if (currentSection.value === 'sales-analysis') return await loadSalesAnalysis()
    if (currentSection.value === 'card-change-log') return await loadChangeLogs()
  } catch (err) {
    ElMessage.error('报表数据加载失败，请稍后重试')
  }
  return Promise.resolve()
}

const reload = () => isHome.value ? loadHome() : loadDetail()
const goHome = () => router.push('/reports')
const openMetric = (metric) => {
  if (metric.status !== undefined) {
    memberCardFilters.status = metric.status
    memberCardPagination.value.page = 1
    router.push('/reports/member-cards')
  }
}
const handleMemberCardPage = (page) => {
  memberCardPagination.value.page = page
  loadMemberCards()
}
const handleChangeLogPage = (page) => {
  changeLogPagination.value.page = page
  loadChangeLogs()
}

watch(() => route.params.section, () => {
  if (isHome.value) {
    loadHome()
  } else {
    loadDetail()
  }
})

onMounted(reload)
</script>

<style>
.reports-page {
  min-height: calc(100vh - 48px);
  padding: 38px;
  background: #fcfaf7;
  color: #332d2b;
  overflow-y: auto;
}

.reports-hero {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 18px;
  margin-bottom: 24px;
}

.reports-hero h2 {
  margin: 0;
  font-size: 34px;
  line-height: 1.1;
  font-weight: 900;
}

.reports-hero p {
  margin: 10px 0 0;
  color: #9c938e;
  font-weight: 700;
}

.back-link {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 34px;
  margin-bottom: 10px;
  border: none;
  background: transparent;
  color: #ef8d65;
  font: inherit;
  font-weight: 900;
  cursor: pointer;
}

.refresh-btn {
  border-radius: 14px;
  font-weight: 800;
}

.report-section {
  background: #fff;
  border: 1px solid #f0ece8;
  border-radius: 24px;
  padding: 24px;
  box-shadow: 0 18px 45px rgba(52, 45, 43, 0.04);
  margin-bottom: 18px;
}

.section-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  margin-bottom: 18px;
}

.section-head.compact {
  margin-bottom: 10px;
}

.section-head h3 {
  margin: 0;
  font-size: 20px;
  font-weight: 900;
}

.section-head p {
  margin: 6px 0 0;
  color: #aaa19d;
  font-size: 13px;
  font-weight: 700;
}

.hint-icon {
  color: #ef8d65;
  font-size: 22px;
}

.metrics-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 12px;
}

.metric-tile {
  min-height: 112px;
  border: 1px solid #f1ece8;
  border-radius: 18px;
  background: #fdfbf9;
  text-align: left;
  padding: 16px;
  font: inherit;
  cursor: pointer;
  transition: transform 0.18s ease, border-color 0.18s ease, background 0.18s ease;
}

.metric-tile:hover {
  transform: translateY(-2px);
  border-color: #ef8d65;
  background: #fff7f2;
}

.metric-label,
.metric-tile small {
  display: block;
  color: #9f9691;
  font-size: 13px;
  font-weight: 800;
}

.metric-tile strong {
  display: block;
  margin-top: 12px;
  color: #332d2b;
  font-size: 30px;
  line-height: 1;
  font-weight: 900;
}

.metric-tile small {
  margin-top: 8px;
  color: #ef8d65;
}

.analysis-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 12px;
}

.analysis-action {
  min-height: 88px;
  display: grid;
  grid-template-columns: 44px 1fr 18px;
  align-items: center;
  gap: 12px;
  border: 1px solid #f1ece8;
  border-radius: 18px;
  background: #fff;
  text-align: left;
  padding: 14px;
  font: inherit;
  cursor: pointer;
}

.action-icon {
  width: 44px;
  height: 44px;
  border-radius: 16px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: #ef8d65;
  background: #fff1ea;
  font-size: 22px;
}

.analysis-action strong,
.analysis-action small {
  display: block;
}

.analysis-action strong {
  font-weight: 900;
  color: #332d2b;
}

.analysis-action small {
  margin-top: 4px;
  color: #aaa19d;
  font-weight: 700;
}

.action-arrow {
  color: #c9c0bb;
}

.preview-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 18px;
}

.preview-panel {
  margin-bottom: 0;
}

.rank-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.rank-row {
  min-height: 58px;
  display: grid;
  grid-template-columns: 36px 1fr auto;
  align-items: center;
  gap: 12px;
  padding: 12px;
  border-radius: 16px;
  background: #fdfbf9;
}

.rank-index {
  width: 30px;
  height: 30px;
  border-radius: 11px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: #eee8e4;
  color: #8f8580;
  font-weight: 900;
}

.rank-index.top {
  background: #fff1ea;
  color: #ef8d65;
}

.rank-info strong,
.rank-info small,
.rank-count strong,
.rank-count small {
  display: block;
}

.rank-info strong {
  color: #332d2b;
  font-weight: 900;
}

.rank-info small,
.rank-count small {
  margin-top: 4px;
  color: #aaa19d;
  font-size: 12px;
  font-weight: 700;
}

.rank-count {
  text-align: right;
}

.rank-count strong {
  color: #332d2b;
  font-size: 20px;
  font-weight: 900;
}

.rank-empty {
  padding: 34px 12px;
  text-align: center;
  color: #aaa19d;
  font-weight: 800;
}

.filters-row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 12px;
}

.filter-control {
  width: 180px;
}

.search-control {
  width: 280px;
}

.report-table {
  width: 100%;
}

.report-table :deep(th.el-table__cell) {
  background: #fdfbf9 !important;
  color: #9f9691;
  font-weight: 900;
}

.mobile-card-list {
  display: none;
}

.mobile-record {
  border: 1px solid #f1ece8;
  border-radius: 18px;
  padding: 16px;
  background: #fdfbf9;
}

.record-main {
  display: flex;
  justify-content: space-between;
  gap: 12px;
}

.record-main strong,
.record-title {
  color: #332d2b;
  font-weight: 900;
}

.record-main span,
.record-meta {
  color: #9f9691;
  font-size: 12px;
  font-weight: 700;
}

.record-title {
  margin-top: 8px;
}

.record-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin: 10px 0;
}

.report-pagination {
  display: flex;
  justify-content: flex-end;
  margin-top: 18px;
}

.analysis-note {
  margin-bottom: 16px;
  border-radius: 14px;
}

.analysis-overview-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 16px;
}

.insight-card {
  min-height: 116px;
  border: 1px solid #f1ece8;
  border-radius: 18px;
  padding: 18px;
  background: #fdfbf9;
}

.insight-card span,
.insight-card small {
  display: block;
  color: #9f9691;
  font-size: 13px;
  font-weight: 800;
}

.insight-card strong {
  display: block;
  margin: 12px 0 8px;
  color: #332d2b;
  font-size: 26px;
  line-height: 1.1;
  font-weight: 900;
}

.analysis-panels {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
  gap: 16px;
  margin-bottom: 16px;
}

.analysis-panel {
  border: 1px solid #f1ece8;
  border-radius: 20px;
  background: #fffdfa;
  padding: 18px;
}

.panel-title {
  margin-bottom: 16px;
  color: #332d2b;
  font-size: 16px;
  font-weight: 900;
}

.bar-list {
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.bar-head {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  color: #5c5552;
  font-weight: 900;
}

.bar-track {
  height: 10px;
  overflow: hidden;
  border-radius: 999px;
  background: #f3eee9;
  margin-top: 8px;
}

.bar-track i {
  display: block;
  min-width: 4px;
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, #ef8d65, #ffbd9e);
}

.donut-shell {
  min-height: 166px;
  display: grid;
  grid-template-columns: 160px 1fr;
  align-items: center;
  gap: 18px;
}

.donut-center {
  width: 140px;
  height: 140px;
  border-radius: 50%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  background:
    radial-gradient(circle at center, #fff 0 56%, transparent 57%),
    conic-gradient(#ef8d65 0 44%, #74b9ff 44% 72%, #a29bfe 72% 100%);
}

.donut-center strong {
  color: #332d2b;
  font-size: 28px;
  font-weight: 900;
}

.donut-center span {
  color: #9f9691;
  font-size: 12px;
  font-weight: 800;
}

.legend-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.legend-list div,
.sales-rank-item,
.risk-item,
.insight-list article {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
}

.legend-dot {
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: #ef8d65;
}

.legend-list span,
.legend-list strong {
  font-weight: 900;
}

.risk-panel {
  margin-bottom: 18px;
}

.risk-list,
.sales-rank-list,
.insight-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.risk-item,
.sales-rank-item,
.insight-list article {
  border-radius: 16px;
  background: #fdfbf9;
  padding: 14px;
}

.risk-item div,
.sales-rank-item div,
.insight-list article {
  min-width: 0;
}

.risk-item strong,
.sales-rank-item strong,
.insight-list strong {
  display: block;
  color: #332d2b;
  font-weight: 900;
}

.risk-item span,
.sales-rank-item span,
.sales-rank-item small,
.insight-list span {
  display: block;
  margin-top: 4px;
  color: #9f9691;
  font-size: 12px;
  font-weight: 800;
}

.sales-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px;
}

.sales-item {
  border: 1px solid #f1ece8;
  border-radius: 18px;
  padding: 18px;
  background: #fdfbf9;
}

.sales-item span {
  color: #9f9691;
  font-weight: 800;
}

.sales-item strong {
  display: block;
  margin-top: 8px;
  font-size: 22px;
  color: #332d2b;
}

.sales-stats {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 14px;
}

.sales-stats span {
  border-radius: 999px;
  background: #fff;
  padding: 6px 10px;
  font-size: 12px;
}

@media (max-width: 768px) {
  .reports-page {
    min-height: auto;
    padding: 14px 2px 8px;
    overflow: visible;
  }

  .reports-hero {
    padding: 4px 2px 0;
    align-items: center;
  }

  .reports-hero h2 {
    font-size: 24px;
  }

  .reports-hero p {
    max-width: 230px;
    font-size: 12px;
    line-height: 1.5;
  }

  .refresh-btn {
    min-width: 44px;
    padding: 0 12px;
  }

  .report-section {
    border-radius: 22px;
    padding: 18px;
    margin-bottom: 14px;
  }

  .section-head h3 {
    font-size: 18px;
  }

  .metrics-grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 8px;
  }

  .metric-tile {
    min-height: 96px;
    border-radius: 16px;
    padding: 12px 10px;
  }

  .metric-label,
  .metric-tile small {
    font-size: 11px;
    line-height: 1.35;
  }

  .metric-tile strong {
    font-size: 24px;
  }

  .analysis-grid,
  .preview-grid,
  .sales-grid,
  .analysis-overview-grid,
  .analysis-panels {
    grid-template-columns: 1fr;
  }

  .donut-shell {
    grid-template-columns: 1fr;
    justify-items: center;
  }

  .legend-list {
    width: 100%;
  }

  .analysis-action {
    min-height: 74px;
  }

  .filters-row {
    display: grid;
    grid-template-columns: 1fr;
  }

  .filter-control,
  .search-control {
    width: 100%;
  }

  .desktop-table {
    display: none;
  }

  .mobile-card-list {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .rank-row {
    grid-template-columns: 34px 1fr auto;
    padding: 10px;
  }

  .rank-count strong {
    font-size: 18px;
  }

  .report-pagination {
    justify-content: center;
  }
}
</style>
