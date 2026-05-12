<template>
  <div class="v6-member-profile-v2" v-loading="loading">
    <!-- 1. 顶部紧凑头部 -->
    <header class="v6-header-compact">
      <div class="h-left">
        <el-button link @click="router.back()" class="v6-back-pill">
          <el-icon><ArrowLeft /></el-icon>
        </el-button>
        <h1 class="v6-page-title">习练者画像 <small>Member Profile</small></h1>
      </div>
      <div class="h-right">
        <el-button type="primary" class="v6-btn-pill shadow-orange" @click="router.push(`/members/edit/${phone}`)">
          编辑档案
        </el-button>
      </div>
    </header>

    <div class="v6-profile-grid">
      <!-- 2. 左侧：高白极简画像卡片 -->
      <aside class="v6-side-card glass-card">
        <div class="profile-hero">
          <el-avatar :size="80" :src="member.avatar" class="v6-avatar-glow">
            {{ member.name?.charAt(0) }}
          </el-avatar>
          <h2 class="m-name">{{ member.name }}</h2>
          <div class="m-tags">
            <el-tag size="small" round effect="plain" class="v6-pill-tag">{{ member.gender === 'female' ? '女性' : '男性' }}</el-tag>
            <el-tag size="small" round color="#EF8D65" class="v6-pill-tag white-text">{{ member.member_type || '普通会员' }}</el-tag>
          </div>
          <p class="m-phone">{{ member.phone }}</p>
        </div>

        <el-divider border-style="dashed" />

        <div class="m-stats-row">
          <div class="stat-item">
            <div class="val">{{ footprint.total_bookings || 0 }}</div>
            <div class="lab">累计约课</div>
          </div>
          <div class="stat-item">
            <div class="val">¥{{ footprint.total_consume || 0 }}</div>
            <div class="lab">总消费额</div>
          </div>
        </div>

        <div class="m-info-list">
          <div class="info-row"><label>入馆日期</label><span>{{ member.created_at?.split('T')[0] || '-' }}</span></div>
          <div class="info-row"><label>生日</label><span>{{ member.birthday || '未设置' }}</span></div>
          <div class="info-row"><label>备注</label><p>{{ member.notes || '暂无详细描述' }}</p></div>
        </div>
      </aside>

      <!-- 3. 右侧：多维资产与记录区 -->
      <main class="v6-main-detail">
        <el-tabs v-model="activeTab" class="v6-tabs-premium">
          <!-- 🌟 会员卡：精致网格布局 -->
          <el-tab-pane label="持有卡包" name="cards">
            <div class="v6-cards-scroller" v-if="memberCards.length">
              <div 
                v-for="card in memberCards" :key="card.id" 
                class="v6-asset-card" 
                :class="card.type"
                @click="router.push(`/member-cards/detail/${card.id}`)"
              >
                <div class="a-header">
                  <span class="a-name">{{ card.template_name }}</span>
                  <div class="a-dot" :class="{ active: card.status === 1 }"></div>
                </div>
                <div class="a-body">
                  <div class="a-balance">
                    <span class="num">{{ card.remaining_count ?? card.remaining_value }}</span>
                    <span class="unit">{{ card.type === 'value' ? '元' : '次' }}</span>
                  </div>
                  <div class="a-footer">
                    <span>有效期至: {{ card.expire_date || '永久' }}</span>
                  </div>
                </div>
                <!-- 装饰性光晕 -->
                <div class="a-glow"></div>
              </div>
            </div>
            <el-empty v-else description="该会员目前不持有任何有效卡包" />
          </el-tab-pane>

          <!-- 约课记录：极简表格 -->
          <el-tab-pane label="约课历史" name="bookings">
            <el-table :data="bookingHistory" class="v6-premium-table">
              <el-table-column prop="date" label="课程日期" width="120" />
              <el-table-column label="课程信息">
                <template #default="{ row }">
                  <div class="c-info-cell">
                    <span class="c-name">{{ row.course_name }}</span>
                    <span class="c-teacher">{{ row.teacher_name }}</span>
                  </div>
                </template>
              </el-table-column>
              <el-table-column label="状态" width="100">
                <template #default="{ row }">
                  <el-tag size="small" :color="row.status === 'checked_in' ? '#67c23a' : '#999'" effect="dark" round>
                    {{ row.status === 'checked_in' ? '已签到' : '待上课' }}
                  </el-tag>
                </template>
              </el-table-column>
            </el-table>
          </el-tab-pane>

          <!-- 操作记录：时间轴质感 -->
          <el-tab-pane label="财务流水" name="consumptions">
            <el-table :data="consumptions" class="v6-premium-table">
              <el-table-column prop="created_at" label="发生时间" width="160">
                 <template #default="{ row }">{{ row.created_at?.replace('T', ' ').slice(0,16) }}</template>
              </el-table-column>
              <el-table-column prop="item_name" label="业务详情" />
              <el-table-column label="变动额度" width="120">
                <template #default="{ row }">
                  <strong :class="row.amount < 0 ? 'text-danger' : 'text-success'">
                    {{ row.amount > 0 ? '+' : '' }}{{ row.amount }}
                  </strong>
                </template>
              </el-table-column>
            </el-table>
          </el-tab-pane>
        </el-tabs>
      </main>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ArrowLeft } from '@element-plus/icons-vue'
import { getMemberDetail, getMemberCards, getMemberConsumptions } from '../api/members'
import { getUserFootprint } from '../api/stats'
import { getBookingList } from '../api/bookings'

const route = useRoute()
const router = useRouter()
const phone = route.params.phone
const loading = ref(false)
const activeTab = ref('cards')

