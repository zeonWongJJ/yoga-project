<template>
  <div class="v6-page-container">
    <div class="v6-header-actions">
      <div class="title-group">
        <h2 class="v6-page-title">协议模板管理</h2>
        <p class="v6-page-subtitle">维护门店各类法律协议、会员契约及服务声明</p>
      </div>
      <el-button type="primary" :icon="Plus" class="v6-btn-publish" @click="handleEdit(null)">
        新增协议模板
      </el-button>
    </div>

    <!-- 🌟 协议列表：去盒子化沉浸式列表 -->
    <div v-loading="loading" class="v6-list-stage">
      <el-empty v-if="templates.length === 0" description="暂无协议模板，点击右上角创建" />
      
      <div v-for="t in templates" :key="t.id" class="v6-compact-item glass-island">
        <div class="item-main">
          <div class="item-info">
            <div class="info-top">
              <span class="v6-tag-mini" :class="t.type">{{ getTypeName(t.type) }}</span>
              <h3 class="item-title">{{ t.title }}</h3>
            </div>
            <p class="item-desc">{{ t.content.slice(0, 120) }}...</p>
          </div>
          
          <div class="item-meta">
            <div class="meta-unit">
              <span class="label">最后更新</span>
              <span class="value">{{ formatDate(t.updated_at || t.created_at) }}</span>
            </div>
          </div>

          <div class="item-ops">
            <el-button link class="v6-link-btn" @click="handleEdit(t)">
              <el-icon><Edit /></el-icon> 编辑
            </el-button>
            <div class="v-line"></div>
            <el-popconfirm title="确定删除此协议模板吗？" @confirm="handleDelete(t.id)">
              <template #reference>
                <el-button link class="v6-link-btn del" type="danger">
                  <el-icon><Delete /></el-icon> 删除
                </el-button>
              </template>
            </el-popconfirm>
          </div>
        </div>
      </div>
    </div>

    <!-- 🌟 编辑对话框：高级玻璃质感 -->
    <el-dialog 
      v-model="dialog.visible" 
      :title="dialog.isEdit ? '编辑协议模板' : '新增协议模板'" 
      width="700px" 
      class="v6-glass-dialog"
      destroy-on-close
    >
      <el-form :model="form" label-position="top" class="v6-standard-form">
        <el-row :gutter="24">
          <el-col :span="16">
            <el-form-item label="协议标题" required>
              <el-input v-model="form.title" placeholder="如：【太太之光】全周期会员入会协议" />
            </el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="协议类型" required>
              <el-select v-model="form.type" placeholder="请选择类型" class="w-full">
                <el-option label="入会协议" value="membership" />
                <el-option label="私教协议" value="personal_training" />
                <el-option label="工坊协议" value="workshop" />
                <el-option label="其他声明" value="other" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="协议正文内容" required>
          <el-input 
            v-model="form.content" 
            type="textarea" 
            :rows="12" 
            placeholder="请在此输入或粘贴详细的协议条款内容..." 
            class="v6-textarea-premium"
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button class="v6-btn-ghost" @click="dialog.visible = false">取 消</el-button>
          <el-button type="primary" class="v6-btn-publish" :loading="submitting" @click="handleSubmit">保 存 模 板</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { Plus, Edit, Delete } from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import request from '../utils/request'
import dayjs from 'dayjs'

const loading = ref(false)
const submitting = ref(false)
const templates = ref([])

const dialog = ref({ visible: false, isEdit: false })
const form = ref({ id: null, title: '', content: '', type: 'membership' })

const fetchTemplates = async () => {
  loading.value = true
  try {
    const res = await request.get('/agreements/templates')
    templates.value = res || []
  } finally {
    loading.value = false
  }
}

const handleEdit = (t) => {
  if (t) {
    form.value = { ...t }
    dialog.value.isEdit = true
  } else {
    form.value = { id: null, title: '', content: '', type: 'membership' }
    dialog.value.isEdit = false
  }
  dialog.value.visible = true
}

const handleSubmit = async () => {
  if (!form.value.title || !form.value.content) return ElMessage.warning('请填写完整信息')
  submitting.value = true
  try {
    if (form.value.id) {
      await request.put(`/agreements/templates/${form.value.id}`, form.value)
    } else {
      await request.post('/agreements/templates', form.value)
    }
    ElMessage.success('保存成功')
    dialog.value.visible = false
    fetchTemplates()
  } finally {
    submitting.value = false
  }
}

