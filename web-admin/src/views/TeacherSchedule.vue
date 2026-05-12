<template>
  <div class="schedule-page">
    <el-card>
      <template #header>
        <div class="card-header">
          <el-button @click="goBack" :icon="ArrowLeft">返回</el-button>
          <span class="title">{{ teacherInfo.name }} - 作息管理</span>
        </div>
      </template>

      <el-tabs v-model="activeTab">
        <!-- 周作息设置 -->
        <el-tab-pane label="周作息设置" name="weekly">
          <div class="week-schedule">
            <div class="mobile-week-editor">
              <section v-for="day in weekDays" :key="day.value" class="mobile-day-card">
                <div class="mobile-day-head">
                  <div>
                    <strong>{{ day.label }}</strong>
                    <span>{{ weekSchedule[day.value]?.length || 0 }} 个时段</span>
                  </div>
                  <button type="button" class="mobile-add-btn" @click="addTimeSlot(day.value)">添加</button>
                </div>

                <div v-if="weekSchedule[day.value]?.length === 0" class="mobile-empty-day">
                  休息日
                </div>

                <article
                  v-for="(slot, index) in weekSchedule[day.value]"
                  :key="index"
                  class="mobile-time-slot"
                  :class="slot.type"
                >
                  <div class="mobile-time-row">
                    <label>
                      <span>开始</span>
                      <input
                        type="time"
                        :value="toTimeInputValue(slot.start_time)"
                        @input="slot.start_time = fromTimeInputValue($event.target.value)"
                      />
                    </label>
                    <label>
                      <span>结束</span>
                      <input
                        type="time"
                        :value="toTimeInputValue(slot.end_time)"
                        @input="slot.end_time = fromTimeInputValue($event.target.value)"
                      />
                    </label>
                  </div>
                  <div class="mobile-slot-actions">
                    <div class="mobile-segment">
                      <button
                        type="button"
                        :class="{ active: slot.type === 'work' }"
                        @click="slot.type = 'work'"
                      >
                        上班
                      </button>
                      <button
                        type="button"
                        :class="{ active: slot.type === 'break' }"
                        @click="slot.type = 'break'"
                      >
                        休息
                      </button>
                    </div>
                    <button type="button" class="mobile-delete-btn" @click="removeTimeSlot(day.value, index)">
                      删除
                    </button>
                  </div>
                </article>
              </section>
            </div>

            <el-row :gutter="16" class="week-grid desktop-week-editor">
              <el-col :xs="24" :sm="12" v-for="day in weekDays" :key="day.value">
                <el-card class="day-card" shadow="hover">
                  <template #header>
                    <div class="day-header">
                      <span>{{ day.label }}</span>
                      <el-button 
                        type="primary" 
                        size="small" 
                        @click="addTimeSlot(day.value)"
                      >
                        添加时段
                      </el-button>
                    </div>
                  </template>
                  
                  <div v-if="weekSchedule[day.value]?.length === 0" class="empty-day">
                    休息日
                  </div>
                  
                  <div 
                    v-for="(slot, index) in weekSchedule[day.value]" 
                    :key="index"
                    class="time-slot"
                    :class="slot.type"
                  >
                    <div class="slot-field">
                      <span class="slot-label">开始</span>
                      <el-time-picker
                        v-model="slot.start_time"
                        format="HH:mm"
                        value-format="HH:mm:ss"
                        placeholder="开始时间"
                        class="slot-time-picker"
                      />
                    </div>
                    <span class="separator">-</span>
                    <div class="slot-field">
                      <span class="slot-label">结束</span>
                      <el-time-picker
                        v-model="slot.end_time"
                        format="HH:mm"
                        value-format="HH:mm:ss"
                        placeholder="结束时间"
                        class="slot-time-picker"
                      />
                    </div>
                    <div class="slot-field slot-type-field">
                      <span class="slot-label">类型</span>
                      <el-select v-model="slot.type" class="slot-type-select">
                        <el-option label="上班" value="work" />
                        <el-option label="休息" value="break" />
                      </el-select>
                    </div>
                    <el-button 
                      type="danger" 
                      size="small" 
                      :icon="Delete"
                      circle
                      class="delete-slot-btn"
                      @click="removeTimeSlot(day.value, index)"
                    />
                  </div>
                </el-card>
              </el-col>
            </el-row>
            
            <div class="actions">
              <el-button type="primary" @click="saveWeeklySchedule" :loading="saving">
                保存周作息
              </el-button>
            </div>
          </div>
        </el-tab-pane>

        <!-- 特殊休息日 -->
        <el-tab-pane label="特殊休息日" name="dayOff">
          <div class="day-off-section">
            <div class="day-off-toolbar">
              <el-button type="primary" @click="showDayOffDialog">
                添加休息日
              </el-button>
            </div>

            <div v-loading="loadingDayOffs" class="mobile-day-off-list">
              <article v-for="item in dayOffList" :key="item.id" class="mobile-day-off-card">
                <div class="mobile-day-off-main">
                  <strong>{{ formatDateText(item.date) }}</strong>
                  <span>{{ formatDayOffTime(item) }}</span>
                </div>
                <p>{{ item.reason || '未填写原因' }}</p>
                <button type="button" class="mobile-delete-btn" @click="deleteDayOff(item.id)">删除</button>
              </article>
              <div v-if="dayOffList.length === 0 && !loadingDayOffs" class="mobile-empty-day">
                暂无特殊休息日
              </div>
            </div>

            <el-table :data="dayOffList" v-loading="loadingDayOffs" class="desktop-day-off-table">
              <el-table-column prop="date" label="日期" width="150" />
              <el-table-column label="时间段" width="200">
                <template #default="{ row }">
                  {{ formatDayOffTime(row) }}
                </template>
              </el-table-column>
              <el-table-column prop="reason" label="原因" />
              <el-table-column label="操作" width="100">
                <template #default="{ row }">
                  <el-button type="danger" size="small" @click="deleteDayOff(row.id)">删除</el-button>
                </template>
              </el-table-column>
            </el-table>
          </div>
        </el-tab-pane>
      </el-tabs>
    </el-card>

    <!-- 添加休息日对话框 -->
    <el-dialog v-model="dayOffDialogVisible" title="添加休息日" width="400px">
      <el-form :model="dayOffForm" label-width="100px">
        <el-form-item label="日期" required>
          <el-date-picker
            v-model="dayOffForm.date" 
            type="date" 
            placeholder="选择日期"
            value-format="YYYY-MM-DD"
            class="desktop-date-picker"
          />
          <input
            class="mobile-date-input"
            type="date"
            v-model="dayOffForm.date"
          />
        </el-form-item>
        <el-form-item label="休息类型">
          <el-radio-group v-model="dayOffForm.type">
            <el-radio label="all">全天休息</el-radio>
            <el-radio label="partial">部分时间</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item v-if="dayOffForm.type === 'partial'" label="时间段">
          <div class="day-off-time-row desktop-day-off-times">
            <el-time-picker
              v-model="dayOffForm.start_time"
              format="HH:mm"
              value-format="HH:mm:ss"
              placeholder="开始"
              class="day-off-time-picker"
            />
            <span class="separator">-</span>
            <el-time-picker
              v-model="dayOffForm.end_time"
              format="HH:mm"
              value-format="HH:mm:ss"
              placeholder="结束"
              class="day-off-time-picker"
            />
          </div>
          <div class="mobile-day-off-times">
            <label>
              <span>开始</span>
              <input
                type="time"
                :value="toTimeInputValue(dayOffForm.start_time)"
                @input="dayOffForm.start_time = fromTimeInputValue($event.target.value)"
              />
            </label>
            <label>
              <span>结束</span>
              <input
                type="time"
                :value="toTimeInputValue(dayOffForm.end_time)"
                @input="dayOffForm.end_time = fromTimeInputValue($event.target.value)"
              />
            </label>
          </div>
        </el-form-item>
        <el-form-item label="原因">
          <el-input v-model="dayOffForm.reason" placeholder="如：开会、培训、请假等" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dayOffDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="addDayOff">确定</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted, reactive } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import { ArrowLeft, Delete } from '@element-plus/icons-vue'
