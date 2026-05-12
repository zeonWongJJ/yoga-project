<template>
  <div class="v6-dashboard-root animate-fade">
    <!-- 1. 顶部操作区 -->
    <header class="v6-header">
      <div class="h-left">
        <h1 class="v6-title">运营概览 </h1>
        <p class="v6-desc">实时监控门店核心经营指标，驱动数字化决策</p>
      </div>
      <div class="h-right">
        <el-radio-group v-model="viewMode" class="v6-view-pills">
          <el-radio-button label="chart"><el-icon class="mr-1"><DataLine /></el-icon> 趋势图表</el-radio-button>
          <el-radio-button label="table"><el-icon class="mr-1"><Memo /></el-icon> 明细报表</el-radio-button>
        </el-radio-group>
        <el-button :icon="Refresh" circle class="ml-4" @click="initAllCharts" />
      </div>
    </header>

    <!-- 2. 核心 KPI 动态卡片 -->
    <section class="v6-kpi-grid">
      <div v-for="kpi in kpis" :key="kpi.label" class="kpi-card glass-card">
        <div class="k-left">
          <span class="label">{{ kpi.label }}</span>
          <div class="value">
            <span class="unit" v-if="kpi.unit">{{ kpi.unit }}</span>
            <span>{{ kpi.value }}</span>
          </div>
          <div class="trend" :class="kpi.trend >= 0 ? 'up' : 'down'">
            <el-icon><component :is="kpi.trend >= 0 ? 'CaretTop' : 'CaretBottom'" /></el-icon>
            {{ Math.abs(kpi.trend) }}% <span>较昨日</span>
          </div>
        </div>
        <div class="k-right">
          <div class="icon-box" :style="{ background: kpi.color }">
            <el-icon><component :is="kpi.icon" /></el-icon>
          </div>
        </div>
      </div>
    </section>

    <!-- 3. 主趋势分析区 -->
    <div class="v6-dynamic-stage mt-8">
      <transition name="v6-mode-fade" mode="out-in">
        <div v-if="viewMode === 'chart'" class="chart-container glass-panel">
          <div class="chart-header">
            <div class="c-title">营收与活跃趋势分析</div>
            <div class="v6-filter-pill">
              <el-icon class="pill-icon"><Calendar /></el-icon>
              <el-date-picker v-model="mainDateRange" type="daterange" size="small" class="v6-clean-picker" unlink-panels />
            </div>
          </div>
          <div class="chart-body" ref="mainChartRef"></div>
        </div>

        <div v-else class="table-container glass-panel">
          <div class="table-header">
            <div class="c-title">每日经营明细账单</div>
            <el-button type="primary" link :icon="Download">导出报表</el-button>
          </div>
          <el-table :data="tableData" style="width: 100%" class="v6-prime-table">
            <el-table-column prop="date" label="日期" width="150" />
            <el-table-column label="营收总额"><template #default="s"><span class="t-price">¥{{ s.row.revenue }}</span></template></el-table-column>
            <el-table-column prop="newMembers" label="新增会员" />
            <el-table-column prop="appointments" label="约课人数" />
            <el-table-column prop="practiceCount" label="练习人次" />
            <el-table-column label="转化率"><template #default="s"><el-progress :percentage="s.row.conversion" color="#EF8D65" /></template></el-table-column>
          </el-table>
        </div>
      </transition>
    </div>

    <!-- 4. 🌟 多维排行四宫格 -->
    <section class="v6-ranking-grid mt-8">
      <!-- A. 约课排行 -->
      <div class="rank-item glass-card">
        <div class="r-head">
          <div class="title">约课排行 <small>教练活跃榜</small></div>
          <div class="r-actions">
            <el-button type="primary" link @click="toggleSubView('coach')">{{ subViews.coach === 'chart' ? '切换详情' : '返回图表' }}</el-button>
          </div>
        </div>
        <div class="r-body">
          <transition name="v6-sub-fade" mode="out-in">
            <div v-if="subViews.coach === 'chart'" class="sub-chart" ref="coachChartRef"></div>
            <el-table v-else :data="coachRankData" size="small" height="260">
              <el-table-column label="排名" type="index" width="60" />
              <el-table-column prop="name" label="教练" />
              <el-table-column prop="count" label="约课次数" />
            </el-table>
          </transition>
        </div>
      </div>

      <!-- B. 卡消耗排行 -->
      <div class="rank-item glass-card">
        <div class="r-head">
          <div class="title">卡消耗排行 <small>资产周转榜</small></div>
          <div class="r-actions">
            <el-button type="primary" link @click="toggleSubView('card')">{{ subViews.card === 'chart' ? '切换详情' : '返回图表' }}</el-button>
          </div>
        </div>
        <div class="r-body">
          <transition name="v6-sub-fade" mode="out-in">
            <div v-if="subViews.card === 'chart'" class="sub-chart" ref="cardChartRef"></div>
            <el-table v-else :data="cardRankData" size="small" height="260">
              <el-table-column prop="type" label="卡项" />
              <el-table-column prop="val" label="消耗次数" />
            </el-table>
          </transition>
        </div>
      </div>

      <!-- C. 热门课程分析 -->
      <div class="rank-item glass-card">
        <div class="r-head">
          <div class="title">热门课程 <small>排课受欢迎度</small></div>
          <div class="r-actions">
            <el-button type="primary" link @click="toggleSubView('course')">{{ subViews.course === 'chart' ? '切换详情' : '返回图表' }}</el-button>
          </div>
        </div>
        <div class="r-body">
          <transition name="v6-sub-fade" mode="out-in">
            <div v-if="subViews.course === 'chart'" class="sub-chart" ref="courseChartRef"></div>
            <el-table v-else :data="courseRankData" size="small" height="260">
              <el-table-column prop="name" label="课程名" />
              <el-table-column prop="ratio" label="占比%" />
            </el-table>
          </transition>
        </div>
      </div>

      <!-- D. 积分活跃排行 -->
      <div class="rank-item glass-card">
        <div class="r-head">
          <div class="title">积分排行 <small>高活跃会员榜</small></div>
          <div class="r-actions">
            <el-button type="primary" link @click="toggleSubView('point')">{{ subViews.point === 'chart' ? '切换详情' : '返回图表' }}</el-button>
          </div>
        </div>
        <div class="r-body">
          <transition name="v6-sub-fade" mode="out-in">
            <div v-if="subViews.point === 'chart'" class="sub-chart" ref="pointChartRef"></div>
            <el-table v-else :data="pointRankData" size="small" height="260">
              <el-table-column label="名次" type="index" />
              <el-table-column prop="nick" label="昵称" />
              <el-table-column prop="points" label="当前积分" />
            </el-table>
          </transition>
        </div>
      </div>
    </section>
  </div>
