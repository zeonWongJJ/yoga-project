<template>
  <div class="dynamics-edit-v6">
    <!-- 顶部导航 -->
    <div class="edit-header">
      <div class="left">
        <el-button link @click="router.back()" class="back-btn">
          <el-icon><ArrowLeftBold /></el-icon> 返回动态列表
        </el-button>
        <h2 class="page-title">{{ id ? '编辑动态内容' : '创作新动态' }}</h2>
      </div>
      <div class="right">
        <el-button @click="router.back()" round>取消</el-button>
        <el-button type="primary" :loading="submitting" @click="handleSave" round class="v6-save-btn">
          {{ id ? '更新并发布' : '立即公开发布' }}
        </el-button>
      </div>
    </div>

    <div class="edit-main-layout">
      <!-- 左侧：基础信息配置 -->
      <main class="form-pane glass-card">
        <el-form :model="form" label-position="top">
          <section class="form-section">
            <div class="section-h">内容核心</div>
            <el-form-item label="标题 (摘要)" required>
              <el-input v-model="form.title" placeholder="输入吸引人的标题..." maxlength="50" show-word-limit />
            </el-form-item>
            <el-form-item label="正文内容" required>
              <el-input v-model="form.content" type="textarea" :rows="10" placeholder="分享今天的精彩瑜伽瞬间..." />
            </el-form-item>
          </section>

          <section class="form-section">
            <div class="section-h">属性扩展</div>
            <div class="flex-grid">
              <el-form-item label="内容类型" class="flex-1">
                <el-radio-group v-model="form.type" size="large">
                  <el-radio-button :label="1">图文</el-radio-button>
                  <el-radio-button :label="2">短视频</el-radio-button>
                </el-radio-group>
              </el-form-item>
              <el-form-item label="发布位置" class="flex-1">
                <el-input v-model="form.location" placeholder="如：浦东旗舰店">
                   <template #prefix><el-icon><Location /></el-icon></template>
                </el-input>
              </el-form-item>
            </div>
          </section>

          <!-- 预留扩展位 -->
          <section class="form-section coming-soon">
            <div class="section-h">高级设置 (开发中)</div>
            <div class="placeholder-grid">
               <div class="p-box">关联课程 / 商品</div>
               <div class="p-box">互动权限控制</div>
            </div>
          </section>
        </el-form>
      </main>

      <!-- 右侧：多媒体上传与预览 -->
      <aside class="media-pane">
        <div class="v6-card media-uploader-box">
           <div class="section-h">媒体资源中心</div>
           
           <!-- 图文上传区 -->
           <div v-if="form.type === 1" class="image-uploader-v6">
              <label class="u-label">上传图片 (最多6张)</label>
              <el-upload
                action="/api/upload/single"
                list-type="picture-card"
                :file-list="fileList"
                :on-preview="handlePictureCardPreview"
                :on-success="handleUploadSuccess"
                :on-remove="handleRemove"
                multiple
                :limit="6"
                class="v6-upload-grid"
              >
                <el-icon><Plus /></el-icon>
              </el-upload>
           </div>

           <!-- 视频上传区 -->
           <div v-else class="video-uploader-v6">
              <label class="u-label">上传动态视频</label>
              <el-upload
                class="v6-video-uploader"
                action="/api/upload/single"
                :show-file-list="false"
                :on-success="handleVideoSuccess"
                :before-upload="() => uploading = true"
                v-loading="uploading"
              >
                <div v-if="form.video_url" class="v-preview-box">
                   <video :src="getFullUrl(form.video_url)" class="v-file"></video>
                   <div class="v-overlay">点击更换视频</div>
                </div>
                <div v-else class="v-placeholder">
                   <el-icon class="icon"><VideoPlay /></el-icon>
                   <p>点击选择视频文件</p>
                   <span>100MB 以内，支持 mp4/mov</span>
                </div>
              </el-upload>
           </div>

           <div class="preview-tip">
             <el-icon><InfoFilled /></el-icon>
             <span>上传的内容将实时同步至移动端动态频道</span>
           </div>
        </div>
      </aside>
    </div>

    <!-- 🌟 图片放大预览弹窗 -->
    <el-dialog v-model="previewVisible" class="v6-preview-dialog">
      <img w-full :src="previewImage" alt="Preview Image" class="v6-preview-img" />
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { ArrowLeftBold, Plus, VideoPlay, Location, InfoFilled } from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import axios from 'axios'

const router = useRouter()
const route = useRoute()
const id = route.params.id

const submitting = ref(false)
const uploading = ref(false)
const previewVisible = ref(false)
const previewImage = ref('')
const form = ref({ type: 1, title: '', content: '', images: [], video_url: '', location: '', status: 1, store_id: 1 })
const fileList = ref([])

const getFullUrl = (url) => {
  if (!url) return ''
  if (url.startsWith('http')) return url
  return `${window.location.origin.replace(':5173', ':3000')}${url}`
}

