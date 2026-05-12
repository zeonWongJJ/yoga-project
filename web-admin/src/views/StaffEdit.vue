<template>
  <div class="staff-edit-page animate__animated animate__fadeIn">
    <!-- 1. 顶部操作栏 -->
    <div class="page-header-v2">
      <div class="header-info">
        <el-button link @click="goBack" class="back-btn">
          <el-icon><ArrowLeftBold /></el-icon> <span>返回列表</span>
        </el-button>
        <h2 class="title-v3">{{ isEdit ? '编辑员工档案' : '录入新员工' }}</h2>
        <p class="subtitle">数字化管理您的团队成员与教练资源</p>
      </div>
      <div class="header-actions">
        <el-button @click="goBack" round>取消</el-button>
        <el-button type="primary" class="save-btn" @click="handleSubmit" :loading="submitting" round>
          {{ isEdit ? '保存更新' : '确认录入' }}
        </el-button>
      </div>
    </div>

    <div class="main-content-v6">
      <el-form 
        ref="formRef" 
        :model="form" 
        :rules="rules" 
        label-position="top"
        v-loading="loading"
        class="v6-styled-form"
      >
        <el-row :gutter="32">
          <!-- 左侧：基础信息 -->
          <el-col :span="16">
            <div class="glass-card section-card">
              <div class="section-title">
                <el-icon><User /></el-icon> <span>核心基础信息</span>
              </div>
              
              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="姓名" prop="name">
                    <el-input v-model="form.name" placeholder="请输入员工真实姓名" maxlength="20" class="v6-input" />
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="手机号码" prop="phone">
                    <el-input 
                      v-model="form.phone" 
                      placeholder="请输入11位手机号" 
                      maxlength="11"
                      :disabled="isEdit"
                      class="v6-input"
                    />
                  </el-form-item>
                </el-col>
              </el-row>

              <el-row :gutter="20">
                <el-col :span="12">
                  <el-form-item label="性别" prop="gender">
                    <el-radio-group v-model="form.gender" class="v6-radio-group">
                      <el-radio-button label="female">女性</el-radio-button>
                      <el-radio-button label="male">男性</el-radio-button>
                    </el-radio-group>
                  </el-form-item>
                </el-col>
                <el-col :span="12">
                  <el-form-item label="灵气评分 / 专业度" prop="rating">
                    <el-rate v-model="form.rating" :colors="['#EF8D65', '#EF8D65', '#EF8D65']" />
                    <span class="rate-text">V6 智策权重</span>
                  </el-form-item>
                </el-col>
              </el-row>

              <el-form-item label="角色授权" prop="roles">
                <div class="role-tags">
                  <el-checkbox-group v-model="form.roles" class="v6-checkbox-group">
                    <el-checkbox label="manager" border>店长管理</el-checkbox>
                    <el-checkbox label="teacher" border>上课老师</el-checkbox>
                    <el-checkbox label="receptionist" border>前台客服</el-checkbox>
                    <el-checkbox label="sales" border>课程销售</el-checkbox>
                  </el-checkbox-group>
                </div>
              </el-form-item>
            </div>

            <!-- 老师信息卡片 -->
            <transition name="el-zoom-in-top">
              <div v-if="isTeacher" class="glass-card section-card teacher-section">
                <div class="section-title">
                  <el-icon><Reading /></el-icon> <span>专业教练档案</span>
                </div>

                <el-row :gutter="20">
                  <el-col :span="12">
                    <el-form-item label="教学类型" prop="teacher_types">
                      <el-checkbox-group v-model="form.teacher_types" class="v6-checkbox-group">
                        <el-checkbox label="group" border>团课教练</el-checkbox>
                        <el-checkbox label="private" border>私教教练</el-checkbox>
                      </el-checkbox-group>
                    </el-form-item>
                  </el-col>
                  <el-col :span="12">
                    <el-form-item label="教学年限" prop="teaching_years">
                      <el-input-number 
                        v-model="form.teaching_years" 
                        :min="0" :max="50" 
                        controls-position="right"
                        class="v6-number"
                      />
                      <span class="unit-text">年经验</span>
                    </el-form-item>
                  </el-col>
                </el-row>

                <el-form-item label="擅长领域 (标签化描述)" prop="expertise">
                  <el-input 
                    v-model="form.expertise" 
                    placeholder="例如：哈他瑜伽、流瑜伽、产后修复..."
                    class="v6-input"
                  />
                </el-form-item>

                <el-form-item label="教练个人简介" prop="bio">
                  <el-input 
                    v-model="form.bio" 
                    type="textarea"
                    :rows="4"
                    placeholder="请输入老师专业资质、教学风格等详细描述"
                    maxlength="500"
                    show-word-limit
                    class="v6-textarea"
                  />
                </el-form-item>
              </div>
            </transition>
          </el-col>

          <!-- 右侧：头像与状态 -->
          <el-col :span="8">
            <div class="glass-card avatar-card">
              <div class="section-title">
                <el-icon><Picture /></el-icon> <span>形象展示</span>
              </div>
              
              <div class="v6-avatar-uploader-container">
                <el-upload
                  class="v6-avatar-uploader"
                  action="/api/staff/upload-avatar"
                  name="avatar"
                  :show-file-list="false"
                  :on-success="handleAvatarSuccess"
                  :before-upload="beforeAvatarUpload"
                  accept="image/*"
                >
                  <div class="avatar-wrapper" :class="{ 'has-img': form.avatar }">
                    <img v-if="form.avatar" :src="form.avatar" class="avatar-img" />
                    <div v-else class="upload-placeholder">
                      <el-icon class="plus-icon"><Plus /></el-icon>
                      <span>上传头像</span>
                    </div>
                    <div class="hover-mask">
                      <el-icon><Camera /></el-icon>
                      <span>更换照片</span>
                    </div>
                  </div>
                </el-upload>
                <div class="avatar-info">
                  <p>推荐尺寸 800x800, 小于 2MB</p>
                  <p class="status-tip">此形象将展示在用户端老师名录中</p>
                </div>
              </div>

              <el-divider />

              <div class="quick-status" v-if="isEdit && isPrivateTeacher">
                <div class="status-item">
                  <span class="label">作息管理</span>
                  <el-button type="primary" link @click="goToSchedule">
                    去设置 <el-icon><ArrowRight /></el-icon>
                  </el-button>
                </div>
              </div>
            </div>
          </el-col>
        </el-row>
      </el-form>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, watch } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import { ArrowLeftBold, Plus, User, Reading, Picture, Camera, ArrowRight } from '@element-plus/icons-vue'
