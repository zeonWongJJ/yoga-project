<template>
  <div class="practice-manage-container">
    <div class="page-header-v2">
      <div class="header-info">
        <h2 class="title-v3">跟练课程管理</h2>
        <p class="subtitle">管理 V6 用户端瀑布流展示的视频课程</p>
      </div>
      <el-button type="primary" @click="openAdd" round class="add-btn">
        <el-icon><VideoCamera /></el-icon> 上传新课程
      </el-button>
    </div>

    <div class="table-card">
      <el-table :data="videos" v-loading="loading" style="width: 100%">
        <el-table-column label="视频课程" min-width="250">
          <template #default="{ row }">
            <div class="video-info-cell">
              <el-image :src="row.cover" class="video-cover" fit="cover">
                <template #error><div class="image-slot"><el-icon><VideoPlay /></el-icon></div></template>
              </el-image>
              <div class="text-box">
                <div class="name">{{ row.title }}</div>
                <div class="meta">
                  <el-tag size="small" effect="plain" round>{{ row.category }}</el-tag>
                  <el-tag size="small" :type="difficultyType(row.difficulty)" effect="dark" round style="margin-left: 8px">
                    {{ difficultyLabel(row.difficulty) }}
                  </el-tag>
                </div>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="duration" label="时长" width="120">
          <template #default="{ row }">{{ Math.floor(row.duration / 60) }} 分钟</template>
        </el-table-column>
        <el-table-column prop="view_count" label="累计播放" width="120" />
        <el-table-column label="操作" width="180" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="handleEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </div>

    <el-dialog v-model="dialogVisible" :title="isEdit ? '编辑课程' : '上传视频课程'" width="600px">
      <el-form :model="form" label-position="top">
        <el-form-item label="课程标题" required>
          <el-input v-model="form.title" placeholder="如：晨间唤醒：20分钟流瑜伽" />
        </el-form-item>
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="所属分类" required>
              <el-select v-model="form.category" style="width:100%">
                <el-option label="瑜伽" value="瑜伽" />
                <el-option label="普拉提" value="普拉提" />
                <el-option label="冥想" value="冥想" />
                <el-option label="拉伸" value="拉伸" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="难度级别" required>
              <el-select v-model="form.difficulty" style="width:100%">
                <el-option label="入门" value="beginner" />
                <el-option label="进阶" value="intermediate" />
                <el-option label="挑战" value="advanced" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>
        <el-row :gutter="20">
          <el-col :span="12">
            <el-form-item label="视频时长 (秒)" required>
              <el-input-number v-model="form.duration" :min="1" style="width:100%" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="封面图 URL">
              <el-input v-model="form.cover" />
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="视频文件 URL (mp4)" required>
          <el-input v-model="form.video_url" placeholder="请输入云存储或本地上传后的地址" />
        </el-form-item>
        <el-form-item label="课程描述">
          <el-input v-model="form.description" type="textarea" :rows="3" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="saveVideo" :loading="submitting">发布课程</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import axios from 'axios'
import { ElMessage, ElMessageBox } from 'element-plus'
import { VideoCamera, VideoPlay } from '@element-plus/icons-vue'

const videos = ref([])
const loading = ref(false)
const dialogVisible = ref(false)
const isEdit = ref(false)
const submitting = ref(false)

const form = ref({
  title: '',
  category: '瑜伽',
  difficulty: 'beginner',
  duration: 1200,
  cover: '',
  video_url: '',
  description: '',
  status: 1
})

const fetchVideos = async () => {
  loading.value = true
  try {
    const res = await axios.get('/api/video-courses')
    videos.value = res.data.data
  } catch (e) { ElMessage.error('加载失败') }
  loading.value = false
}

const difficultyLabel = (d) => ({ beginner: '入门', intermediate: '进阶', advanced: '挑战' }[d] || d)
const difficultyType = (d) => ({ beginner: 'success', intermediate: 'warning', advanced: 'danger' }[d] || 'info')

const openAdd = () => {
  isEdit.value = false
  form.value = { title: '', category: '瑜伽', difficulty: 'beginner', duration: 1200, status: 1 }
  dialogVisible.value = true
}

const handleEdit = (row) => {
  isEdit.value = true
  form.value = { ...row }
  dialogVisible.value = true
}

const saveVideo = async () => {
  submitting.value = true
  try {
    await axios.post('/api/video-courses', form.value)
    ElMessage.success('发布成功')
    dialogVisible.value = false
    fetchVideos()
  } catch (e) { ElMessage.error('保存失败') }
  submitting.value = false
}

const handleDelete = (row) => {
  ElMessageBox.confirm('确认下架并删除该课程吗？', '提示').then(async () => {
    await axios.delete(`/api/video-courses/${row.id}`)
    ElMessage.success('已删除')
    fetchVideos()
  })
}

onMounted(fetchVideos)
</script>

<style scoped>
.practice-manage-container { padding: 32px; background: #f9f9f9; min-height: 100vh; }
.page-header-v2 { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 32px; }
.title-v3 { font-family: "Serif", serif; font-size: 28px; color: #332D2B; margin-bottom: 8px; }
.add-btn { height: 44px; padding: 0 24px; font-weight: 700; background: #8E54E9; border: none; }
.table-card { background: white; border-radius: 20px; padding: 24px; box-shadow: 0 10px 30px rgba(0,0,0,0.03); }
.video-info-cell { display: flex; align-items: center; gap: 16px; }
.video-cover { width: 100px; height: 60px; border-radius: 12px; flex-shrink: 0; background: #332D2B; }
.name { font-weight: 700; color: #332D2B; margin-bottom: 8px; }
</style>
