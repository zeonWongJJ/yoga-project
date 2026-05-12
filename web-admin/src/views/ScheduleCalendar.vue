<template>
  <div class="v6-weekly-root">
    <!-- 1. 顶部操作区 -->
    <header class="v6-header">
      <div class="h-left">
        <h1 class="v6-title">排课日历</h1>
      </div>
      
      <div class="h-center">
        <div class="v6-week-nav">
          <el-button circle :icon="ArrowLeft" @click="navWeek('prev')" />
          <span class="week-label">{{ weekRangeStr }}</span>
          <el-button circle :icon="ArrowRight" @click="navWeek('next')" />
          <el-button type="primary" plain class="today-btn" @click="navWeek('today')">返回本周</el-button>
        </div>
      </div>

      <div class="h-right">
        <el-button type="primary" class="v6-btn-main shadow-orange" @click="openAddForm">
          <el-icon><Plus /></el-icon> 发布新排课
        </el-button>
      </div>
    </header>

    <div class="v6-body">
      <section class="mobile-schedule-list glass-card">
        <div class="mobile-day-strip">
          <button
            v-for="day in weekDays"
            :key="day.date"
            type="button"
            class="mobile-day-pill"
            :class="{ active: mobileSelectedDate === day.date, today: day.isToday }"
            @click="mobileSelectedDate = day.date"
          >
            <span>{{ day.label }}</span>
            <strong>{{ day.dateStr }}</strong>
          </button>
        </div>

        <div class="mobile-course-stack">
          <div
            v-for="item in mobileDaySchedules"
            :key="item.id"
            class="mobile-schedule-card"
            @click="openEditForm(item)"
          >
            <div class="mobile-accent" :style="{ background: item.course_color || '#EF8D65' }"></div>
            <div class="mobile-schedule-info">
              <div class="mobile-time">{{ item.start_time.slice(0, 5) }} - {{ item.end_time.slice(0, 5) }}</div>
              <div class="mobile-name">{{ item.course_name }}</div>
              <div class="mobile-teacher">{{ item.teacher_name }}老师 · {{ item.current_count || 0 }}/{{ item.max_capacity || 0 }}人</div>
            </div>
            <el-icon><ArrowRight /></el-icon>
          </div>
          <el-empty v-if="mobileDaySchedules.length === 0" description="当天暂无排课" />
        </div>
      </section>

      <!-- 2. 周课表核心网格 -->
      <main class="v6-grid-wrapper glass-card">
        <div class="grid-scroll">
          <table class="weekly-table">
            <thead>
              <tr>
                <th class="col-time">DAY</th>
                <th v-for="day in weekDays" :key="day.date" :class="{ 'is-today-th': day.isToday }">
                  <div class="th-content">
                    <span class="w-name">{{ day.label }}</span>
                    <span class="d-name">{{ day.dateStr }}</span>
                  </div>
                </th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="hour in timeSlots" :key="hour">
                <td class="time-cell">{{ String(hour).padStart(2,'0') }}:00</td>
                <td 
                  v-for="day in weekDays" :key="day.date"
                  class="drop-cell"
                  :class="{ 'is-past-cell': isPastCell(day.date, hour), 'is-today-cell': day.isToday }"
                  @dragover.prevent="onCellDragOver(day.date, hour, $event)"
                  @dragleave="onCellDragLeave"
                  @drop="onCellDrop(day.date, hour, $event)"
                >
                  <div class="cell-courses">
                    <div 
                      v-for="item in getSchedulesAt(day.date, hour)" :key="item.id"
                      class="course-card"
                      :class="{ 'is-archived': isCoursePast(item) }"
                      draggable="true"
                      @dragstart="onDragFromCal(item, $event)"
                      @click.stop="openEditForm(item)"
                    >
                      <div class="c-accent" :style="{ background: item.course_color || '#EF8D65' }"></div>
                      <div class="c-info">
                        <div class="c-time">{{ item.start_time.slice(0, 5) }} ~ {{ item.end_time.slice(0, 5) }}</div>
                        <div class="c-name">{{ item.course_name }}</div>
                        <div class="c-teacher">{{ item.teacher_name }}老师</div>
                      </div>
                    </div>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </main>

      <!-- 3. 右侧跨周期克隆池 -->
      <aside 
        class="v6-pool-sidebar glass-panel"
        @dragover.prevent
        @drop="onDropToPool($event)"
      >
        <div class="pool-h">
          <div class="title"><el-icon><CopyDocument /></el-icon> 课程克隆池</div>
          <p class="desc">拽入此处暂存，翻页后拽出落位</p>
        </div>
        <el-scrollbar class="pool-body">
          <div v-if="stagingPool.length === 0" class="empty-box">
             <el-icon><TakeawayBox /></el-icon><p>暂无暂存数据</p>
          </div>
          <transition-group name="v6-list">
            <div 
              v-for="(item, idx) in stagingPool" :key="'pool_'+item.id"
              class="pool-card" draggable="true"
              @dragstart="onDragFromPool(item, idx, $event)"
            >
              <div class="p-accent" :style="{ background: item.course_color || '#EF8D65' }"></div>
              <div class="p-info">
                <div class="n">{{ item.course_name }}</div>
                <div class="m">{{ item.start_time.slice(0, 5) }} | {{ item.teacher_name }}</div>
              </div>
              <el-button link :icon="Close" class="close-btn" @click="stagingPool.splice(idx, 1)" />
            </div>
          </transition-group>
        </el-scrollbar>
      </aside>
    </div>

    <!-- 4. 移动/克隆快捷确认 (V6.3 Premium 重塑版) -->
    <el-dialog v-model="confirm.show" title="教务智能调度" width="440px" center round append-to-body custom-class="v6-premium-dialog">
      <div class="v6-dispatch-wrap">
        <!-- 顶部意图图标 -->
        <div class="intent-icon-outer">
          <div class="intent-icon-inner" :class="{ 'is-locked': confirm.isOldSource }">
            <el-icon><component :is="confirm.isOldSource ? 'Lock' : 'Compass'" /></el-icon>
          </div>
          <div class="pulse-ring"></div>
        </div>

        <h3 class="dispatch-title">确认您的操作意图</h3>
        
        <!-- 调度详情路径卡片 (水平流向重塑) -->
        <div class="dispatch-path-horizontal">
          <div class="path-node source">
            <span class="node-label">原始课程</span>
            <div class="node-box">
              <div class="node-n">{{ confirm.data?.course_name }}</div>
              <div class="node-t">{{ confirm.data?.date?.split('T')[0] }}</div>
            </div>
          </div>
          
          <div class="path-connector">
            <el-icon><Right /></el-icon>
          </div>

          <div class="path-node target">
            <span class="node-label">目标落位</span>
            <div class="node-box is-target">
              <div class="node-n">{{ confirm.targetDay }}</div>
              <div class="node-t">{{ String(confirm.targetHour).padStart(2,'0') }}:00</div>
            </div>
          </div>
        </div>

        <!-- 政策提示 -->
        <div v-if="confirm.isOldSource" class="v6-policy-alert">
          <el-icon><Warning /></el-icon>
          <div class="alert-text">
            <strong>历史记录受保护</strong>
            <p>该排课已属于存档数据，系统仅允许通过【克隆】建立新的教务副本，不可直接移动。</p>
          </div>
        </div>
      </div>

      <template #footer>
        <div class="v6-dispatch-actions">
          <el-button @click="execFinalAction('move')" class="dispatch-btn move-btn" :disabled="confirm.isOldSource">
            <el-icon><Rank /></el-icon> 仅移动位置 (Move)
          </el-button>
          <el-button @click="execFinalAction('copy')" class="dispatch-btn copy-btn shadow-orange">
            <el-icon><CopyDocument /></el-icon> 复制并建立副本 (Copy)
          </el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 5. 🌟 旗舰版：排课编辑器 (详情设置面板) -->
    <el-dialog v-model="editor.show" :title="editor.isEdit ? (isCoursePast(form) ? '查阅历史排课' : '编辑排课任务') : '发布排课任务'" width="780px" round append-to-body>
      <el-form :model="form" label-position="top" class="v6-editor-form">
        <div class="form-section-title">排课基本信息</div>
        <el-row :gutter="24" class="v6-form-row">
          <el-col :span="12">
            <el-form-item label="课程模板" required>
              <el-select v-model="form.course_id" style="width:100%" filterable @change="onTplSelect" :disabled="isCoursePast(form)">
                <el-option v-for="c in libCourses" :key="c.id" :label="c.name" :value="c.id" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="授课老师/教练" required>
              <el-select v-model="form.teacher_id" style="width:100%" placeholder="选择当值教练" :disabled="isCoursePast(form)">
                <el-option v-for="t in teachers" :key="t.id" :label="t.name" :value="t.id" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>

        <el-row :gutter="24" class="v6-form-row">
          <el-col :span="8">
            <el-form-item label="排课日期" required>
              <el-date-picker v-model="form.date" value-format="YYYY-MM-DD" style="width:100%" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="开始时间" required>
              <el-time-picker v-model="form.start_time" format="HH:mm" value-format="HH:mm:ss" style="width:100%" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="结束时间" required>
              <el-time-picker v-model="form.end_time" format="HH:mm" value-format="HH:mm:ss" style="width:100%" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
        </el-row>

        <div class="form-section-title mt-6">容量与运营设置</div>
        <el-row :gutter="24" class="v6-form-row gray-bg">
          <el-col :span="6">
            <el-form-item label="容纳人数">
              <el-input-number v-model="form.max_capacity" :min="1" style="width:100%" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
          <el-col :span="6">
            <el-form-item label="最大排队数">
              <el-input-number v-model="form.max_queue" :min="0" style="width:100%" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
          <el-col :span="6">
            <el-form-item label="课时费 (元/节)">
              <el-input v-model="form.fee" placeholder="0.00" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
          <el-col :span="6">
            <el-form-item label="课程颜色">
              <el-color-picker v-model="form.course_color" :disabled="isCoursePast(form)" />
            </el-form-item>
          </el-col>
        </el-row>

        <div v-if="editor.isEdit" class="v6-form-tip">
          <el-icon><InfoFilled /></el-icon>
          <span v-if="isCoursePast(form)">历史排课已锁定存档，仅供查阅。如需复用请在日历中拖拽。</span>
          <span v-else>修改历史排课可能会影响会员的签到数据，请谨慎操作。</span>
        </div>
      </el-form>

      <template #footer>
        <div class="v6-editor-footer">
          <div class="left">
            <el-button v-if="editor.isEdit" type="danger" plain @click="handleDeleteCourse" :disabled="isCoursePast(form)">取消/移除此课</el-button>
          </div>
          <div class="right">
            <el-button @click="editor.show = false">{{ isCoursePast(form) ? '关闭详情' : '放弃修改' }}</el-button>
            <el-button v-if="!isCoursePast(form)" type="primary" class="v6-btn-main shadow-orange" @click="submitEditor" :loading="loading">
              {{ editor.isEdit ? '保存设置' : '确认发布' }}
            </el-button>
          </div>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted, reactive, computed } from 'vue'
