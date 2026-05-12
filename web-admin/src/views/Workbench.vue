<template>
  <div class="v6-workbench-premium">
    <!-- 1. 顶部：极简经营指标 (V6.3 标准) -->
    <div class="v6-stats-banner">
      <div v-for="item in statCards" :key="item.label" class="v6-stat-card glass-card">
        <div class="stat-main">
          <div class="stat-label">{{ item.label }}</div>
          <div class="stat-value">{{ item.value }}</div>
        </div>
        <div class="stat-visual" :style="{ color: item.color, background: item.color + '15' }">
          <el-icon><component :is="item.icon" /></el-icon>
        </div>
      </div>
    </div>

    <div class="v6-workbench-layout">
      <!-- 2. 左侧：智能排课流 -->
      <section class="v6-panel-left glass-card">
        <header class="panel-header">
          <h2 class="panel-title">今日排课 <small>Schedule</small></h2>
          <el-date-picker 
            v-model="selectedDate" 
            type="date" 
            size="small"
            format="MM-DD"
            value-format="YYYY-MM-DD" 
            class="compact-picker"
            @change="loadDaySchedules" 
          />
        </header>

        <el-scrollbar class="v6-scroll-area">
          <div class="schedule-stream">
            <div 
              v-for="s in todaySchedules" 
              :key="s.id" 
              class="v6-stream-item" 
              :class="{ active: currentSchedule?.id === s.id }"
              @click="selectSchedule(s)"
            >
              <div class="time-block">
                <span class="t-start">{{ s.start_time.substring(0, 5) }}</span>
                <span class="t-tag">START</span>
              </div>
              <div class="info-block">
                <div class="c-name">{{ s.course_name }}</div>
                <div class="c-teacher">导师: {{ s.teacher_name }}</div>
              </div>
              <div class="count-block">
                <div class="num">{{ s.current_count }}/{{ s.max_capacity }}</div>
                <div class="lab">预约人数</div>
              </div>
            </div>
            <el-empty v-if="!todaySchedules.length" description="今日暂无排课" />
          </div>
        </el-scrollbar>
      </section>

      <!-- 3. 右侧：精细化预约名单 -->
      <section class="v6-panel-right glass-card">
        <template v-if="currentSchedule">
          <header class="panel-header">
            <h2 class="panel-title">
              {{ currentSchedule.course_name }} <small>预约名单</small>
            </h2>
            <el-button type="primary" class="v6-mini-btn" @click="showAddBookingDialog">代客约课</el-button>
          </header>

          <div class="booking-table-wrap">
            <el-table :data="currentBookings" style="width: 100%" class="v6-clean-table">
              <el-table-column label="习练者" width="160">
                <template #default="{ row }">
                  <div class="v6-member-pill">
                    <el-avatar :size="32" :src="row.avatar" />
                    <div class="m-info">
                      <span class="m-name">{{ row.member_name }}</span>
                      <span class="m-phone">{{ row.member_phone }}</span>
                    </div>
                  </div>
                </template>
              </el-table-column>
              <el-table-column label="状态" width="120">
                <template #default="{ row }">
                  <el-tag :color="BOOKING_STATUS_COLOR[row.status]" effect="dark" size="small" class="v6-status-tag">
                    {{ BOOKING_STATUS_TEXT[row.status] }}
                  </el-tag>
                </template>
              </el-table-column>
              <el-table-column label="核销操作" fixed="right">
                <template #default="{ row }">
                  <div class="v6-row-actions">
                    <el-button v-if="row.status === 'pending'" type="success" link @click="handleCheckIn(row)">确认签到</el-button>
                    <el-button v-if="row.status === 'pending'" type="danger" link @click="handleCancel(row)">取消</el-button>
                  </div>
                </template>
              </el-table-column>
            </el-table>
          </div>
        </template>
        <div v-else class="v6-select-hint">
          <el-icon class="icon"><Pointer /></el-icon>
          <p>请在左侧选择具体课程以管理预约</p>
        </div>
      </section>
    </div>

    <!-- 弹窗：代客约课 -->
    <el-dialog v-model="addBookingVisible" title="代客约课" width="480px" custom-class="v6-rounded-dialog">
      <el-form label-position="top">
        <el-form-item label="搜索习练者">
          <el-select v-model="searchPhone" filterable remote :remote-method="searchMembers" placeholder="输入姓名/手机号" style="width:100%" @change="onMemberSelect">
            <el-option v-for="m in memberOptions" :key="m.phone" :label="`${m.name} (${m.phone})`" :value="m.phone" />
          </el-select>
        </el-form-item>
        
        <el-form-item v-if="selectedMemberCards.length" label="选择扣费卡包">
          <div class="v6-card-selector">
            <div 
              v-for="c in selectedMemberCards" :key="c.id" 
              class="v6-card-opt" :class="{ active: selectedCardId === c.id }"
              @click="selectedCardId = c.id"
            >
              <div class="c-name">{{ c.template_name }}</div>
              <div class="c-bal">剩 {{ c.remaining_count ?? c.remaining_value }} {{ c.card_type === 'value' ? '元' : '次' }}</div>
              <el-icon class="check" v-if="selectedCardId === c.id"><Check /></el-icon>
            </div>
          </div>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="addBookingVisible = false" round>取消</el-button>
        <el-button type="primary" :disabled="!selectedCardId" @click="submitAddBooking" round class="v6-pill-btn shadow-orange">确认约课</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue';