</template>

<script setup>
import { ref, onMounted, onUnmounted, reactive, watch, nextTick } from 'vue'
import { 
  DataLine, Memo, Refresh, CaretTop, CaretBottom, Money, UserFilled, Calendar, 
  TrendCharts, Download, User, PieChart, Collection
} from '@element-plus/icons-vue'
import * as echarts from 'echarts'

const viewMode = ref('chart')
const mainDateRange = ref([])
const subViews = reactive({ coach: 'chart', card: 'chart', course: 'chart', point: 'chart' })

const kpis = ref([
  { label: '今日营收', value: '12,850', unit: '¥', trend: 12.5, icon: Money, color: 'linear-gradient(135deg, #EF8D65, #FFB08E)' },
  { label: '新增会员', value: '8', unit: '', trend: 5.2, icon: UserFilled, color: 'linear-gradient(135deg, #a29bfe, #c3befd)' },
  { label: '待处理预约', value: '24', unit: '', trend: -2.1, icon: Calendar, color: 'linear-gradient(135deg, #74b9ff, #8ec5ff)' },
  { label: '本月完成人次', value: '356', unit: '', trend: 8.4, icon: Collection, color: 'linear-gradient(135deg, #55efc4, #81f5d6)' }
])

// 模拟排行数据
const coachRankData = [ { name: '代小美', count: 58 }, { name: '美梅', count: 42 }, { name: '刘娜', count: 35 }, { name: '郑永英', count: 28 }, { name: '吴医生', count: 15 } ]
const cardRankData = [ { type: '定制私教卡', val: 32 }, { type: '私教次卡', val: 24 }, { type: '通用季卡', val: 18 }, { type: '体验周卡', val: 12 } ]
const courseRankData = [ { name: '解压舒缓瑜伽', ratio: 35 }, { name: '初级流瑜伽', ratio: 25 }, { name: '塑形普拉提', ratio: 20 }, { name: '定制私教', ratio: 20 } ]
const pointRankData = [ { nick: '代小美', points: 3850 }, { nick: '李雪', points: 2900 }, { nick: '田景芝', points: 2350 }, { nick: '裴静', points: 2100 } ]

const tableData = [
  { date: '2026-04-26', revenue: '3200.00', newMembers: 3, appointments: 12, practiceCount: 28, conversion: 85 },
  { date: '2026-04-25', revenue: '4500.00', newMembers: 5, appointments: 15, practiceCount: 32, conversion: 92 },
  { date: '2026-04-24', revenue: '2800.00', newMembers: 2, appointments: 10, practiceCount: 25, conversion: 78 }
]