import axios from 'axios'

const router = useRouter()
const route = useRoute()
const teacherId = route.params.id

const activeTab = ref('weekly')
const saving = ref(false)
const loadingDayOffs = ref(false)
const dayOffDialogVisible = ref(false)

const teacherInfo = ref({ name: '' })
const weekSchedule = reactive({
  1: [], 2: [], 3: [], 4: [], 5: [], 6: [], 7: []
})

const dayOffList = ref([])
const dayOffForm = ref({
  date: '',
  type: 'all',
  start_time: null,
  end_time: null,
  reason: ''
})

const weekDays = [
  { value: 1, label: '周一' },
  { value: 2, label: '周二' },
  { value: 3, label: '周三' },
  { value: 4, label: '周四' },
  { value: 5, label: '周五' },
  { value: 6, label: '周六' },
  { value: 7, label: '周日' }
]

// 返回
const goBack = () => {
  router.push('/staff')
}

// 添加时段
const addTimeSlot = (day) => {
  weekSchedule[day].push({
    start_time: '09:00:00',
    end_time: '18:00:00',
    type: 'work'
  })
}

// 删除时段
const removeTimeSlot = (day, index) => {
  weekSchedule[day].splice(index, 1)
}

const toTimeInputValue = (value) => {
  if (!value) return ''
  return String(value).slice(0, 5)
}

