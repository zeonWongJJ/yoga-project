<template>
  <div class="bookings-container">
    <div class="page-header-v2">
      <div class="header-info">
        <h2 class="title-v3">预约核销中心</h2>
        <p class="subtitle">管理会员课程预约，一键完成到店核销与卡项扣减</p>
      </div>
      <div class="header-right">
        <el-button @click="fetchData" round class="refresh-btn">
          <el-icon><Refresh /></el-icon> <span>同步最新预约</span>
        </el-button>
      </div>
    </div>

    <!-- 今日运营简报 -->
    <div class="today-stats">
      <div class="stat-pill">
        <span class="label">待核销</span>
        <span class="value">{{ pendingCount }}</span>
      </div>
      <div class="stat-pill success">
        <span class="label">今日已结</span>
        <span class="value">{{ completedCount }}</span>
      </div>
    </div>

    <div class="bookings-main">
      <!-- 高级筛选栏 -->
      <div class="filter-panel-v2">
        <el-form inline>
          <el-form-item label="预约日期">
            <el-date-picker 
              v-model="filterDate" 
              type="date" 
              value-format="YYYY-MM-DD"
              @change="fetchData"
              class="date-picker-v2"
            />
          </el-form-item>
          <el-form-item label="预约状态">
            <el-select v-model="filterStatus" clearable @change="fetchData" class="status-select">
              <el-option label="待上课 (已预约)" value="booked" />
              <el-option label="已上课 (已签到)" value="checked_in" />
              <el-option label="已取消" value="cancelled" />
            </el-select>
          </el-form-item>
        </el-form>
      </div>

      <!-- 预约列表 -->
      <el-table :data="list" v-loading="loading" class="modern-table">
        <el-table-column label="会员信息" width="220">
          <template #default="{ row }">
            <div class="member-cell">
              <el-avatar :size="36" :src="`https://api.dicebear.com/7.x/avataaars/svg?seed=${row.member_phone}`" />
              <div class="info">
                <span class="m-name">{{ row.member_name || '未命名访客' }}</span>
                <span class="m-phone">{{ row.member_phone }}</span>
              </div>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="预约课程" min-width="200">
          <template #default="{ row }">
            <div class="course-cell">
              <el-tag :type="row.schedule_id ? 'primary' : 'warning'" size="small" effect="plain" class="type-tag">
                {{ row.schedule_id ? '团课' : '私教' }}
              </el-tag>
              <span class="c-name">{{ row.course_name }}</span>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="上课时间" width="180">
          <template #default="{ row }">
            <div class="time-cell">
              <span class="date">{{ row.date }}</span>
              <span class="clock">{{ row.start_time?.substring(0, 5) }} - {{ row.end_time?.substring(0, 5) }}</span>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="核销凭证" width="160">
          <template #default="{ row }">
            <el-tag type="info" effect="light" class="card-tag">
              <el-icon><CreditCard /></el-icon> {{ row.card_name || '次卡/储值卡' }}
            </el-tag>
          </template>
        </el-table-column>

        <el-table-column label="操作状态" width="160" align="right" fixed="right">
          <template #default="{ row }">
            <div class="action-cell">
              <el-button 
                v-if="row.status === 'booked'" 
                type="primary" 
                class="checkin-btn"
                @click="handleCheckIn(row)"
              >
                到店签到
              </el-button>
              <span v-else-if="row.status === 'checked_in'" class="status-text success">
                <el-icon><CircleCheck /></el-icon> 已核销
              </span>
              <span v-else class="status-text cancelled">已取消</span>
            </div>
          </template>
        </el-table-column>
      </el-table>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import axios from 'axios'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Refresh, CreditCard, CircleCheck, Clock } from '@element-plus/icons-vue'

const list = ref([])
const loading = ref(false)
const filterDate = ref(new Date().toISOString().split('T')[0])
const filterStatus = ref('')

const pendingCount = computed(() => list.value.filter(i => i.status === 'booked').length)
const completedCount = computed(() => list.value.filter(i => i.status === 'checked_in').length)

const fetchData = async () => {
  loading.value = true
  try { 
    const res = await axios.get('/api/bookings', {
      params: { date: filterDate.value, status: filterStatus.value }
    })
    list.value = res.data.success ? res.data.data : res.data
  } catch (err) { ElMessage.error('数据拉取失败') }
  loading.value = false
}

const handleCheckIn = async (row) => {
  try {
    await ElMessageBox.confirm(
      `确定为会员「${row.member_name}」办理核销吗？<br><br>系统将完成其会员卡：<b>${row.card_name}</b> 的课次扣减确认`,
      '到店核销确认',
      { confirmButtonText: '确认核销', cancelButtonText: '稍后', dangerouslyUseHTMLString: true, type: 'success' }
    )
    
    const res = await axios.put(`/api/bookings/${row.id}/check-in`)
    if (res.data.success) {
      ElMessage.success('核销成功，卡余额已扣减')
      fetchData()
    } else {
      ElMessage.error(res.data.error || '核销失败')
    }
  } catch (err) {
    if (err !== 'cancel') ElMessage.error(err.response?.data?.error || '核销失败')
  }
}

onMounted(fetchData)
</script>

<style scoped>
.bookings-container { padding: 32px; background: white; min-height: 100%; }

.page-header-v2 { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 24px; }
.title-v3 { font-family: 'Playfair Display', serif; font-size: 28px; color: #332D2B; margin: 0; }
.subtitle { font-size: 13px; color: #B5B0AE; margin-top: 8px; }

.today-stats { display: flex; gap: 16px; margin-bottom: 32px; }
.stat-pill { background: #FEEDE5; color: #EF8D65; padding: 8px 20px; border-radius: 20px; display: flex; gap: 12px; align-items: center; font-weight: 700; font-size: 14px; }
.stat-pill.success { background: #E8F5E9; color: #4CAF50; }
.stat-pill .label { font-weight: 400; opacity: 0.8; font-size: 12px; }

.filter-panel-v2 { background: #FDF6F2; padding: 20px; border-radius: 20px; margin-bottom: 30px; }
.date-picker-v2 { width: 160px; }
.status-select { width: 140px; }

.member-cell { display: flex; align-items: center; gap: 12px; }
.member-cell .info { display: flex; flex-direction: column; }
.member-cell .m-name { font-weight: 800; font-size: 14px; color: #332D2B; }
.member-cell .m-phone { font-size: 12px; color: #B5B0AE; }

.course-cell { display: flex; align-items: center; gap: 8px; }
.course-cell .c-name { font-weight: 700; color: #332D2B; }

.time-cell { display: flex; flex-direction: column; }
.time-cell .date { font-size: 12px; color: #B5B0AE; }
.time-cell .clock { font-size: 14px; font-weight: 700; color: #332D2B; }

.card-tag { display: flex; align-items: center; gap: 6px; border: none; font-weight: 600; }

.checkin-btn { background: #EF8D65; border: none; border-radius: 10px; font-weight: 700; }
.status-text { display: flex; align-items: center; gap: 4px; font-size: 13px; font-weight: 700; }
.status-text.success { color: #4CAF50; }
.status-text.cancelled { color: #B5B0AE; }

.modern-table :deep(.el-table__cell) { padding: 16px 0; }
</style>