// 图表引用
const mainChartRef = ref(null)
const coachChartRef = ref(null)
const cardChartRef = ref(null)
const courseChartRef = ref(null)
const pointChartRef = ref(null)
let chartInstances = []

const initMainChart = () => {
  if (!mainChartRef.value) return
  const inst = echarts.init(mainChartRef.value)
  inst.setOption({
    tooltip: { trigger: 'axis', backgroundColor: 'rgba(255,255,255,0.9)', borderRadius: 12 },
    legend: { bottom: 0 }, grid: { left: '3%', right: '4%', bottom: '15%', containLabel: true },
    xAxis: { type: 'category', boundaryGap: false, data: ['周一', '周二', '周三', '周四', '周五', '周六', '周日'], axisLine: { show: false } },
    yAxis: { type: 'value', splitLine: { lineStyle: { type: 'dashed', color: '#f0f0f0' } } },
    series: [
      { name: '营收趋势', type: 'line', smooth: true, areaStyle: { color: new echarts.graphic.LinearGradient(0, 0, 0, 1, [{ offset: 0, color: 'rgba(239, 141, 101, 0.2)' }, { offset: 1, color: 'rgba(239, 141, 101, 0)' }]) }, itemStyle: { color: '#EF8D65' }, data: [1200, 1320, 1010, 1340, 900, 2300, 2100] },
      { name: '练习人次', type: 'line', smooth: true, itemStyle: { color: '#a29bfe' }, data: [220, 182, 191, 234, 290, 330, 310] }
    ]
  })
  chartInstances.push(inst)
}

const initCoachChart = () => {
  if (!coachChartRef.value) return
  const existing = echarts.getInstanceByDom(coachChartRef.value)
  if (existing) existing.dispose()
  const inst = echarts.init(coachChartRef.value)
  inst.setOption({
    grid: { top: 20, bottom: 40, left: 50 },
    xAxis: { type: 'category', data: coachRankData.map(i=>i.name), axisLine: { show: false } },
    yAxis: { type: 'value', splitLine: { show: false } },
    series: [{ type: 'bar', data: coachRankData.map(i=>i.count), itemStyle: { borderRadius: [8, 8, 0, 0], color: '#EF8D65' }, barWidth: 20 }]
  })
  chartInstances.push(inst)
}

const initCardChart = () => {
  if (!cardChartRef.value) return
  const existing = echarts.getInstanceByDom(cardChartRef.value)
  if (existing) existing.dispose()
  const inst = echarts.init(cardChartRef.value)
  inst.setOption({
    grid: { top: 20, bottom: 40, left: 50 },
    xAxis: { type: 'category', data: cardRankData.map(i=>i.type), axisLine: { show: false }, axisLabel: { interval: 0, fontSize: 10 } },
    yAxis: { type: 'value', splitLine: { show: false } },
    series: [{ type: 'bar', data: cardRankData.map(i=>i.val), itemStyle: { borderRadius: [8, 8, 0, 0], color: '#74b9ff' }, barWidth: 20 }]
  })
  chartInstances.push(inst)
}

const initCourseChart = () => {
  if (!courseChartRef.value) return
  const existing = echarts.getInstanceByDom(courseChartRef.value)
  if (existing) existing.dispose()
  const inst = echarts.init(courseChartRef.value)
  inst.setOption({
    tooltip: { trigger: 'item' },
    series: [{ type: 'pie', radius: ['40%', '70%'], itemStyle: { borderRadius: 6 }, label: { show: false }, data: courseRankData.map(i=>({value: i.ratio, name: i.name})) }]
  })
  chartInstances.push(inst)
}

const initPointChart = () => {
  if (!pointChartRef.value) return
  const existing = echarts.getInstanceByDom(pointChartRef.value)
  if (existing) existing.dispose()
  const inst = echarts.init(pointChartRef.value)
  inst.setOption({
    grid: { top: 20, bottom: 40, left: 50 },
    xAxis: { type: 'category', data: pointRankData.map(i=>i.nick), axisLine: { show: false } },
    yAxis: { type: 'value', splitLine: { show: false } },
    series: [{ type: 'bar', data: pointRankData.map(i=>i.points), itemStyle: { borderRadius: [8, 8, 0, 0], color: '#a29bfe' }, barWidth: 20 }]
  })
  chartInstances.push(inst)
}

const initAllCharts = () => {
  chartInstances.forEach(i => i.dispose())
  chartInstances = []
  nextTick(() => {
    if (viewMode.value === 'chart') initMainChart()
    initCoachChart(); initCardChart(); initCourseChart(); initPointChart();
  })
}