onMounted(async () => {
  if (id) {
    try {
      const res = await axios.get(`/api/dynamics/${id}`)
      if (res.data.success) {
        const data = res.data.data
        form.value = { ...data, type: parseInt(data.type) }
        if (data.images) {
           const imgs = Array.isArray(data.images) ? data.images : (typeof data.images === 'string' ? JSON.parse(data.images) : [])
           form.value.images = imgs
           fileList.value = imgs.map(url => ({ 
             url: url.startsWith('http') ? url : getFullUrl(url), 
             rawUrl: url 
           }))
        }
      }
    } catch (e) { ElMessage.error('获取动态详情失败') }
  }
})

const handlePictureCardPreview = (file) => {
  previewImage.value = file.url
  previewVisible.value = true
}

const handleUploadSuccess = (res) => {
  if (res.success) {
    const url = res.data.data?.url || res.data.url
    form.value.images.push(url)
    fileList.value.push({ url: getFullUrl(url), rawUrl: url })
  }
}

const handleRemove = (file) => {
  const url = file.rawUrl
  form.value.images = form.value.images.filter(i => i !== url)
  fileList.value = fileList.value.filter(i => i.rawUrl !== url)
}

const handleVideoSuccess = (res) => {
  uploading.value = false
  if (res.success) {
    form.value.video_url = res.data.url
    ElMessage.success('视频上传成功')
  }
}

const handleSave = async () => {
  if (!form.value.title || !form.value.content) return ElMessage.warning('请填写必填信息')
  submitting.value = true
  try {
    const payload = { ...form.value }
    if (payload.type === 1) payload.images = JSON.stringify(form.value.images)
    
    if (id) {
      await axios.put(`/api/dynamics/${id}`, payload)
      ElMessage.success('已保存更新')
    } else {
      await axios.post('/api/dynamics', payload)
      ElMessage.success('发布成功')
    }
    router.push('/dynamics')
  } catch (e) { ElMessage.error('保存失败') }
  finally { submitting.value = false }
}
</script>

<style scoped>
.dynamics-edit-v6 { padding: 40px; background: #FCFAF7; min-height: 100vh; }
.edit-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 40px; }
.edit-header .left { display: flex; align-items: center; gap: 24px; }
.back-btn { font-size: 16px; font-weight: 800; color: #332D2B; }
.page-title { font-size: 28px; font-weight: 900; margin: 0; }
.v6-save-btn { background: #332D2B !important; border: none !important; padding: 0 40px !important; }

.edit-main-layout { display: grid; grid-template-columns: 1fr 420px; gap: 40px; align-items: start; max-width: 1400px; margin: 0 auto; }

.form-pane { padding: 40px; }
.form-section { margin-bottom: 40px; }
.section-h { font-size: 16px; font-weight: 900; color: #EF8D65; margin-bottom: 25px; border-left: 5px solid #EF8D65; padding-left: 15px; }
.flex-grid { display: flex; gap: 30px; }
.flex-1 { flex: 1; }

.placeholder-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 20px; }
.p-box { background: #FDFBF9; border: 1px dashed #E5E0DD; padding: 30px; border-radius: 20px; text-align: center; color: #B5B0AE; font-size: 14px; }

.media-uploader-box { padding: 30px; position: sticky; top: 40px; }
.u-label { display: block; font-size: 14px; font-weight: 800; color: #7A7471; margin-bottom: 15px; }

.v6-upload-grid :deep(.el-upload--picture-card) { border-radius: 20px; border: 2px dashed #E5E0DD; background: #FDFBF9; }
.v6-upload-grid :deep(.el-upload-list__item) { border-radius: 20px; }

.v-placeholder { height: 240px; border: 2px dashed #E5E0DD; border-radius: 24px; background: #FDFBF9; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 10px; cursor: pointer; transition: 0.3s; }
.v-placeholder:hover { border-color: #EF8D65; background: #FDF6F2; }
.v-placeholder .icon { font-size: 40px; color: #EF8D65; }
.v-placeholder p { margin: 0; font-weight: 800; color: #332D2B; }
.v-placeholder span { font-size: 12px; color: #B5B0AE; }

.v-preview-box { height: 240px; border-radius: 24px; overflow: hidden; position: relative; background: black; }
.v-file { width: 100%; height: 100%; object-fit: contain; }
.v-overlay { position: absolute; inset: 0; background: rgba(0,0,0,0.4); color: white; display: flex; align-items: center; justify-content: center; opacity: 0; transition: 0.3s; cursor: pointer; }
.v-preview-box:hover .v-overlay { opacity: 1; }

.preview-tip { margin-top: 30px; padding: 20px; background: #FDF6F2; border-radius: 20px; display: flex; gap: 12px; align-items: center; color: #D77A55; font-size: 13px; font-weight: 600; line-height: 1.5; }

.v6-preview-dialog :deep(.el-dialog__header) { display: none; }
.v6-preview-dialog :deep(.el-dialog__body) { padding: 0; background: transparent; }
.v6-preview-img { width: 100%; border-radius: 20px; display: block; }

.glass-card { background: rgba(255, 255, 255, 0.95); backdrop-filter: blur(30px); border: 1px solid rgba(255, 255, 255, 0.8); border-radius: 32px; box-shadow: 0 10px 40px rgba(0, 0, 0, 0.03); }
.v6-card { background: white; border-radius: 32px; border: 1px solid #F0EBE8; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
</style>
