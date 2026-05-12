<template>
  <div class="v6-page-container">
    <!-- 顶部看板 -->
    <div class="v6-header-actions">
      <div class="title-group">
        <h2 class="v6-page-title">持有会员卡管理</h2>
        <p class="v6-page-subtitle">查看并管理全店会员持有的会员卡及其可用余额</p>
      </div>
      <div class="header-right">
        <div class="v6-filter-group">
          <el-select v-model="filterStatus" placeholder="所有状态" clearable class="v6-status-select">
            <el-option label="使用中" value="normal" />
            <el-option label="即将到期" value="expiring" />
            <el-option label="已过期" value="expired" />
          </el-select>
          <el-input 
            v-model="keyword" 
            placeholder="搜索会员姓名/手机号/卡名称" 
            class="v6-search-input"
            clearable
            @clear="fetchData"
            @keyup.enter="fetchData"
          >
            <template #prefix><el-icon><Search /></el-icon></template>
          </el-input>
          <el-button class="v6-refresh-btn" @click="fetchData" :loading="loading">
            <el-icon><Refresh /></el-icon> 刷新
          </el-button>
        </div>
      </div>
    </div>

    <!-- 核心列表：沉浸式表格 -->
    <div class="v6-table-stage glass-island">
      <el-table 
        :data="filteredList" 
        v-loading="loading" 
        style="width: 100%"
        class="v6-premium-table"
        :row-class-name="getRowClass"
      >
        <el-table-column label="持卡会员" min-width="220">
          <template #default="{ row }">
            <div class="member-profile-cell">
              <div class="v6-avatar-wrapper">
                <img :src="`https://api.dicebear.com/7.x/avataaars/svg?seed=${row.member_phone}`" alt="avatar" />
              </div>
              <div class="m-info">
                <span class="m-name">{{ row.member_name }}</span>
                <span class="m-phone">{{ row.member_phone }}</span>
              </div>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="会员卡信息" min-width="200">
          <template #default="{ row }">
            <div class="card-detail-cell">
              <span class="c-title">{{ row.template_name }}</span>
              <div class="c-badge-row">
                <span class="v6-mini-badge" :class="row.card_type">
                  {{ getCardTypeText(row.card_type) }}
                </span>
              </div>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="当前余额" min-width="150" align="center">
          <template #default="{ row }">
            <div class="balance-display" :class="{ 'warning': isLowBalance(row) }">
              <span class="val">
                <template v-if="row.card_type === 'count'">{{ row.remaining_count }}</template>
                <template v-else-if="row.card_type === 'value'">{{ row.remaining_value }}</template>
                <template v-else>∞</template>
              </span>
              <span class="unit">
                <template v-if="row.card_type === 'count'">次</template>
                <template v-else-if="row.card_type === 'value'">元</template>
                <template v-else>无限次</template>
              </span>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="当前状态" width="130" align="center">
          <template #default="{ row }">
            <span v-if="isExpired(row.expire_date)" class="v6-status-dot expired">已过期</span>
            <span v-else-if="isExpiring(row.expire_date)" class="v6-status-dot warning">即将到期</span>
            <span v-else class="v6-status-dot active">使用中</span>
          </template>
        </el-table-column>

        <el-table-column label="有效期至" width="160" align="center">
          <template #default="{ row }">
            <span class="v6-date-text" :class="{ 'dimmed': isExpired(row.expire_date) }">
              {{ row.expire_date ? formatDate(row.expire_date) : '永久有效' }}
            </span>
          </template>
        </el-table-column>

        <el-table-column label="操作" width="120" fixed="right" align="center">
          <template #default="{ row }">
            <el-button link class="v6-link-btn" @click="viewDetail(row)">查看详情</el-button>
          </template>
        </el-table-column>

        <template #empty>
          <div class="v6-empty-state">
            <el-empty description="暂无持卡记录，可通过会员详情页进行开卡操作" />
          </div>
        </template>
      </el-table>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import request from '../utils/request'
import { Search, Refresh } from '@element-plus/icons-vue'
import dayjs from 'dayjs'

const router = useRouter()
const route = useRoute()
const list = ref([])
const loading = ref(false)
const keyword = ref(route.query.keyword || '')
const filterStatus = ref('')

const fetchData = async () => {
  loading.value = true
  try {
    const res = await request.get('/member-cards', { params: { keyword: keyword.value } })
    list.value = res || []
  } catch (err) { console.error(err) }
  loading.value = false
}

const isExpired = (date) => date && dayjs(date).isBefore(dayjs(), 'day')
const isExpiring = (date) => date && dayjs(date).isBefore(dayjs().add(7, 'day')) && !isExpired(date)

const filteredList = computed(() => {
  if (!filterStatus.value) return list.value
  return list.value.filter(row => {
    if (filterStatus.value === 'expired') return isExpired(row.expire_date)
    if (filterStatus.value === 'expiring') return isExpiring(row.expire_date)
    if (filterStatus.value === 'normal') return !isExpired(row.expire_date) && !isExpiring(row.expire_date)
    return true
  })
})