const member = ref({})
const memberCards = ref([])
const footprint = ref({})
const bookingHistory = ref([])
const consumptions = ref([])

const fetchData = async () => {
  loading.value = true
  try {
    const [detail, cards, stats, history, cons] = await Promise.all([
      getMemberDetail(phone).catch(() => ({})),
      getMemberCards(phone).catch(() => []),
      getUserFootprint(phone).catch(() => ({})),
      getBookingList({ phone }).catch(() => []),
      getMemberConsumptions(phone).catch(() => ({ list: [] }))
    ])
    member.value = detail || {}
    memberCards.value = cards || []
    footprint.value = stats || {}
    bookingHistory.value = history || []
    consumptions.value = cons?.list || []
  } finally {
    loading.value = false
  }
}

onMounted(fetchData)
</script>

<style scoped>
.v6-member-profile-v2 { padding: 40px 60px; max-width: 1400px; margin: 0 auto; }

/* 🌟 极致紧凑头部 */
.v6-header-compact { display: flex; justify-content: space-between; align-items: center; margin-bottom: 40px; }
.h-left { display: flex; align-items: center; gap: 20px; }
.v6-back-pill { width: 44px; height: 44px; background: #FDFBF9; border-radius: 50%; color: #332D2B; box-shadow: 0 5px 15px rgba(0,0,0,0.02); }
.v6-page-title { font-size: 24px; font-weight: 900; color: #332D2B; margin: 0; }
.v6-page-title small { font-size: 13px; color: #B5B0AE; font-weight: normal; margin-left: 8px; }

.v6-profile-grid { display: grid; grid-template-columns: 320px 1fr; gap: 40px; align-items: start; }

/* 🌟 左侧画像卡片 */
.v6-side-card { background: #ffffff; border-radius: 32px; padding: 40px 30px; border: 1px solid #F0EEEB; text-align: center; }
.profile-hero { margin-bottom: 30px; }
.v6-avatar-glow { margin-bottom: 20px; border: 4px solid #fff; box-shadow: 0 15px 30px rgba(239, 141, 101, 0.2); }
.m-name { font-size: 22px; font-weight: 900; color: #332D2B; margin-bottom: 15px; }
.m-tags { display: flex; justify-content: center; gap: 8px; margin-bottom: 12px; }
.v6-pill-tag { height: 24px; padding: 0 12px; border: none; font-weight: 800; }
.white-text { color: #fff !important; }
.m-phone { font-size: 14px; color: #B5B0AE; font-weight: bold; }

.m-stats-row { display: flex; justify-content: space-around; margin: 20px 0; }
.stat-item .val { font-size: 22px; font-weight: 900; color: #EF8D65; margin-bottom: 4px; }
.stat-item .lab { font-size: 11px; color: #B5B0AE; font-weight: 800; text-transform: uppercase; }

.m-info-list { text-align: left; margin-top: 30px; }
.info-row { margin-bottom: 15px; }
.info-row label { font-size: 12px; color: #B5B0AE; font-weight: 800; display: block; margin-bottom: 4px; }
.info-row span, .info-row p { font-size: 14px; color: #5D5451; font-weight: 600; margin: 0; }

/* 🌟 右侧会员卡资产：精致网格 */
.v6-cards-scroller { display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 20px; }
.v6-asset-card { 
  height: 160px; border-radius: 24px; padding: 25px; color: #fff;
  position: relative; overflow: hidden; cursor: pointer;
  transition: all 0.4s cubic-bezier(0.23, 1, 0.32, 1);
  display: flex; flex-direction: column; justify-content: space-between;
}
.v6-asset-card:hover { transform: translateY(-8px) scale(1.02); box-shadow: 0 20px 40px rgba(0,0,0,0.1); }

.v6-asset-card.count { background: linear-gradient(135deg, #EF8D65 0%, #FFB085 100%); }
.v6-asset-card.value { background: linear-gradient(135deg, #332D2B 0%, #5D5451 100%); }
.v6-asset-card.duration { background: linear-gradient(135deg, #67c23a 0%, #95de64 100%); }

.a-header { display: flex; justify-content: space-between; align-items: center; }
.a-name { font-weight: 900; font-size: 16px; }
.a-dot { width: 8px; height: 8px; border-radius: 50%; background: rgba(255,255,255,0.3); }
.a-dot.active { background: #fff; box-shadow: 0 0 10px #fff; }

.a-balance { display: flex; align-items: baseline; gap: 4px; }
.a-balance .num { font-size: 32px; font-weight: 900; }
.a-balance .unit { font-size: 14px; opacity: 0.8; }
.a-footer { font-size: 11px; opacity: 0.7; }

/* 选项卡与表格 */
.v6-tabs-premium :deep(.el-tabs__header) { border: none; margin-bottom: 30px; }
.v6-tabs-premium :deep(.el-tabs__item) { font-size: 18px; font-weight: 900; color: #B5B0AE; padding-right: 40px; height: 50px; }
.v6-tabs-premium :deep(.el-tabs__item.is-active) { color: #332D2B; }
.v6-tabs-premium :deep(.el-tabs__active-bar) { background-color: #EF8D65; height: 4px; border-radius: 2px; }

.v6-premium-table { --el-table-border-color: #F0EEEB; --el-table-header-bg-color: #FDFBF9; }
.c-info-cell { display: flex; flex-direction: column; }
.c-name { font-weight: 900; color: #332D2B; }
.c-teacher { font-size: 12px; color: #B5B0AE; }

.text-danger { color: #f56c6c; }
.text-success { color: #67c23a; }

.v6-btn-pill { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; padding: 0 25px; height: 44px; }
.shadow-orange { box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2); }
</style>
