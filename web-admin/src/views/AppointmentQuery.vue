<template>
  <div class="appointment-container">
    <div class="page-header-v2">
      <div class="header-info">
        <h2 class="title-v3">预约看板与效能查询</h2>
        <p class="subtitle">实时穿透全馆预约数据，精准量化课程转化与到课率</p>
      </div>
      <div class="header-right">
        <el-button @click="exportExcel" round class="v6-util-btn">
          <el-icon><Download /></el-icon> 导出分析报告
        </el-button>
      </div>
    </div>

    <!-- 1. 核心数据看板 (V6 Pencil 风格) -->
    <div class="stats-grid-v6">
      <div class="stats-card-v6 primary">
        <div class="s-visual"><el-icon><Calendar /></el-icon></div>
        <div class="s-info">
          <span class="l">累计预约总量</span>
          <span class="v">{{ stats.total_bookings || 0 }}</span>
        </div>
        <div class="s-bg-glow"></div>
      </div>
      <div class="stats-card-v6 success">
        <div class="s-visual"><el-icon><CircleCheck /></el-icon></div>
        <div class="s-info">
          <span class="l">已完成耗课</span>
          <span class="v">{{ stats.completed_bookings || 0 }}</span>
        </div>
        <div class="s-bg-glow"></div>
      </div>
      <div class="stats-card-v6 warning">
        <div class="s-visual"><el-icon><PieChart /></el-icon></div>
        <div class="s-info">
          <span class="l">综合到课率</span>
          <span class="v">{{ stats.avg_attendance_rate || 0 }}%</span>
        </div>
        <div class="s-bg-glow"></div>
      </div>
    </div>

    <!-- 2. 深度穿透区域 (V6 Tabs + Table) -->
    <div class="query-workspace glass-card animate__animated animate__fadeIn">
      <el-tabs v-model="activeTab" class="v6-workspace-tabs">
        <!-- 会员视角 -->
        <el-tab-pane label="会员预约明细" name="member">
          <div class="v6-filter-strip">
            <div class="filter-inputs">
              <el-input v-model="memberFilter.phone" placeholder="输入手机号检索" class="v6-input-mid" clearable />
              <el-date-picker 
                v-model="memberFilter.dateRange" 
                type="daterange" 
                range-separator="至"
                start-placeholder="开始" 
                end-placeholder="结束"
                class="v6-date-range"
                value-format="YYYY-MM-DD"
              />
            </div>
            <el-button type="primary" @click="fetchMemberBookings" round class="v6-search-btn">执行查询</el-button>
          </div>
          
          <el-table :data="memberBookings" class="v6-modern-table" v-loading="loading">
            <el-table-column label="会员姓名" width="140">
               <template #default="{ row }">
                 <span class="v6-bold-text">{{ row.member_name }}</span>
               </template>
            </el-table-column>
            <el-table-column prop="course_name" label="预约课程" min-width="200" show-overflow-tooltip />
            <el-table-column label="授课老师" width="140">
               <template #default="{ row }">
                 <div class="v6-teacher-info">
                   <el-avatar :size="24" src="https://api.dicebear.com/7.x/avataaars/svg?seed=teacher" />
                   <span>{{ row.teacher_name }}</span>
                 </div>
               </template>
            </el-table-column>
            <el-table-column prop="class_time" label="上课时段" width="200" />
            <el-table-column label="状态标识" width="140" align="right">
              <template #default="{ row }">
                <el-tag :type="getStatusType(row.status)" size="small" effect="dark" round class="v6-status-tag">
                  {{ getStatusText(row.status) }}
                </el-tag>
              </template>
            </el-table-column>
          </el-table>
        </el-tab-pane>

        <!-- 老师视角 -->
        <el-tab-pane label="导师效能分析" name="teacher">
           <div class="v6-filter-strip">
            <div class="filter-inputs">
              <el-input v-model="teacherFilter.name" placeholder="检索导师姓名" class="v6-input-mid" clearable />
            </div>
            <el-button type="primary" @click="fetchTeacherBookings" round class="v6-search-btn">生成分析</el-button>
          </div>
          <el-table :data="teacherBookings" class="v6-modern-table">
            <el-table-column label="授课导师" width="150">
               <template #default="{ row }">
                 <span class="v6-bold-text">{{ row.teacher_name }}</span>
               </template>
            </el-table-column>
            <el-table-column prop="course_name" label="核心课程" min-width="200" />
            <el-table-column prop="class_time" label="最近排课" width="180" />
            <el-table-column label="到课转化率" min-width="220" align="right">
              <template #default="{ row }">
                <div class="v6-progress-cell">
                  <el-progress 
                    :percentage="Number(row.attendance_rate || 0)" 
                    :color="progressColor" 
                    :stroke-width="12"
                    :text-inside="true"
                    class="v6-progress"
                  />
                </div>
              </template>
            </el-table-column>
          </el-table>
        </el-tab-pane>
      </el-tabs>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import axios from 'axios'
import { Calendar, CircleCheck, PieChart, Download, Search } from '@element-plus/icons-vue'

const activeTab = ref('member')
const progressColor = [
  { color: '#EF8D65', percentage: 30 },
  { color: '#E6A23C', percentage: 70 },
  { color: '#67C23A', percentage: 100 }
]
const loading = ref(false)

const memberFilter = ref({ phone: '', dateRange: null, status: '' })
const memberBookings = ref([])
const teacherFilter = ref({ name: '', dateRange: null })
const teacherBookings = ref([])
const stats = ref({ total_bookings: 0, completed_bookings: 0, cancelled_bookings: 0, avg_attendance_rate: 0 })