const viewDetail = (row) => router.push(`/member-cards/detail/${row.id}`)
const getCardTypeText = (t) => t === 'count' ? '次卡' : (t === 'value' ? '储值卡' : '期限卡')
const isLowBalance = (row) => (row.card_type === 'count' && row.remaining_count <= 2) || (row.card_type === 'value' && row.remaining_value <= 100)
const getRowClass = ({ row }) => isExpired(row.expire_date) ? 'v6-row-expired' : ''
const formatDate = (d) => dayjs(d).format('YYYY-MM-DD')

onMounted(fetchData)
</script>

<style scoped>
/* 🌟 V6 旗舰布局补强 */
.v6-page-container {
  padding: 40px;
  background: #FCFAF7;
  min-height: calc(100vh - 80px);
}

.header-right { display: flex; gap: 15px; }

/* 表格容器：玻璃岛屿设计 */
.v6-table-stage {
  margin-top: 30px;
  background: #fff;
  border-radius: 30px;
  padding: 20px;
  box-shadow: 0 20px 60px rgba(0,0,0,0.03);
  border: 1px solid rgba(255, 255, 255, 0.8);
}

.v6-premium-table :deep(.el-table__header) th {
  background: #FDFBF9 !important;
  color: #B5B0AE;
  font-weight: 900;
  font-size: 13px;
  height: 60px;
  border: none !important;
}

.v6-premium-table :deep(.el-table__row) {
  height: 90px;
}

.v6-premium-table :deep(.el-table__row:hover) td {
  background-color: #FEF8F5 !important;
}

/* 单元格精修 */
.member-profile-cell { display: flex; align-items: center; gap: 20px; }
.v6-avatar-wrapper {
  width: 50px;
  height: 50px;
  border-radius: 18px;
  background: #F9F8F6;
  overflow: hidden;
  border: 2px solid #fff;
  box-shadow: 0 8px 15px rgba(0,0,0,0.05);
}
.v6-avatar-wrapper img { width: 100%; height: 100%; object-fit: cover; }

.m-info { display: flex; flex-direction: column; gap: 4px; }
.m-name { font-size: 16px; font-weight: 900; color: #332D2B; }
.m-phone { font-size: 12px; color: #B5B0AE; font-family: 'JetBrains Mono', monospace; }

.card-detail-cell { display: flex; flex-direction: column; gap: 8px; }
.c-title { font-weight: 800; color: #5C5552; font-size: 15px; }

/* 迷你徽章系统 */
.v6-mini-badge {
  padding: 3px 8px;
  border-radius: 6px;
  font-size: 11px;
  font-weight: 900;
}
.v6-mini-badge.count { background: #E8F5E9; color: #4CAF50; }
.v6-mini-badge.value { background: #FFF3E0; color: #FF9800; }
.v6-mini-badge.duration { background: #E3F2FD; color: #2196F3; }

/* 余额展示 */
.balance-display {
  display: flex;
  align-items: baseline;
  justify-content: center;
  gap: 4px;
}
.balance-display .val { font-size: 20px; font-weight: 900; color: #332D2B; font-family: 'JetBrains Mono', monospace; }
.balance-display .unit { font-size: 12px; color: #B5B0AE; font-weight: bold; }
.balance-display.warning .val { color: #FF7675; }

/* 状态点 */
.v6-status-dot {
  position: relative;
  padding-left: 18px;
  font-weight: 800;
  font-size: 13px;
}
.v6-status-dot::before {
  content: '';
  position: absolute;
  left: 0;
  top: 50%;
  transform: translateY(-50%);
  width: 8px;
  height: 8px;
  border-radius: 50%;
}
.v6-status-dot.active { color: #4CAF50; }
.v6-status-dot.active::before { background: #4CAF50; box-shadow: 0 0 10px rgba(76, 175, 80, 0.4); }
.v6-status-dot.warning { color: #FF9800; }
.v6-status-dot.warning::before { background: #FF9800; }
.v6-status-dot.expired { color: #B5B0AE; }
.v6-status-dot.expired::before { background: #B5B0AE; }

.v6-date-text { color: #7A7471; font-weight: 700; font-family: 'JetBrains Mono', monospace; }
.v6-date-text.dimmed { color: #D1CDCB; text-decoration: line-through; }

.v6-link-btn {
  font-weight: 900;
  color: #EF8D65 !important;
  font-size: 14px;
}

/* 刷新按钮样式对齐 */
.v6-refresh-btn {
  height: 42px;
  border-radius: 12px;
  padding: 0 20px;
  border: 1.5px solid #F0EEEB;
  background: white;
  color: #332D2B;
  font-weight: bold;
}
.v6-refresh-btn:hover { border-color: #EF8D65; color: #EF8D65; }

/* 筛选器对齐 */
.v6-status-select { width: 130px; }
.v6-status-select :deep(.el-input__wrapper) { border-radius: 12px; background: #F9F8F6 !important; border: none; box-shadow: none !important; }

.v6-search-input { width: 280px; }
.v6-search-input :deep(.el-input__wrapper) { border-radius: 12px; background: #F9F8F6 !important; border: none; box-shadow: none !important; }

:deep(.v6-row-expired) { background-color: #F9F9F9 !important; }
:deep(.v6-row-expired) td { opacity: 0.6; }
</style>