import { 
  ArrowLeft, ArrowRight, CopyDocument, Close, Plus, Lock, Switch,
  TakeawayBox, Warning, InfoFilled, Refresh, Star
} from '@element-plus/icons-vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { getScheduleList, createSchedule, updateSchedule, deleteSchedule } from '../api/schedules'
import { getCourseList } from '../api/courses'
import { getStaffList } from '../api/staff'
import dayjs from 'dayjs'
import 'dayjs/locale/zh-cn'

dayjs.locale('zh-cn')

const timeSlots = [7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22]
const currentDate = ref(dayjs())
const scheduleList = ref([])
const libCourses = ref([])
const teachers = ref([])
const stagingPool = ref([])
const loading = ref(false)

const editor = reactive({ show: false, isEdit: false, activeId: null })
const form = ref({ 
  course_id: null, teacher_id: null, date: '', 
  start_time: '10:00:00', end_time: '11:00:00',
  max_capacity: 15, max_queue: 5, fee: 0, course_color: '#EF8D65'
})

const weekRangeStr = computed(() => {
  const start = dayjs(currentDate.value).startOf('week').format('YYYY-MM-DD')
  const end = dayjs(currentDate.value).endOf('week').format('YYYY-MM-DD')
  return `${start} 至 ${end}`
})