const fromTimeInputValue = (value) => {
  if (!value) return ''
  return `${value}:00`
}

const formatDayOffTime = (item) => {
  if (!item?.start_time) return '全天休息'
  return `${toTimeInputValue(item.start_time)} - ${toTimeInputValue(item.end_time)}`
}

const formatDateText = (date) => {
  if (!date) return '-'
  return String(date).slice(0, 10)
}

// 获取周作息
const fetchWeeklySchedule = async () => {
  try {
    const res = await axios.get(`/api/staff/teachers/${teacherId}/weekly-schedule`)
    if (res.data.success) {
      teacherInfo.value = res.data.data.teacher
      const schedule = res.data.data.schedule
      for (let day = 1; day <= 7; day++) {
        weekSchedule[day] = schedule[day] || []
      }
    }
  } catch (err) {
    ElMessage.error('获取周作息失败')
  }
}

// 保存周作息
const saveWeeklySchedule = async () => {
  saving.value = true
  try {
    await axios.put(`/api/staff/teachers/${teacherId}/weekly-schedule`, {
      schedule: weekSchedule
    })
    ElMessage.success('保存成功')
  } catch (err) {
    ElMessage.error('保存失败')
  }
  saving.value = false
}

// 获取休息日列表
const fetchDayOffs = async () => {
  loadingDayOffs.value = true
  try {
    const res = await axios.get(`/api/staff/teachers/${teacherId}/day-offs`)
    if (res.data.success) {
      dayOffList.value = res.data.data
    }
  } catch (err) {
    ElMessage.error('获取休息日失败')
  }
  loadingDayOffs.value = false
}

// 显示添加休息日对话框
const showDayOffDialog = () => {
  dayOffForm.value = {
    date: '',
    type: 'all',
    start_time: null,
    end_time: null,
    reason: ''
  }
  dayOffDialogVisible.value = true
}

// 添加休息日
const addDayOff = async () => {
  if (!dayOffForm.value.date) {
    ElMessage.warning('请选择日期')
    return
  }
  
  try {
    await axios.post(`/api/staff/teachers/${teacherId}/day-offs`, {
      date: dayOffForm.value.date,
      start_time: dayOffForm.value.type === 'all' ? null : dayOffForm.value.start_time,
      end_time: dayOffForm.value.type === 'all' ? null : dayOffForm.value.end_time,
      reason: dayOffForm.value.reason
    })
    ElMessage.success('添加成功')
    dayOffDialogVisible.value = false
    fetchDayOffs()
  } catch (err) {
    ElMessage.error('添加失败')
  }
}

// 删除休息日
const deleteDayOff = async (id) => {
  try {
    await axios.delete(`/api/staff/teachers/${teacherId}/day-offs/${id}`)
    ElMessage.success('删除成功')
    fetchDayOffs()
  } catch (err) {
    ElMessage.error('删除失败')
  }
}

onMounted(() => {
  fetchWeeklySchedule()
  fetchDayOffs()
})
</script>

<style scoped>
.schedule-page {
  padding: 20px;
}

.schedule-page :deep(.el-card__body) {
  overflow: visible;
}

.card-header {
  display: flex;
  align-items: center;
  gap: 16px;
}

.title {
  font-size: 18px;
  font-weight: bold;
}

.week-schedule {
  padding: 16px 0;
}

.mobile-week-editor {
  display: none;
}

.desktop-week-editor {
  display: flex;
}

.week-grid {
  row-gap: 16px;
}

.day-card {
  margin-bottom: 16px;
  overflow: visible;
}

