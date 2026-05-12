<template>
  <div class="platform-dashboard">
    <div class="header-section">
      <h1 class="page-title">智策总部概览 / God's View</h1>
      <p class="subtitle">全平台实时数据监控中心</p>
    </div>

    <!-- 1. 核心指标卡片 -->
    <el-row :gutter="20" class="stat-cards">
      <el-col :span="6">
        <el-card class="stat-card gmv-card glass">
          <div class="label">全平台累计 GMV</div>
          <div class="value">¥{{ stats.total_gmv?.toLocaleString() || 0 }}</div>
          <el-icon class="card-icon"><Money /></el-icon>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card class="stat-card store-card glass">
          <div class="label">入驻门店总数</div>
          <div class="value">{{ stats.total_stores || 0 }} <span class="unit">家</span></div>
          <el-icon class="card-icon"><Shop /></el-icon>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card class="stat-card member-card glass">
          <div class="label">全量会员规模</div>
          <div class="value">{{ stats.total_members?.toLocaleString() || 0 }} <span class="unit">人</span></div>
          <el-icon class="card-icon"><User /></el-icon>
        </el-card>
      </el-col>
      <el-col :span="6">
        <el-card class="stat-card pending-card glass">
          <div class="label">待处理入驻申请</div>
          <div class="value">{{ stats.pending_apps || 0 }} <span class="unit">份</span></div>
          <el-icon class="card-icon"><Bell /></el-icon>
        </el-card>
      </el-col>
    </el-row>

    <el-row :gutter="20" class="charts-section">
      <!-- 2. 门店营收排行 -->
      <el-col :span="10">
        <el-card class="chart-card glass">
          <template #header><div class="card-header"><span>门店营收 Top 5</span></div></template>
          <div class="ranking-list">
            <div v-for="(item, index) in stats.rankings" :key="index" class="ranking-item">
              <div class="rank-no" :class="'no-'+(index+1)">{{ index + 1 }}</div>
              <div class="store-name">{{ item.name }}</div>
              <div class="store-gmv">¥{{ item.gmv.toLocaleString() }}</div>
            </div>
            <el-empty v-if="!stats.rankings?.length" description="暂无营收数据" />
          </div>
        </el-card>
      </el-col>

      <!-- 3. 全平台 7 天营收趋势 -->
      <el-col :span="14">
        <el-card class="chart-card glass">
          <template #header><div class="card-header"><span>最近 7 天全平台营收趋势</span></div></template>
          <div class="trend-placeholder">
            <!-- 这里通常放置 ECharts，此处模拟可视化进度条 -->
            <div v-for="day in stats.trends" :key="day.date" class="trend-bar-row">
              <span class="date">{{ day.date.slice(5) }}</span>
              <el-progress :percentage="Math.min((day.amount / 5000) * 100, 100)" :stroke-width="12" :show-text="false" />
              <span class="amt">¥{{ day.amount.toLocaleString() }}</span>
            </div>
            <el-empty v-if="!stats.trends?.length" description="暂无趋势数据" />
          </div>
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { Money, Shop, User, Bell } from '@element-plus/icons-vue'
import { getDashboardStats } from '../../api/platform'

const stats = ref({
    total_gmv: 0,
    total_stores: 0,
    total_members: 0,
    pending_apps: 0,
    rankings: [],
    trends: []
})

const loading = ref(false)

const fetchData = async () => {
    loading.value = true
    try {
        const res = await getDashboardStats()
        stats.value = res || stats.value
    } finally {
        loading.value = false
    }
}

onMounted(fetchData)
</script>

<style scoped>
.platform-dashboard { padding: 30px; }
.header-section { margin-bottom: 40px; }
.page-title { font-size: 32px; font-weight: 900; background: linear-gradient(45deg, #333, #ef8d65); -webkit-background-clip: text; -webkit-text-fill-color: transparent; }
.subtitle { color: #999; margin-top: 5px; }

.stat-cards { margin-bottom: 30px; }
.stat-card { border-radius: 24px; border: none; padding: 10px; position: relative; overflow: hidden; }
.stat-card .label { font-size: 14px; color: #666; margin-bottom: 10px; }
.stat-card .value { font-size: 28px; font-weight: 900; color: #333; }
.stat-card .unit { font-size: 14px; color: #999; margin-left: 5px; }
.card-icon { position: absolute; right: -10px; bottom: -10px; font-size: 80px; opacity: 0.05; color: #000; }

.gmv-card { background: linear-gradient(135deg, #fff9f0 0%, #fff 100%); }
.glass { backdrop-filter: blur(10px); box-shadow: 0 10px 40px rgba(0,0,0,0.03); }

.ranking-list { padding: 10px 0; }
.ranking-item { display: flex; align-items: center; padding: 15px 0; border-bottom: 1px solid #f5f5f5; }
.rank-no { width: 24px; height: 24px; border-radius: 6px; background: #eee; text-align: center; line-height: 24px; font-size: 12px; margin-right: 15px; font-weight: bold; }
.no-1 { background: #ef8d65; color: #fff; }
.no-2 { background: #ffba92; color: #fff; }
.no-3 { background: #ffd8c2; color: #fff; }
.store-name { flex: 1; font-weight: bold; }
.store-gmv { font-weight: 900; color: #ef8d65; }

.trend-bar-row { display: flex; align-items: center; gap: 15px; margin-bottom: 15px; }
.trend-bar-row .date { width: 50px; font-size: 12px; color: #999; }
.el-progress { flex: 1; }
.trend-bar-row .amt { width: 80px; text-align: right; font-weight: bold; font-size: 14px; }
</style>