const weekDays = computed(() => {
  const start = dayjs(currentDate.value).startOf('week')
  return Array.from({ length: 7 }).map((_, i) => {
    const d = start.add(i, 'day')
    return { 
      date: d.format('YYYY-MM-DD'), 
      dateStr: d.format('MM.DD'), 
      label: d.format('dddd').replace('星期', '周'), 
      isToday: d.isSame(dayjs(), 'day') 
    }
  })
})

const mobileSelectedDate = ref(dayjs().format('YYYY-MM-DD'))
const mobileDaySchedules = computed(() => {
  return scheduleList.value
    .filter(s => s.date?.split('T')[0] === mobileSelectedDate.value)
    .sort((a, b) => String(a.start_time).localeCompare(String(b.start_time)))
})

const navWeek = (t) => {
  if (t === 'prev') currentDate.value = dayjs(currentDate.value).subtract(1, 'week')
  else if (t === 'next') currentDate.value = dayjs(currentDate.value).add(1, 'week')
  else currentDate.value = dayjs()
}

const isPastCell = (dateStr, hour) => dayjs(`${dateStr} ${String(hour).padStart(2,'0')}:00`).isBefore(dayjs().subtract(30, 'minutes'))
const isCoursePast = (item) => dayjs(`${item.date.split('T')[0]} ${item.start_time}`).isBefore(dayjs())