import axios from 'axios'

const router = useRouter()
const route = useRoute()
const formRef = ref(null)
const loading = ref(false)
const submitting = ref(false)

const isEdit = computed(() => !!route.params.id)

const form = ref({
  name: '',
  avatar: '',
  phone: '',
  gender: 'female',
  roles: [],
  teacher_types: [],
  teaching_years: null,
  expertise: '',
  bio: '',
  rating: 5
})

const isTeacher = computed(() => form.value.roles.includes('teacher'))
const isPrivateTeacher = computed(() => form.value.roles.includes('teacher') && form.value.teacher_types?.includes('private'))

watch(() => form.value.roles, (newRoles) => {
  if (!newRoles.includes('teacher')) {
    form.value.teacher_types = []
    form.value.teaching_years = null
    form.value.expertise = ''
    form.value.bio = ''
  }
})

const beforeAvatarUpload = (file) => {
  const isImage = file.type.startsWith('image/')
  const isLt2M = file.size / 1024 / 1024 < 2
  if (!isImage) return ElMessage.error('只能上传图片文件!')
  if (!isLt2M) return ElMessage.error('图片大小不能超过 2MB!')
  return true
}

const handleAvatarSuccess = (response) => {
  if (response.success) {
    form.value.avatar = response.data.avatar
    ElMessage.success('头像上传成功')
  } else {
    ElMessage.error(response.error || '上传失败')
  }
}