import { DataBoard, User, Calendar, Ticket, Pointer, Check } from '@element-plus/icons-vue';
import { ElMessage, ElMessageBox } from 'element-plus';
import dayjs from 'dayjs';

import { getSummaryStats } from '../api/stats';
import { getMemberList, getMemberCards } from '../api/members';
import { getBookingsBySchedule, checkInBooking, cancelBooking, createBooking } from '../api/bookings';
import { getScheduleList } from '../api/schedules';
import { BOOKING_STATUS_TEXT, BOOKING_STATUS_COLOR } from '../constants';

const loadingSchedules = ref(false);
const todaySchedules = ref([]);
const currentSchedule = ref(null);
const currentBookings = ref([]);
const stats = ref({});
const selectedDate = ref(dayjs().format('YYYY-MM-DD'));

const statCards = computed(() => [
  { label: '待核销预约', value: stats.value.pendingBookings || 0, icon: Calendar, color: '#EF8D65' },
  { label: '今日访客', value: stats.value.todayVisitors || 0, icon: User, color: '#409EFF' },
  { label: '临期卡项', value: stats.value.expiringCards || 0, icon: Ticket, color: '#F56C6C' },
  { label: '今日营收预估', value: `¥${stats.value.today_revenue || 0}`, icon: DataBoard, color: '#67C23A' }
]);

const loadStats = async () => {
  try {
    const res = await getSummaryStats();
    stats.value = res.finance || res || {};
  } catch (e) {}
};

const loadDaySchedules = async () => {
  loadingSchedules.value = true;
  try {
    const res = await getScheduleList({ date: selectedDate.value });
    todaySchedules.value = res || [];
  } finally {
    loadingSchedules.value = false;
  }
};

const selectSchedule = async (s) => {
  currentSchedule.value = s;
  const res = await getBookingsBySchedule(s.id);
  currentBookings.value = res || [];
};

const handleCheckIn = async (row) => {
  try {
    await ElMessageBox.confirm(`确认会员 ${row.member_name} 已到店签到？`, '核销确认');
    await checkInBooking(row.id);
    ElMessage.success('核销成功');
    selectSchedule(currentSchedule.value);
    loadStats();
  } catch (e) {}
};

const handleCancel = async (row) => {
  try {
    await ElMessageBox.confirm(`确认取消 ${row.member_name} 的预约？`, '取消确认');
    await cancelBooking(row.id);
    ElMessage.success('已取消');
    selectSchedule(currentSchedule.value);
  } catch (e) {}
}

const addBookingVisible = ref(false);
const searchPhone = ref('');
const memberOptions = ref([]);
const selectedMemberCards = ref([]);
const selectedCardId = ref(null);

const showAddBookingDialog = () => {
  addBookingVisible.value = true;
  searchPhone.value = '';
  selectedMemberCards.value = [];
  selectedCardId.value = null;
};

const searchMembers = async (query) => {
  if (query.length < 2) return;
  const data = await getMemberList({ keyword: query });
  memberOptions.value = data || [];
};

const onMemberSelect = async (phone) => {
  const data = await getMemberCards(phone);
  selectedMemberCards.value = data || [];
};

const submitAddBooking = async () => {
  try {
    await createBooking({
      member_phone: searchPhone.value,
      schedule_id: currentSchedule.value.id,
      member_card_id: selectedCardId.value
    });
    ElMessage.success('代客约课成功');
    addBookingVisible.value = false;
    selectSchedule(currentSchedule.value);
  } catch (e) {}
};

onMounted(() => {
  loadStats();
  loadDaySchedules();
});
</script>

<style scoped>
.v6-workbench-premium { padding: 40px; }