const loadData = async () => {
  try {
    const [s, c, t] = await Promise.all([getScheduleList(), getCourseList(), getStaffList({ is_teacher: true })])
    scheduleList.value = s?.data || s || []
    libCourses.value = c?.data || c || []
    teachers.value = t?.data || t || []
  } catch (e) {}
}

const getSchedulesAt = (date, hour) => {
  return scheduleList.value.filter(s => s.date?.split('T')[0] === date && parseInt(s.start_time?.split(':')[0]) === hour)
}

// 🌟 DND Logic
const onDragFromCal = (item, e) => e.dataTransfer.setData('text/plain', JSON.stringify({ type: 'CAL', data: item }))
const onDropToPool = (e) => {
  try {
    const raw = JSON.parse(e.dataTransfer.getData('text/plain'))
    if (raw.type === 'CAL' && !stagingPool.value.some(i => i.id === raw.data.id)) {
      stagingPool.value.push(raw.data); ElMessage.success('已加入暂存')
    }
  } catch(e) {}
}
const onDragFromPool = (item, idx, e) => e.dataTransfer.setData('text/plain', JSON.stringify({ type: 'POOL', data: item, index: idx }))

const onCellDragOver = (day, hour, e) => { if (!isPastCell(day, hour)) e.preventDefault(); e.currentTarget.classList.add('is-hover') }
const onCellDragLeave = (e) => e.currentTarget.classList.remove('is-hover')

const confirm = reactive({ show: false, data: null, targetDay: '', targetHour: 0, isOldSource: false, pIdx: -1 })

const onCellDrop = (day, hour, e) => {
  e.currentTarget.classList.remove('is-hover')
  try {
    const raw = JSON.parse(e.dataTransfer.getData('text/plain'))
    confirm.data = raw.data; confirm.targetDay = day; confirm.targetHour = hour; 
    confirm.pIdx = raw.index !== undefined ? raw.index : -1
    confirm.isOldSource = isCoursePast(raw.data)
    confirm.show = true
  } catch(e) {}
}