const validatePhone = (rule, value, callback) => {
  if (!value) callback(new Error('请输入手机号码'))
  else if (!/^1[3-9]\d{9}$/.test(value)) callback(new Error('请输入有效的11位手机号码'))
  else callback()
}

const rules = {
  name: [{ required: true, message: '请输入姓名', trigger: 'blur' }],
  phone: [{ required: true, validator: validatePhone, trigger: 'blur' }],
  roles: [{ required: true, message: '请至少选择一个角色', trigger: 'change' }]
}

const goBack = () => router.push('/staff')
const goToSchedule = () => router.push(`/staff/schedule/${route.params.id}`)

const fetchStaffDetail = async () => {
  if (!isEdit.value) return
  loading.value = true
  try {
    const res = await axios.get(`/api/staff/${route.params.id}`)
    if (res.data.success) {
      const data = res.data.data
      form.value = { 
        ...data, 
        roles: data.roles || [],
        teacher_types: data.teacher_types || [],
        rating: data.rating || 5 
      }
    }
  } catch (err) {
    ElMessage.error('获取员工信息失败')
    goBack()
  }
  loading.value = false
}

const handleSubmit = async () => {
  try {
    await formRef.value.validate()
  } catch {
    return ElMessage.warning('请完善表单信息')
  }
  submitting.value = true
  try {
    const data = { ...form.value }
    if (isEdit.value) await axios.put(`/api/staff/${route.params.id}`, data)
    else await axios.post('/api/staff', { store_id: 1, ...data })
    ElMessage.success(isEdit.value ? '更新成功' : '创建成功')
    goBack()
  } catch (err) {
    ElMessage.error(err.response?.data?.error || err.message)
  }
  submitting.value = false
}

onMounted(fetchStaffDetail)
</script>

<style scoped>
.staff-edit-page {
  padding: 40px; /* 💡 增加整体边距，解决挤压感 */
  max-width: 1200px;
  margin: 0 auto;
}

.page-header-v2 {
  margin-bottom: 40px;
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
}

.back-btn {
  margin-bottom: 12px;
  padding: 0;
  color: var(--text-very-light);
}

.title-v3 {
  font-size: 28px;
  font-weight: 900;
  color: var(--text-main);
  margin: 0;
}

.subtitle {
  font-size: 14px;
  color: var(--text-very-light);
  margin-top: 8px;
}

.header-actions {
  display: flex;
  gap: 12px;
  padding-top: 20px;
}

.main-content-v6 {
  margin-top: 0;
}

.section-card {
  padding: 32px;
  margin-bottom: 32px;
  border-radius: 24px;
}

.section-title {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 32px;
  font-size: 18px;
  font-weight: 900;
  color: #332D2B;
}

.section-title .el-icon {
  color: var(--p-orange);
}

.rate-text {
  font-size: 12px;
  color: #B5B0AE;
  margin-left: 12px;
}

.unit-text {
  margin-left: 12px;
  color: #7A7471;
  font-size: 14px;
}

/* 头像上传器重构 */
.v6-avatar-uploader-container {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 20px 0;
}

.v6-avatar-uploader {
  margin-bottom: 20px;
}

.avatar-wrapper {
  width: 160px;
  height: 160px;
  border-radius: 40px;
  background: #F7F7F7;
  border: 2px dashed #E0D7D3;
  position: relative;
  overflow: hidden;
  cursor: pointer;
  transition: all 0.4s cubic-bezier(0.4, 0, 0.2, 1);
}

.avatar-wrapper:hover {
  border-color: var(--p-orange);
  transform: translateY(-4px);
  box-shadow: 0 12px 24px rgba(239, 141, 101, 0.15);
}