.day-card :deep(.el-card__body) {
  overflow: visible;
}

.day-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.empty-day {
  color: #909399;
  text-align: center;
  padding: 20px;
}

.time-slot {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px;
  margin-bottom: 8px;
  border-radius: 4px;
  background: #f5f7fa;
}

.slot-field {
  display: flex;
  align-items: center;
}

.slot-label {
  display: none;
}

.slot-time-picker {
  width: 100px;
}

.slot-type-select {
  width: 80px;
}

.delete-slot-btn {
  margin-left: 0;
  flex: 0 0 auto;
}

.time-slot.work {
  border-left: 3px solid #67c23a;
}

.time-slot.break {
  border-left: 3px solid #e6a23c;
}

.separator {
  color: #606266;
  font-weight: 700;
}

.day-off-time-row {
  display: flex;
  align-items: center;
  gap: 8px;
}

.day-off-time-picker {
  width: 120px;
}

.mobile-day-off-times {
  display: none;
}

.actions {
  margin-top: 20px;
  text-align: center;
}

.day-off-section {
  padding: 16px 0;
}

.day-off-toolbar {
  margin-bottom: 16px;
}

.mobile-day-off-list {
  display: none;
}

.desktop-date-picker {
  display: inline-flex;
}

.mobile-date-input {
  display: none;
}