const toggleSubView = (key) => {
  subViews[key] = subViews[key] === 'chart' ? 'table' : 'chart'
  if (subViews[key] === 'chart') {
    // 🌟 核心修复：延迟增加到 400ms 匹配 transition 动画，并使用 nextTick
    nextTick(() => {
      setTimeout(() => {
          if(key==='coach') initCoachChart()
          else if(key==='card') initCardChart()
          else if(key==='course') initCourseChart()
          else if(key==='point') initPointChart()
      }, 400)
    })
  }
}

watch(viewMode, (v) => { if (v==='chart') setTimeout(initMainChart, 450) })

onMounted(() => {
  initAllCharts()
  window.addEventListener('resize', () => chartInstances.forEach(i => i.resize()))
})
</script>

<style scoped>
.v6-dashboard-root { padding: 0 10px; }
.v6-header { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 32px; }
.v6-title { font-size: 28px; font-weight: 900; color: #1a1a1a; margin: 0; }
.v6-desc { font-size: 13px; color: #999; margin-top: 6px; }

.v6-kpi-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 24px; }
.kpi-card { padding: 24px; display: flex; justify-content: space-between; align-items: center; transition: 0.3s; }
.kpi-card:hover { transform: translateY(-5px); }
.k-left .label { font-size: 13px; color: #B5B0AE; font-weight: bold; margin-bottom: 8px; display: block; }
.k-left .value { font-size: 28px; font-weight: 900; color: #332D2B; }
.trend { font-size: 12px; margin-top: 10px; font-weight: bold; }
.trend.up { color: #55efc4; }
.trend.down { color: #ff7675; }
.k-right .icon-box { width: 52px; height: 52px; border-radius: 18px; display: flex; align-items: center; justify-content: center; font-size: 22px; color: #fff; }

.v6-dynamic-stage { min-height: 400px; }
.glass-panel { background: rgba(255,255,255,0.7); backdrop-filter: blur(20px); border-radius: 32px; border: 1px solid #fff; padding: 32px; box-shadow: 0 20px 50px rgba(0,0,0,0.02); }
.chart-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 30px; }
.c-title { font-size: 18px; font-weight: 900; color: #332D2B; }
.chart-body { height: 320px; }

.v6-filter-pill { display: flex; align-items: center; background: #fdfdfd; border: 1.5px solid #F0EEEB; border-radius: 100px; padding: 4px 16px; }
.v6-clean-picker { width: 230px !important; }
.v6-clean-picker :deep(.el-input__wrapper) { background: transparent !important; box-shadow: none !important; }

/* 排行榜网格 */
.v6-ranking-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 24px; }
.rank-item { padding: 24px; min-height: 360px; display: flex; flex-direction: column; }
.r-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px; }
.r-head .title { font-size: 16px; font-weight: 900; color: #332D2B; }
.r-head .title small { font-weight: normal; font-size: 11px; color: #999; margin-left: 8px; }
.r-body { flex: 1; }
.sub-chart { height: 260px; }

.v6-view-pills :deep(.el-radio-button__inner) { border-radius: 100px !important; border: 1.5px solid #F0EEEB !important; margin: 0 4px; padding: 10px 24px; font-weight: 900; }
.v6-view-pills :deep(.el-radio-button__original-radio:checked + .el-radio-button__inner) { background: #EF8D65 !important; border-color: #EF8D65 !important; box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2) !important; }

.v6-sub-fade-enter-active, .v6-sub-fade-leave-active { transition: all 0.3s ease; }
.v6-sub-fade-enter-from { opacity: 0; transform: translateX(10px); }
.v6-sub-fade-leave-to { opacity: 0; transform: translateX(-10px); }

@media (max-width: 768px) {
  .v6-dashboard-root {
    padding: 8px 4px 28px;
  }

  .v6-header {
    align-items: stretch;
    gap: 14px;
  }

  .v6-header .h-right {
    display: flex;
    flex-direction: row;
    align-items: center;
  }

  .v6-view-pills {
    flex: 1;
    overflow-x: auto;
    white-space: nowrap;
  }

  .v6-view-pills :deep(.el-radio-button__inner) {
    padding: 9px 14px;
  }

  .v6-kpi-grid,
  .v6-ranking-grid {
    grid-template-columns: 1fr;
    gap: 14px;
  }

  .kpi-card,
  .rank-item,
  .glass-panel {
    padding: 18px;
  }

  .k-left .value {
    font-size: 24px;
  }

  .chart-header,
  .r-head {
    flex-direction: column;
    align-items: stretch;
    gap: 12px;
  }

  .chart-body {
    height: 260px;
  }

  .sub-chart {
    height: 220px;
  }

  .v6-filter-pill {
    border-radius: 18px;
    padding: 8px 10px;
  }
}
</style>
