<template>
  <div>
    <el-card>
      <template #header>
        <div class="card-header">
          <span>排课管理</span>
          <el-button type="primary" @click="handleAdd">新增排课</el-button>
        </div>
      </template>
      
      <!-- 日期筛选 -->
      <el-form inline class="filter-form">
        <el-form-item label="日期">
          <el-date-picker 
            v-model="filter.date" 
            type="date" 
            placeholder="选择日期"
            value-format="YYYY-MM-DD"
            @change="fetchData"
          />
        </el-form-item>
      </el-form>
      
      <el-table :data="list" v-loading="loading">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="date" label="日期" width="120" />
        <el-table-column prop="start_time" label="开始时间" width="100" />
        <el-table-column prop="end_time" label="结束时间" width="100" />
        <el-table-column prop="course_name" label="课程" />
        <el-table-column prop="category_name" label="分类">
          <template #default="{ row }">
            <el-tag>{{ row.category_name }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="teacher_name" label="老师" />
        <el-table-column prop="fee" label="课时费(元)" width="100" />
        <el-table-column label="预约截止" width="120">
          <template #default="{ row }">
            上课前{{ row.booking_deadline_minutes }}分钟
          </template>
        </el-table-column>
        <el-table-column label="人数">
          <template #default="{ row }">
            {{ row.current_count }}/{{ row.max_capacity }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="150">
          <template #default="{ row }">
            <el-button size="small" @click="handleEdit(row)">编辑</el-button>
            <el-button size="small" type="danger" @click="handleDelete(row)">取消</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 新增/编辑对话框 -->
    <el-dialog v-model="dialogVisible" :title="isEdit ? '编辑排课' : '新增排课'" width="550px">
      <el-form :model="form" label-width="110px">
        <el-form-item label="课程">
          <el-select v-model="form.course_id" placeholder="请选择课程" @change="onCourseChange">
            <el-option v-for="c in courses" :key="c.id" :label="c.name" :value="c.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="日期">
          <el-date-picker v-model="form.date" type="date" placeholder="选择日期" value-format="YYYY-MM-DD" />
        </el-form-item>
        <el-form-item label="开始时间">
          <el-time-picker v-model="form.start_time" format="HH:mm" value-format="HH:mm:ss" placeholder="选择时间" />
        </el-form-item>
        <el-form-item label="结束时间">
          <el-time-picker v-model="form.end_time" format="HH:mm" value-format="HH:mm:ss" placeholder="选择时间" />
        </el-form-item>
        <el-form-item label="授课老师">
          <el-select v-model="form.teacher_id" placeholder="请先选择课程" :disabled="!form.course_id">
            <el-option v-for="t in availableTeachers" :key="t.id" :label="t.name" :value="t.id" />
          </el-select>
          <span v-if="availableTeachers.length === 1 && form.teacher_id" style="color: #67C23A; font-size: 12px; margin-left: 8px">
            （已自动选中课程关联老师）
          </span>
        </el-form-item>
        <el-form-item label="课时费(元)">
          <el-input-number v-model="form.fee" :min="0" :precision="2" />
          <span class="fee-tip">（默认使用课程基础课时费: {{ courseBaseFee }}元）</span>
        </el-form-item>
        <el-form-item label="预约截止时间">
          <el-input-number v-model="form.booking_deadline_minutes" :min="0" :step="30" />
          <span>分钟（上课前）</span>
        </el-form-item>
        <el-form-item label="最大人数">
          <el-input-number v-model="form.max_capacity" :min="1" />
        </el-form-item>
        <el-form-item label="教室">
          <el-input v-model="form.classroom" placeholder="教室名称" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleSubmit">确定</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import axios from 'axios'
import { ElMessage, ElMessageBox } from 'element-plus'

const list = ref([])
const loading = ref(false)
const dialogVisible = ref(false)
const isEdit = ref(false)

const courses = ref([])
const allTeachers = ref([]) // 所有老师
const availableTeachers = ref([]) // 可选择的老师（根据课程过滤）
const courseBaseFee = ref(0)

const filter = ref({ date: null })

const form = ref({
  id: null,
  course_id: null,
  date: '',
  start_time: '',
  end_time: '',
  teacher_id: null,
  fee: 0,
  booking_deadline_minutes: 60,
  max_capacity: 20,
  classroom: ''
})

// 获取课程列表
const fetchCourses = async () => {
  try {
    const res = await axios.get('/api/courses')
    courses.value = res.data.data || res.data
  } catch (err) {
    ElMessage.error('获取课程失败')
  }
}

// 获取老师列表
const fetchTeachers = async () => {
  try {
    const res = await axios.get('/api/staff', { params: { is_teacher: true } })
    const data = res.data.data || res.data
    allTeachers.value = Array.isArray(data) ? data : []
    availableTeachers.value = allTeachers.value
  } catch (err) {
    ElMessage.error('获取老师列表失败')
  }
}

const fetchData = async () => {
  loading.value = true
  try {
    const res = await axios.get('/api/schedules', { params: filter.value })
    list.value = res.data.data || res.data
  } catch (err) {
    ElMessage.error('获取数据失败')
  }
  loading.value = false
}

// 选择课程时，自动填充课程默认值并过滤老师
const onCourseChange = (courseId) => {
  if (!courseId) {
    availableTeachers.value = allTeachers.value
    form.value.teacher_id = null
    form.value.fee = 0
    courseBaseFee.value = 0
    return
  }
  
  const course = courses.value.find(c => c.id === courseId)
  if (course) {
    courseBaseFee.value = course.base_fee || 0
    form.value.fee = course.base_fee || 0
    form.value.max_capacity = 20
    
    // 根据课程的 teacher_id 过滤老师
    if (course.teacher_id) {
      // 只显示该课程关联的老师
      availableTeachers.value = allTeachers.value.filter(t => t.id === course.teacher_id)
      // 自动选中该老师
      form.value.teacher_id = course.teacher_id
    } else {
      // 课程未关联老师，显示所有老师
      availableTeachers.value = allTeachers.value
      form.value.teacher_id = null
    }
    
    // 根据课程时长计算结束时间
    if (form.value.start_time) {
      const start = form.value.start_time.split(':')
      const duration = course.duration || 60
      const endHour = parseInt(start[0]) + Math.floor(duration / 60)
      const endMin = parseInt(start[1]) + (duration % 60)
      form.value.end_time = `${String(endHour).padStart(2, '0')}:${String(endMin % 60).padStart(2, '0')}:00`
    }
  }
}

const handleAdd = () => {
  isEdit.value = false
  courseBaseFee.value = 0
  form.value = {
    id: null,
    course_id: null,
    date: new Date().toISOString().split('T')[0],
    start_time: '09:00:00',
    end_time: '10:00:00',
    teacher_id: null,
    fee: 0,
    booking_deadline_minutes: 60,
    max_capacity: 20,
    classroom: ''
  }
  dialogVisible.value = true
}

const handleEdit = (row) => {
  isEdit.value = true
  courseBaseFee.value = row.fee || 0
  form.value = { ...row }
  dialogVisible.value = true
}

const handleDelete = async (row) => {
  try {
    await ElMessageBox.confirm('确定取消该排课吗？', '取消确认', { type: 'warning' })
    await axios.delete(`/api/schedules/${row.id}`)
    ElMessage.success('取消成功')
    fetchData()
  } catch (err) {
    if (err !== 'cancel') {
      if (err.response?.data?.error) {
        ElMessage.error(err.response.data.error)
      } else {
        ElMessage.error('取消失败')
      }
    }
  }
}

const handleSubmit = async () => {
  if (!form.value.course_id || !form.value.date || !form.value.start_time || !form.value.teacher_id) {
    ElMessage.warning('请填写完整信息')
    return
  }
  
  try {
    if (isEdit.value) {
      await axios.put(`/api/schedules/${form.value.id}`, form.value)
      ElMessage.success('更新成功')
    } else {
      await axios.post('/api/schedules', form.value)
      ElMessage.success('创建成功')
    }
    dialogVisible.value = false
    fetchData()
  } catch (err) {
    if (err.response?.data?.error) {
      ElMessage.error(err.response.data.error)
    } else {
      ElMessage.error(isEdit.value ? '更新失败' : '创建失败')
    }
  }
}

onMounted(() => {
  fetchCourses()
  fetchTeachers()
  fetchData()
})
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.filter-form {
  margin-bottom: 15px;
}
.fee-tip {
  color: #999;
  font-size: 12px;
  margin-left: 10px;
}
</style>