const getStatusType = (s) => ({ 'completed': 'success', 'cancelled': 'info', 'booked': 'primary' }[s] || 'warning')
const getStatusText = (s) => ({ 'completed': '已核销', 'cancelled': '已取消', 'booked': '待履约' }[s] || '处理中')

const fetchMemberBookings = async () => {
  loading.value = true
  try { 
    const res = await axios.get('/api/appointments/member', { params: memberFilter.value })
    memberBookings.value = res.data.data || [] 
  } catch (e) { memberBookings.value = [] }
  finally { loading.value = false }
}

const fetchTeacherBookings = async () => {
  try { 
    const res = await axios.get('/api/appointments/teacher', { params: teacherFilter.value })
    teacherBookings.value = res.data.data || [] 
  } catch (e) { teacherBookings.value = [] }
}

const fetchStatistics = async () => {
  try { 
    const res = await axios.get('/api/appointments/statistics')
    stats.value = res.data.data || {} 
  } catch (e) {}
}

const exportExcel = () => { /* 导出逻辑 */ }

onMounted(() => { fetchMemberBookings(); fetchTeacherBookings(); fetchStatistics() })
</script>

<style scoped>
.appointment-container { padding: 40px; padding-bottom: 80px; background: transparent; min-height: 100%; }

.page-header-v2 { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 40px; }
.title-v3 { font-family: 'Playfair Display', serif; font-size: 32px; color: #332D2B; margin: 0; font-weight: 900; }
.subtitle { font-size: 14px; color: #B5B0AE; margin-top: 10px; font-weight: 500; }

.v6-util-btn { border-color: #F0EBE8; color: #7A7471; font-weight: 700; height: 42px; padding: 0 20px; }

/* 🌟 1. 统计网格升级 */
.stats-grid-v6 { display: grid; grid-template-columns: repeat(3, 1fr); gap: 24px; margin-bottom: 40px; }
.stats-card-v6 {
  height: 130px; border-radius: 32px; padding: 24px 32px;
  display: flex; align-items: center; gap: 24px;
  position: relative; overflow: hidden; background: white;
  border: 1px solid rgba(240, 238, 235, 0.8);
  box-shadow: 0 4px 20px rgba(0,0,0,0.02);
  transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
}
.stats-card-v6:hover { transform: translateY(-8px); box-shadow: 0 20px 40px rgba(0,0,0,0.05); }

.stats-card-v6.primary .s-visual { background: #EF8D65; color: white; }
.stats-card-v6.success .s-visual { background: #67C23A; color: white; }
.stats-card-v6.warning .s-visual { background: #E6A23C; color: white; }

.s-visual { width: 64px; height: 64px; border-radius: 20px; display: flex; align-items: center; justify-content: center; font-size: 28px; z-index: 2; }
.s-info { display: flex; flex-direction: column; z-index: 2; }
.s-info .v { font-size: 32px; font-weight: 900; color: #332D2B; font-family: 'JetBrains Mono', monospace; line-height: 1; }
.s-info .l { font-size: 13px; color: #B5B0AE; margin-bottom: 8px; font-weight: 700; text-transform: uppercase; }

.s-bg-glow { position: absolute; right: -20px; bottom: -20px; width: 100px; height: 100px; filter: blur(40px); opacity: 0.1; }

/* 🌟 2. 工作台区域 */
.query-workspace { padding: 0; overflow: hidden; }
.v6-workspace-tabs :deep(.el-tabs__header) { margin: 0; padding: 20px 32px 0; background: #FDFBF9; border-bottom: 1px solid #F0EBE8; }
.v6-workspace-tabs :deep(.el-tabs__nav-wrap::after) { display: none; }
.v6-workspace-tabs :deep(.el-tabs__item) { font-weight: 800; font-size: 16px; height: 50px; }

.v6-filter-strip { padding: 24px 32px; display: flex; justify-content: space-between; align-items: center; background: #FFF; border-bottom: 1px dashed #F0EBE8; }
.filter-inputs { display: flex; gap: 16px; }
.v6-input-mid { width: 220px; }
.v6-input-mid :deep(.el-input__wrapper) { border-radius: 14px; background: #FDFBF9; border: 1px solid #F0EBE8; box-shadow: none !important; }
.v6-date-range { border-radius: 14px !important; background: #FDFBF9 !important; border: 1px solid #F0EBE8 !important; box-shadow: none !important; }

.v6-search-btn { height: 42px; padding: 0 32px; font-weight: 800; background: #EF8D65; border: none; }

/* 表格样式 */
.v6-modern-table { padding: 0 16px 24px; }
.v6-modern-table :deep(.el-table__header) th { background: transparent; color: #B5B0AE; font-weight: 700; border: none; }
.v6-modern-table :deep(.el-table__row) { height: 72px; }
.v6-bold-text { font-weight: 800; color: #332D2B; }
.v6-teacher-info { display: flex; align-items: center; gap: 10px; font-weight: 600; color: #5C5552; }
.v6-status-tag { border: none; font-weight: 800; padding: 0 12px; height: 24px; line-height: 24px; }

.v6-progress-cell { width: 100%; padding-left: 40px; }
.v6-progress :deep(.el-progress-bar__outer) { border-radius: 8px; background-color: #F5F2F0; }

/* 全局基类 */
.glass-card { background: rgba(255, 255, 255, 0.95); backdrop-filter: blur(30px); border: 1px solid rgba(255, 255, 255, 0.8); border-radius: 32px; box-shadow: 0 10px 40px rgba(0, 0, 0, 0.03); }
</style>