const execFinalAction = async (act) => {
  const item = confirm.data; confirm.show = false
  const timeStr = `${String(confirm.targetHour).padStart(2,'0')}:00:00`
  try {
    if (act === 'move') {
      await updateSchedule(item.id, { ...item, date: confirm.targetDay, start_time: timeStr })
      ElMessage.success('移动成功')
    } else {
      const { id, current_count, created_at, updated_at, ...clean } = item
      await createSchedule({ ...clean, date: confirm.targetDay, start_time: timeStr })
      ElMessage.success('副本已克隆')
    }
    if (confirm.pIdx > -1) stagingPool.value.splice(confirm.pIdx, 1)
    loadData()
  } catch (e) { ElMessage.error('该时段老师有冲突') }
}

// 🌟 编辑器 Logic
const openAddForm = () => {
  editor.isEdit = false; editor.activeId = null;
  form.value = { course_id: null, teacher_id: null, date: dayjs().format('YYYY-MM-DD'), start_time: '10:00:00', end_time: '11:00:00', max_capacity: 15, max_queue: 5, fee: 0 };
  editor.show = true
}

const openEditForm = (item) => {
  editor.isEdit = true; editor.activeId = item.id;
  form.value = { ...item, date: item.date.split('T')[0] };
  editor.show = true
}

const onTplSelect = (v) => {
  const c = libCourses.value.find(i => i.id === v)
  if (c) {
    form.value.max_capacity = c.capacity || 15
    form.value.fee = c.base_price || 0
    form.value.course_color = c.color || '#EF8D65'
  }
}

const submitEditor = async () => {
  loading.value = true
  try {
    if (editor.isEdit) await updateSchedule(editor.activeId, form.value)
    else await createSchedule(form.value)
    ElMessage.success('操作成功')
    editor.show = false; loadData()
  } finally { loading.value = false }
}

const handleDeleteCourse = () => {
  ElMessageBox.confirm('确定要取消并移除这节课吗？', '操作警告', { type: 'warning' }).then(async () => {
    await deleteSchedule(editor.activeId); editor.show = false; loadData(); ElMessage.success('已移除')
  })
}

onMounted(loadData)
</script>