/* 🌟 统计 Banner */
.v6-stats-banner { display: grid; grid-template-columns: repeat(4, 1fr); gap: 24px; margin-bottom: 30px; }
.v6-stat-card { padding: 24px; display: flex; justify-content: space-between; align-items: center; }
.stat-label { font-size: 13px; color: #B5B0AE; font-weight: 800; margin-bottom: 5px; }
.stat-value { font-size: 32px; font-weight: 900; color: #332D2B; letter-spacing: -1px; }
.stat-visual { width: 56px; height: 56px; border-radius: 18px; display: flex; align-items: center; justify-content: center; font-size: 26px; }

/* 🌟 核心布局 */
.v6-workbench-layout { display: grid; grid-template-columns: 400px 1fr; gap: 30px; }

.v6-panel-left, .v6-panel-right { padding: 30px; min-height: 600px; display: flex; flex-direction: column; }
.panel-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 30px; }
.panel-title { font-size: 20px; font-weight: 900; color: #332D2B; margin: 0; }
.panel-title small { font-size: 13px; color: #B5B0AE; font-weight: normal; margin-left: 8px; }

/* 今日排课流 */
.v6-scroll-area { flex: 1; }
.schedule-stream { display: flex; flex-direction: column; gap: 12px; }
.v6-stream-item {
  background: #FDFBF9; border-radius: 20px; padding: 20px;
  display: flex; align-items: center; gap: 20px; cursor: pointer;
  transition: all 0.3s; border: 1px solid transparent;
}
.v6-stream-item:hover { transform: scale(1.02); background: #fff; box-shadow: 0 10px 25px rgba(0,0,0,0.02); }
.v6-stream-item.active { background: #fff; border-color: #EF8D65; box-shadow: 0 15px 35px rgba(239, 141, 101, 0.1); }

.time-block { width: 60px; display: flex; flex-direction: column; }
.t-start { font-size: 18px; font-weight: 900; color: #EF8D65; }
.t-tag { font-size: 10px; font-weight: 900; color: #B5B0AE; }

.info-block { flex: 1; }
.c-name { font-weight: 900; font-size: 15px; color: #332D2B; margin-bottom: 4px; }
.c-teacher { font-size: 12px; color: #7A7471; font-weight: bold; }

.count-block { text-align: right; }
.count-block .num { font-size: 16px; font-weight: 900; color: #332D2B; }
.count-block .lab { font-size: 10px; color: #B5B0AE; font-weight: bold; }

/* 预约名单 */
.v6-member-pill { display: flex; align-items: center; gap: 12px; }
.m-name { font-weight: 900; font-size: 14px; color: #332D2B; display: block; }
.m-phone { font-size: 12px; color: #B5B0AE; font-weight: bold; }

.v6-status-tag { border-radius: 8px; font-weight: bold; }

.v6-select-hint { flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; color: #B5B0AE; }
.v6-select-hint .icon { font-size: 48px; margin-bottom: 20px; opacity: 0.3; }

/* 基础样式 */
.glass-card { background: #fff; border-radius: 32px; border: 1px solid #F0EEEB; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.compact-picker { width: 120px !important; }
.v6-mini-btn { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; padding: 0 20px; height: 36px; }
.v6-pill-btn { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; height: 44px; }
.shadow-orange { box-shadow: 0 10px 20px rgba(239, 141, 101, 0.2); }

/* 卡包选择器 */
.v6-card-selector { display: flex; flex-direction: column; gap: 10px; }
.v6-card-opt { 
  padding: 16px; border-radius: 16px; border: 2px solid #F0EEEB; 
  display: flex; justify-content: space-between; align-items: center; cursor: pointer; transition: 0.3s;
}
.v6-card-opt.active { border-color: #EF8D65; background: #FDF6F2; }
.v6-card-opt .c-name { font-weight: 900; }
.v6-card-opt .c-bal { font-size: 13px; color: #EF8D65; font-weight: bold; }

@media (max-width: 768px) {
  .v6-workbench-premium {
    padding: 8px 4px 28px;
  }

  .v6-stats-banner {
    grid-template-columns: 1fr 1fr;
    gap: 12px;
  }

  .v6-stat-card {
    padding: 16px;
    align-items: flex-start;
  }

  .stat-value {
    font-size: 24px;
  }

  .stat-visual {
    width: 42px;
    height: 42px;
    border-radius: 14px;
    font-size: 20px;
  }

  .v6-workbench-layout {
    grid-template-columns: 1fr;
    gap: 14px;
  }

  .v6-panel-left,
  .v6-panel-right {
    min-height: auto;
    padding: 18px;
  }

  .panel-header {
    flex-direction: column;
    align-items: stretch;
    gap: 12px;
    margin-bottom: 18px;
  }

  .v6-stream-item {
    padding: 14px;
    gap: 12px;
  }

  .time-block {
    width: 52px;
  }

  .count-block {
    min-width: 54px;
  }

  .booking-table-wrap {
    overflow-x: auto;
  }

  .v6-card-selector {
    max-height: 300px;
    overflow-y: auto;
  }
}
</style>