.avatar-wrapper.has-img {
  border-style: solid;
}

.avatar-img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.upload-placeholder {
  height: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  color: #B5B0AE;
  gap: 8px;
}

.plus-icon {
  font-size: 32px;
}

.hover-mask {
  position: absolute;
  inset: 0;
  background: rgba(0, 0, 0, 0.4);
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  color: #fff;
  opacity: 0;
  transition: opacity 0.3s;
  gap: 8px;
}

.avatar-wrapper:hover .hover-mask {
  opacity: 1;
}

.avatar-info {
  text-align: center;
}

.avatar-info p {
  font-size: 12px;
  color: #B5B0AE;
  margin: 4px 0;
}

.avatar-info .status-tip {
  color: var(--p-orange);
  font-weight: bold;
}

/* V6 表单样式定制：强制覆盖 Element 默认蓝色 */
.v6-styled-form {
  --el-color-primary: #ef8d65;
  --el-color-primary-light-3: #f5af93;
  --el-color-primary-light-5: #f9c7b2;
  --el-color-primary-light-7: #fbd9cc;
  --el-color-primary-light-8: #fde6dd;
  --el-color-primary-light-9: #fef2ee;
}

.v6-styled-form :deep(.el-form-item__label) {
  font-weight: 800;
  color: #7A7471;
  padding-bottom: 8px !important;
  display: flex;
  align-items: center;
}

/* 🌟 核心修复：前缀小红点样式优化 */
.v6-styled-form :deep(.el-form-item.is-required:not(.is-no-asterisk) > .el-form-item__label::before) {
  color: #ef8d65;
  margin-right: 4px;
}

.v6-input :deep(.el-input__wrapper),
.v6-textarea :deep(.el-textarea__inner),
.v6-number :deep(.el-input__wrapper) {
  background: #FDFBF9;
  border: 1px solid #F0EBE8;
  border-radius: 12px;
  box-shadow: none !important;
  transition: all 0.3s;
  padding: 8px 15px;
}

.v6-input :deep(.el-input__wrapper.is-focus),
.v6-textarea :deep(.el-textarea__inner:focus) {
  border-color: #ef8d65 !important;
  background: #fff;
  box-shadow: 0 0 0 1px #ef8d65 inset !important;
}

/* Checkbox 深度美化 */
.v6-checkbox-group :deep(.el-checkbox.is-bordered) {
  border-radius: 14px;
  margin-right: 12px;
  margin-bottom: 12px;
  height: 44px;
  border: 1px solid #F0EBE8;
  background: #FDFBF9;
  transition: all 0.3s;
}

.v6-checkbox-group :deep(.el-checkbox.is-bordered.is-checked) {
  background: #fef2ee !important;
  border-color: #ef8d65 !important;
}

.v6-checkbox-group :deep(.el-checkbox__inner) {
  border-radius: 4px;
}

/* Radio Button 深度美化 */
.v6-radio-group :deep(.el-radio-button__inner) {
  border-radius: 14px !important;
  margin-right: 12px;
  padding: 10px 24px;
  font-weight: 700;
  border: 1px solid #F0EBE8 !important;
  background: #FDFBF9;
  color: #7A7471;
  box-shadow: none !important;
  transition: all 0.3s;
}

.v6-radio-group :deep(.el-radio-button__original-radio:checked + .el-radio-button__inner) {
  background: #ef8d65 !important;
  border-color: #ef8d65 !important;
  color: #fff !important;
  box-shadow: 0 4px 12px rgba(239, 141, 101, 0.2) !important;
}

/* 灵气评分样式覆盖 */
.v6-styled-form :deep(.el-rate__item .el-rate__icon) {
  font-size: 20px;
}

.quick-status .status-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 12px 0;
}

.quick-status .label {
  font-weight: bold;
  color: #332D2B;
}
</style>