@media (max-width: 1024px) {
  .schedule-page {
    padding: 0 0 86px;
  }

  .schedule-page > .el-card {
    border: none;
    border-radius: 0;
    box-shadow: none;
  }

  .schedule-page :deep(.el-card__header) {
    padding: 18px 16px;
  }

  .schedule-page :deep(.el-card__body) {
    padding: 16px 14px 0;
  }

  .card-header {
    gap: 12px;
  }

  .card-header .el-button {
    height: 44px;
    min-width: 96px;
    font-size: 15px;
  }

  .title {
    min-width: 0;
    font-size: 20px;
    line-height: 1.25;
    word-break: break-word;
  }

  .schedule-page :deep(.el-tabs__item) {
    height: 48px;
    font-size: 16px;
    font-weight: 800;
  }

  .week-schedule {
    padding: 10px 0 0;
  }

  .desktop-week-editor {
    display: none;
  }

  .mobile-week-editor {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .mobile-day-card {
    border: 1px solid #ebeef5;
    border-radius: 18px;
    overflow: hidden;
    background: #fff;
  }

  .mobile-day-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    padding: 14px;
    border-bottom: 1px solid #ebeef5;
  }

  .mobile-day-head strong {
    display: block;
    color: #303133;
    font-size: 19px;
    line-height: 1.2;
    font-weight: 900;
  }

  .mobile-day-head span {
    display: block;
    margin-top: 3px;
    color: #909399;
    font-size: 12px;
    font-weight: 700;
  }

  .mobile-add-btn,
  .mobile-delete-btn,
  .mobile-segment button {
    appearance: none;
    border: 0;
    font-family: inherit;
    cursor: pointer;
  }

  .mobile-add-btn {
    min-width: 86px;
    height: 40px;
    border-radius: 10px;
    background: #409eff;
    color: #fff;
    font-size: 15px;
    font-weight: 900;
  }

  .mobile-empty-day {
    padding: 30px 14px;
    color: #a8abb2;
    text-align: center;
    font-size: 17px;
    font-weight: 800;
  }

  .mobile-time-slot {
    margin: 12px;
    padding: 12px;
    border: 1px solid #ebeef5;
    border-left: 4px solid #67c23a;
    border-radius: 16px;
    background: #fbfcff;
  }

  .mobile-time-slot.break {
    border-left-color: #e6a23c;
  }

  .mobile-time-row {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
    gap: 10px;
  }

  .mobile-time-row label {
    display: flex;
    min-width: 0;
    flex-direction: column;
    gap: 6px;
  }

  .mobile-time-row label span {
    color: #606266;
    font-size: 13px;
    font-weight: 900;
  }

  .mobile-time-row input {
    width: 100%;
    min-width: 0;
    height: 46px;
    box-sizing: border-box;
    border: 1px solid #dcdfe6;
    border-radius: 12px;
    background: #fff;
    color: #303133;
    font-size: 18px;
    font-weight: 800;
    padding: 0 10px;
  }

  .mobile-slot-actions {
    display: grid;
    grid-template-columns: minmax(0, 1fr) 76px;
    gap: 10px;
    margin-top: 12px;
  }

  .mobile-segment {
    display: grid;
    grid-template-columns: 1fr 1fr;
    padding: 3px;
    border-radius: 12px;
    background: #edf0f5;
  }

  .mobile-segment button {
    height: 38px;
    border-radius: 9px;
    background: transparent;
    color: #606266;
    font-size: 14px;
    font-weight: 900;
  }

  .mobile-segment button.active {
    background: #fff;
    color: #303133;
    box-shadow: 0 2px 8px rgba(30, 40, 60, 0.08);
  }

  .mobile-delete-btn {
    height: 44px;
    border-radius: 12px;
    background: #fff1f0;
    color: #f56c6c;
    font-size: 14px;
    font-weight: 900;
  }

  .actions {
    position: sticky;
    bottom: 72px;
    z-index: 5;
    margin: 18px -4px 0;
    padding: 10px 0 2px;
    background: linear-gradient(180deg, rgba(252, 250, 247, 0), #fcfaf7 36%);
  }

  .actions .el-button {
    width: min(240px, 100%);
    height: 48px;
    border-radius: 12px;
    font-size: 17px;
    font-weight: 900;
  }

  .day-off-toolbar .el-button {
    width: 100%;
    height: 48px;
    border-radius: 12px;
    font-size: 16px;
    font-weight: 900;
  }

  .desktop-day-off-table {
    display: none;
  }

  .day-off-section {
    padding: 10px 0 0;
    overflow: visible;
  }

  .day-off-toolbar {
    margin-bottom: 12px;
  }

  .mobile-day-off-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .mobile-day-off-card {
    border: 1px solid #ebeef5;
    border-radius: 18px;
    background: #fff;
    padding: 14px;
  }

  .mobile-day-off-main {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 12px;
  }

  .mobile-day-off-main strong {
    color: #303133;
    font-size: 18px;
    line-height: 1.25;
    font-weight: 900;
  }

  .mobile-day-off-main span {
    flex: 0 0 auto;
    border-radius: 999px;
    background: #f4f7fb;
    color: #606266;
    padding: 6px 10px;
    font-size: 13px;
    font-weight: 900;
  }

  .mobile-day-off-card p {
    margin: 12px 0;
    color: #606266;
    font-size: 14px;
    line-height: 1.5;
    font-weight: 700;
  }

  .mobile-day-off-card .mobile-delete-btn {
    width: 100%;
  }

  .schedule-page :deep(.el-dialog) {
    width: calc(100vw - 24px) !important;
    max-width: 420px;
    margin-top: 8vh;
    border-radius: 18px;
  }

  .schedule-page :deep(.el-form-item) {
    display: block;
  }

  .schedule-page :deep(.el-form-item__label) {
    justify-content: flex-start;
    width: auto !important;
    margin-bottom: 8px;
    font-weight: 800;
  }

  .schedule-page :deep(.el-form-item__content) {
    margin-left: 0 !important;
  }

  .schedule-page :deep(.el-date-editor),
  .schedule-page :deep(.el-input),
  .schedule-page :deep(.el-radio-group) {
    width: 100% !important;
  }

  .desktop-date-picker {
    display: none !important;
  }

  .mobile-date-input {
    display: block;
    width: 100%;
    height: 44px;
    box-sizing: border-box;
    border: 1px solid #dcdfe6;
    border-radius: 10px;
    background: #fff;
    color: #303133;
    font-size: 16px;
    font-weight: 800;
    padding: 0 10px;
  }

  .day-off-time-row {
    align-items: stretch;
    flex-direction: column;
    width: 100%;
  }

  .desktop-day-off-times {
    display: none;
  }

  .mobile-day-off-times {
    display: grid;
    width: 100%;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
  }

  .mobile-day-off-times label {
    display: flex;
    min-width: 0;
    flex-direction: column;
    gap: 6px;
  }

  .mobile-day-off-times span {
    color: #606266;
    font-size: 13px;
    font-weight: 900;
  }

  .mobile-day-off-times input {
    width: 100%;
    min-width: 0;
    height: 44px;
    box-sizing: border-box;
    border: 1px solid #dcdfe6;
    border-radius: 10px;
    background: #fff;
    color: #303133;
    font-size: 17px;
    font-weight: 800;
    padding: 0 10px;
  }

  .day-off-time-picker {
    width: 100% !important;
  }
}
</style>