const handleDelete = async (id) => {
  try {
    await request.delete(`/agreements/templates/${id}`)
    ElMessage.success('已删除')
    fetchTemplates()
  } catch (e) {
    ElMessage.error('删除失败')
  }
}

const getTypeName = (type) => {
  const map = { membership: '入会协议', personal_training: '私教协议', workshop: '特色工坊', other: '其他' }
  return map[type] || '未知'
}

const formatDate = (d) => d ? dayjs(d).format('YYYY-MM-DD HH:mm') : '-'

onMounted(fetchTemplates)
</script>

<style scoped>
.v6-list-stage {
  display: flex;
  flex-direction: column;
  gap: 15px;
  margin-top: 30px;
  padding-bottom: 50px;
}

/* 🌟 紧凑列表项样式 */
.v6-compact-item {
  padding: 25px 35px;
  border-radius: 24px;
  transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
  background: rgba(255, 255, 255, 0.8) !important;
  backdrop-filter: blur(10px);
  border: 1px solid rgba(255, 255, 255, 0.3);
}

.v6-compact-item:hover {
  transform: translateX(10px);
  background: #fff !important;
  box-shadow: 0 15px 40px rgba(239, 141, 101, 0.08);
}

.item-main {
  display: flex;
  align-items: center;
  gap: 40px;
}

.item-info {
  flex: 1;
}

.info-top {
  display: flex;
  align-items: center;
  gap: 15px;
  margin-bottom: 8px;
}

.item-title {
  font-size: 18px;
  font-weight: 900;
  color: #332D2B;
  margin: 0;
}

.item-desc {
  font-size: 13px;
  color: #B5B0AE;
  line-height: 1.5;
  margin: 0;
  display: -webkit-box;
  -webkit-line-clamp: 1;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

/* 标签迷你版 */
.v6-tag-mini {
  padding: 4px 10px;
  border-radius: 6px;
  font-size: 11px;
  font-weight: 900;
  text-transform: uppercase;
}
.v6-tag-mini.membership { background: rgba(239, 141, 101, 0.1); color: #EF8D65; }
.v6-tag-mini.personal_training { background: rgba(85, 239, 196, 0.1); color: #00b894; }
.v6-tag-mini.workshop { background: rgba(162, 155, 254, 0.1); color: #6c5ce7; }
.v6-tag-mini.other { background: #F9F8F6; color: #B5B0AE; }

.item-meta {
  width: 150px;
  border-left: 1px solid #F0EEEB;
  padding-left: 30px;
}

.meta-unit {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.meta-unit .label { font-size: 11px; color: #B5B0AE; font-weight: bold; }
.meta-unit .value { font-size: 13px; color: #7A7471; font-weight: 800; }

.item-ops {
  display: flex;
  align-items: center;
  gap: 10px;
}

.v-line { width: 1px; height: 16px; background: #F0EEEB; }

.v6-link-btn {
  font-weight: 800;
  font-size: 14px;
  color: #EF8D65 !important;
}
.v6-link-btn.del { color: #FF7675 !important; }

/* 🌟 弹窗与表单补强 */
.v6-standard-form {
  --el-color-primary: #ef8d65;
}

.v6-standard-form :deep(.el-form-item__label) {
  font-weight: 800;
  color: #7A7471;
  padding-bottom: 12px !important;
}

.v6-standard-form :deep(.el-input__wrapper),
.v6-standard-form :deep(.el-textarea__inner) {
  background: #FDFBF9 !important;
  border: 1px solid #F0EBE8 !important;
  border-radius: 12px !important;
  box-shadow: none !important;
  padding: 12px 15px;
}

.v6-standard-form :deep(.el-input__wrapper.is-focus),
.v6-standard-form :deep(.el-textarea__inner:focus) {
  border-color: #ef8d65 !important;
  background: #fff !important;
}

.dialog-footer { display: flex; justify-content: center; gap: 20px; padding-top: 20px; }

/* 全局按钮对齐 */
.v6-btn-publish {
  border-radius: 100px;
  height: 46px;
  padding: 0 30px;
  font-weight: 900;
  background: #EF8D65 !important;
  border: none;
  box-shadow: 0 10px 20px rgba(239,141,101,0.2);
}

.v6-btn-ghost {
  border-radius: 100px;
  height: 46px;
  padding: 0 25px;
  border: 1.5px solid #F0EEEB;
  font-weight: bold;
  color: #B5B0AE;
}

.w-full { width: 100%; }
</style>