<style scoped>
.v6-weekly-root { padding: 32px 40px; height: 100vh; display: flex; flex-direction: column; background: #fff; overflow: hidden; }

/* 页头 */
.v6-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 24px; flex-shrink: 0; }
.v6-title { font-size: 24px; font-weight: 900; color: #1a1a1a; margin: 0; }

.h-left, .h-right { flex: 1; }
.h-center { flex: 2; display: flex; justify-content: center; }
.h-right { display: flex; justify-content: flex-end; }

.v6-week-nav { display: flex; align-items: center; gap: 16px; background: #fff; padding: 4px 12px; border-radius: 100px; }
.week-label { font-size: 16px; font-weight: 900; color: #333; min-width: 200px; text-align: center; }
.today-btn { border-radius: 100px; padding: 0 20px; font-weight: bold; border-color: #EF8D65; color: #EF8D65; }
.today-btn:hover { background: #FFF5F0; border-color: #EF8D65; color: #EF8D65; }

.v6-body { display: flex; gap: 24px; flex: 1; min-height: 0; }
.mobile-schedule-list { display: none; }

/* 网格 */
.v6-grid-wrapper { flex: 1; min-width: 0; background: #fff; border: 1px solid #E5E7EB; border-radius: 16px; display: flex; flex-direction: column; overflow: hidden; }
.grid-scroll { flex: 1; overflow: auto; }
.weekly-table { width: 100%; border-collapse: collapse; table-layout: fixed; }
.weekly-table th, .weekly-table td { border: 1px solid #F3F4F6; }

.weekly-table thead th { height: 60px; background: #F9FAFB; position: sticky; top: 0; z-index: 10; border-bottom: 2px solid #E5E7EB; }
.col-time { width: 80px; font-size: 12px; color: #6B7280; font-weight: 900; text-align: center; }
.th-content { display: flex; align-items: center; justify-content: center; gap: 8px; }
.w-name { font-size: 15px; font-weight: 900; color: #111827; }
.d-name { font-size: 13px; color: #6B7280; }
.is-today-th { background: #FFF5F0 !important; }
.is-today-th .w-name, .is-today-th .d-name { color: #EF8D65; }

.time-cell { text-align: center; font-size: 14px; font-weight: 900; color: #111827; background: #F9FAFB; }
.drop-cell { height: 120px; vertical-align: top; padding: 4px; transition: 0.2s; position: relative; }
.is-past-cell { background: #F9FAFB; opacity: 0.6; cursor: not-allowed; }
.is-hover { background: #FFF5F0 !important; box-shadow: inset 0 0 0 2px #EF8D65 !important; }

.cell-courses { display: flex; flex-direction: column; gap: 4px; min-height: 100%; }

/* 卡片 */
.course-card { background: #fff; border-radius: 8px; display: flex; border: 1.5px solid #F0EEEB; box-shadow: 0 4px 12px rgba(0,0,0,0.04); cursor: pointer; overflow: hidden; transition: 0.2s; }
.course-card:hover { transform: translateY(-2px); box-shadow: 0 8px 20px rgba(0,0,0,0.08); border-color: #EF8D65; }
.course-card.is-archived { filter: grayscale(1); opacity: 0.7; border-style: dashed; }
.c-accent { width: 4px; flex-shrink: 0; }
.c-info { padding: 8px 10px; display: flex; flex-direction: column; min-width: 0; }
.c-time { font-size: 10px; font-weight: 900; color: #EF8D65; margin-bottom: 2px; }
.c-name { font-size: 13px; font-weight: 900; color: #111827; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.c-teacher { font-size: 11px; color: #6B7280; margin-top: 4px; font-weight: bold; }

/* 🌟 克隆池侧边栏 */
.v6-pool-sidebar { width: 320px; background: #fff; border: 1px solid #F3F1ED; border-radius: 24px; display: flex; flex-direction: column; overflow: hidden; box-shadow: 0 15px 30px rgba(0,0,0,0.03); }
.pool-h { padding: 24px 20px; border-bottom: 1px solid #F3F1ED; background: linear-gradient(to bottom, #fff, #FCFAF8); }
.pool-h .title { display: flex; align-items: center; gap: 10px; font-size: 18px; font-weight: 900; color: #1a1a1a; }
.pool-h .desc { font-size: 11px; color: #999; margin-top: 4px; letter-spacing: 0.5px; }

.pool-body { flex: 1; padding: 20px 16px; }
.pool-card { 
  background: #FFFBF9; border-radius: 18px; padding: 16px; margin-bottom: 16px; 
  display: flex; align-items: center; gap: 14px; border: 1px solid #FEDCC8; 
  cursor: grab; transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
  position: relative; overflow: hidden;
}
.pool-card:hover { 
  border-color: #EF8D65; transform: translateY(-4px) scale(1.02); 
  box-shadow: 0 12px 25px rgba(239, 141, 101, 0.15);
  background: #fff;
}
.pool-card:active { cursor: grabbing; transform: scale(0.98); }

.p-accent { width: 5px; height: 38px; border-radius: 10px; flex-shrink: 0; }
.p-info { flex: 1; min-width: 0; }
.p-info .n { font-size: 15px; font-weight: 900; color: #333; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.p-info .m { font-size: 11px; color: #EF8D65; margin-top: 4px; font-weight: 900; }

.close-btn { 
  position: absolute; right: 8px; top: 8px; padding: 4px; 
  opacity: 0; transition: 0.2s; border-radius: 50%;
}
.pool-card:hover .close-btn { opacity: 1; background: #FEE2D1; color: #EF8D65; }

.pool-f { padding: 20px; text-align: center; border-top: 1px solid #F3F1ED; background: #fff; }

/* 🌟 编辑器表单 */
.v6-editor-form { padding: 0 10px; }
.form-section-title { font-size: 14px; font-weight: 900; color: #111827; margin-bottom: 16px; display: flex; align-items: center; gap: 8px; }
.form-section-title::before { content: ""; width: 4px; height: 14px; background: #EF8D65; border-radius: 10px; }
.v6-form-row { background: #fff; border: 1px solid #F3F4F6; border-radius: 12px; padding: 16px 4px 0 4px; margin-bottom: 16px; }
.v6-form-row.gray-bg { background: #F9FAFB; }
.v6-form-tip { margin-top: 10px; background: #FFF9F5; padding: 12px; border-radius: 8px; color: #EF8D65; font-size: 12px; display: flex; align-items: center; gap: 8px; }

.v6-editor-footer { display: flex; justify-content: space-between; align-items: center; width: 100%; padding: 10px 0; }
/* 确认弹窗 (V6.3 Premium) */
.v6-dispatch-wrap { text-align: center; padding: 10px 0; }

.intent-icon-outer { position: relative; width: 80px; height: 80px; margin: 0 auto 24px; }
.intent-icon-inner { 
  position: relative; z-index: 2; width: 100%; height: 100%; 
  background: linear-gradient(135deg, #EF8D65, #FFB08E); 
  color: #fff; border-radius: 28px; display: flex; align-items: center; justify-content: center; font-size: 36px;
  box-shadow: 0 10px 25px rgba(239, 141, 101, 0.3);
}
.intent-icon-inner.is-locked { background: linear-gradient(135deg, #B5B0AE, #DCD6D3); box-shadow: 0 10px 20px rgba(0,0,0,0.1); }
.pulse-ring { 
  position: absolute; inset: -10px; border: 2px solid #FEDCC8; border-radius: 35%; opacity: 0.5;
  animation: pulse-border 2s infinite; z-index: 1;
}
@keyframes pulse-border { 0% { transform: scale(0.95); opacity: 0.8; } 100% { transform: scale(1.1); opacity: 0; } }

.dispatch-title { font-size: 20px; font-weight: 900; color: #1a1a1a; margin-bottom: 24px; }

.dispatch-path-horizontal { 
  display: flex; align-items: center; justify-content: center; gap: 12px; margin-bottom: 24px;
}
.path-node { flex: 1; display: flex; flex-direction: column; gap: 8px; min-width: 0; }
.node-label { font-size: 11px; color: #B5B0AE; font-weight: 900; text-transform: uppercase; }
.node-box { 
  background: #fff; border: 1.5px solid #F3F1ED; border-radius: 16px; padding: 12px; 
  display: flex; flex-direction: column; gap: 4px; box-shadow: 0 4px 10px rgba(0,0,0,0.02);
}
.node-box.is-target { border-color: #FEDCC8; background: #FFFBF9; }
.node-n { font-size: 13px; font-weight: 900; color: #333; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.node-t { font-size: 11px; color: #EF8D65; font-weight: bold; }
.source .node-n { color: #999; }
.target .node-n { color: #EF8D65; }

.path-connector { color: #DCD6D3; font-size: 24px; display: flex; align-items: center; margin-top: 18px; }

.v6-policy-alert { 
  background: #FFF5F0; border: 1px dashed #FEDCC8; border-radius: 16px; padding: 14px; 
  display: flex; gap: 12px; align-items: flex-start; text-align: left;
}
.v6-policy-alert .el-icon { font-size: 20px; color: #EF8D65; margin-top: 2px; }
.alert-text strong { display: block; font-size: 13px; color: #EF8D65; margin-bottom: 4px; }
.alert-text p { font-size: 11px; color: #666; margin: 0; line-height: 1.5; }

.v6-dispatch-actions { display: flex; flex-direction: column; gap: 12px; width: 100%; padding: 0 10px 10px; }
.dispatch-btn { width: 100% !important; height: 56px !important; border-radius: 16px !important; font-weight: 900 !important; margin: 0 !important; font-size: 15px !important; }
.move-btn { background: #fff !important; border: 2px solid #EF8D65 !important; color: #EF8D65 !important; }
.move-btn:hover { background: #FFF5F0 !important; }
.move-btn:disabled { border-color: #F0EEEB !important; color: #DCD6D3 !important; opacity: 0.6; }
.copy-btn { background: #EF8D65 !important; border: none !important; color: #fff !important; }
.copy-btn:hover { background: #D67A54 !important; transform: translateY(-2px); }

/* 🌟 编辑器表单 */

.v6-btn-main { background: #EF8D65; border: none; font-weight: 900; height: 42px; border-radius: 8px; color: #fff; padding: 0 24px; }
.v6-btn-main:hover { background: #D67A54; }
.shadow-orange { box-shadow: 0 8px 20px rgba(239, 141, 101, 0.2); }

@media (max-width: 768px) {
  .v6-weekly-root {
    height: auto;
    min-height: 100%;
    padding: 16px 12px 28px;
    overflow: visible;
    background: transparent;
  }

  .v6-header {
    align-items: stretch;
    gap: 14px;
  }

  .h-left,
  .h-center,
  .h-right {
    flex: none;
    width: 100%;
    justify-content: stretch;
  }

  .v6-week-nav {
    justify-content: space-between;
    gap: 8px;
    padding: 6px;
    border: 1px solid #F0EEEB;
    overflow-x: auto;
  }

  .week-label {
    min-width: 150px;
    font-size: 12px;
  }

  .today-btn {
    padding: 0 12px;
  }

  .v6-body {
    display: block;
  }

  .mobile-schedule-list {
    display: block;
    padding: 14px;
    margin-bottom: 16px;
    background: #fff;
  }

  .mobile-day-strip {
    display: flex;
    gap: 8px;
    overflow-x: auto;
    padding-bottom: 10px;
  }

  .mobile-day-pill {
    min-width: 66px;
    border: 1px solid #F0EEEB;
    background: #FDFBF9;
    border-radius: 16px;
    padding: 10px 8px;
    color: #7A7471;
    display: flex;
    flex-direction: column;
    gap: 4px;
    align-items: center;
  }

  .mobile-day-pill span {
    font-size: 11px;
    font-weight: 800;
  }

  .mobile-day-pill strong {
    font-size: 13px;
    color: #332D2B;
  }

  .mobile-day-pill.active {
    background: #EF8D65;
    border-color: #EF8D65;
    color: #fff;
  }

  .mobile-day-pill.active strong {
    color: #fff;
  }

  .mobile-course-stack {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .mobile-schedule-card {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 14px;
    border: 1px solid #F0EEEB;
    border-radius: 18px;
    background: #fff;
  }

  .mobile-accent {
    width: 5px;
    height: 54px;
    border-radius: 99px;
    flex-shrink: 0;
  }

  .mobile-schedule-info {
    flex: 1;
    min-width: 0;
  }

  .mobile-time {
    font-size: 12px;
    font-weight: 900;
    color: #EF8D65;
  }

  .mobile-name {
    margin-top: 4px;
    font-size: 15px;
    font-weight: 900;
    color: #332D2B;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .mobile-teacher {
    margin-top: 4px;
    font-size: 12px;
    font-weight: 700;
    color: #7A7471;
  }

  .v6-grid-wrapper,
  .v6-pool-sidebar {
    display: none;
  }

  .v6-editor-footer {
    flex-direction: column;
    align-items: stretch;
    gap: 10px;
  }

  .v6-editor-footer .left,
  .v6-editor-footer .right,
  .v6-editor-footer .right .el-button {
    width: 100%;
  }

  .v6-editor-footer .right {
    display: flex;
    flex-direction: column-reverse;
    gap: 10px;
  }
}
</style>
