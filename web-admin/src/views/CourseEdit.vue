<template>
  <div class="course-edit-container">
    <div class="page-header-v2">
      <div class="header-left">
        <el-button link @click="router.push('/courses')" class="back-btn">
          <el-icon><ArrowLeft /></el-icon> <span>返回列表</span>
        </el-button>
        <h2 class="title-v3">{{ isEdit ? '编辑课程详情' : '开发新课程' }}</h2>
      </div>
      <div class="header-right">
        <el-button round @click="router.push('/courses')">取消</el-button>
        <el-button type="primary" round class="save-btn-v6" @click="handleSubmit" :loading="saving">
          <el-icon><CircleCheck /></el-icon> <span>发布更改</span>
        </el-button>
      </div>
    </div>

    <div class="v6-edit-layout">
      <!-- 主表单区：采用 Tabs 结构 -->
      <div class="main-form-content">
        <el-tabs v-model="activeTab" class="v6-standard-tabs">
          
          <!-- Tab 1: 基础定义 -->
          <el-tab-pane name="basic">
            <template #label>
              <span class="tab-label-custom"><el-icon><InfoFilled /></el-icon> 基础定义</span>
            </template>
            <div class="tab-body-card">
              <el-form :model="form" label-position="top">
                <el-row :gutter="24">
                  <el-col :span="16">
                    <el-form-item label="课程全称" required>
                      <el-input v-model="form.name" placeholder="请输入课程全称" size="large" />
                    </el-form-item>
                  </el-col>
                  <el-col :span="8">
                    <el-form-item label="标识颜色">
                      <div class="color-picker-v6">
                        <el-color-picker v-model="form.color" :predefine="['#EF8D65', '#4facfe', '#66bb6a', '#ffa726', '#f78fb3']" />
                        <code class="color-code">{{ form.color }}</code>
                      </div>
                    </el-form-item>
                  </el-col>
                </el-row>

                <el-row :gutter="24">
                  <el-col :span="8">
                    <el-form-item label="课程分类" required>
                      <el-select v-model="form.category_id" style="width:100%" size="large">
                        <el-option v-for="cat in categories" :key="cat.id" :label="cat.name" :value="cat.id" />
                      </el-select>
                    </el-form-item>
                  </el-col>
                  <el-col :span="8">
                    <el-form-item label="授课老师">
                      <el-select v-model="form.teacher_id" style="width:100%" size="large">
                        <el-option v-for="t in teachers" :key="t.id" :label="t.name" :value="t.id" />
                      </el-select>
                    </el-form-item>
                  </el-col>
                  <el-col :span="8">
                    <el-form-item label="课程时长 (min)">
                      <el-input-number v-model="form.duration" :min="1" :step="15" style="width:100%" size="large" />
                    </el-form-item>
                  </el-col>
                </el-row>

                <el-form-item label="课程图文简介">
                  <el-input v-model="form.description" type="textarea" :rows="10" placeholder="向会员介绍本课程的详细内容..." />
                </el-form-item>
              </el-form>
            </div>
          </el-tab-pane>

          <!-- Tab 2: 规则策略 -->
          <el-tab-pane name="rules">
            <template #label>
              <span class="tab-label-custom"><el-icon><Setting /></el-icon> 规则策略</span>
            </template>
            <div class="tab-body-card">
              <el-form :model="form" label-position="top">
                <el-row :gutter="40">
                  <el-col :span="12">
                    <div class="sub-section-v2">
                      <h4 class="sub-title">预约控制 (Control)</h4>
                      <el-form-item label="自主签到开关" class="v6-switch-item">
                        <el-switch v-model="form.auto_check_in" :active-value="1" :inactive-value="0" active-text="开启签到" />
                      </el-form-item>
                      <el-form-item label="允许自主取消" class="v6-switch-item">
                        <el-switch v-model="form.allow_cancel" :active-value="1" :inactive-value="0" active-text="支持取消" />
                      </el-form-item>
                      <el-form-item label="最晚取消时间限制 (分钟)" v-if="form.allow_cancel">
                        <el-input-number v-model="form.cancel_before_min" :min="0" style="width:100%" size="large" />
                      </el-form-item>
                    </div>
                  </el-col>
                  <el-col :span="12">
                    <div class="sub-section-v2">
                      <h4 class="sub-title">人数约束 (Threshold)</h4>
                      <el-form-item label="最大容纳人数">
                        <el-input-number v-model="form.capacity" :min="1" style="width:100%" size="large" />
                      </el-form-item>
                      <el-form-item label="最少开课人数">
                        <el-input-number v-model="form.min_people" :min="1" style="width:100%" size="large" />
                      </el-form-item>
                      <el-form-item label="自动熔断机制">
                        <el-switch v-model="form.auto_cancel" :active-value="1" :inactive-value="0" active-text="人数不足自动撤课" />
                      </el-form-item>
                    </div>
                  </el-col>
                </el-row>
              </el-form>
            </div>
          </el-tab-pane>

          <!-- Tab 3: 适用会员卡 (分类紧凑布局) -->
          <el-tab-pane name="access">
            <template #label>
              <span class="tab-label-custom"><el-icon><Ticket /></el-icon> 适用会员卡</span>
            </template>
            <div class="tab-body-card">
              <div class="access-header-v4">
                <div class="h-left">
                  <p class="h-desc">勾选以下卡项，允许持有该卡模板的会员预约本课程。</p>
                  <div class="h-count">已选中 <b>{{ form.allowed_cards.length }}</b> 个模板</div>
                </div>
                <el-input v-model="cardSearch" placeholder="筛选卡项名称..." prefix-icon="Search" clearable style="width: 260px" />
              </div>

              <div class="card-grouped-scroller">
                <el-scrollbar max-height="500px">
                  <div v-for="(group, type) in groupedCards" :key="type" class="v6-card-group-block">
                    <div class="group-header">
                      <div class="g-title">
                        <i class="g-indicator" :class="type"></i>
                        <span>{{ getCardTypeLabel(type) }}</span>
                        <small>({{ group.length }})</small>
                      </div>
                      <el-button link size="small" @click="toggleGroupSelection(group)">
                        {{ isGroupSelected(group) ? '全不选' : '本类全选' }}
                      </el-button>
                    </div>
                    <el-checkbox-group v-model="form.allowed_cards" class="v6-mini-grid">
                      <div v-for="card in group" :key="card.id" class="v6-mini-checkbox">
                        <el-checkbox :label="card.id">
                          <span class="mini-label" :title="card.name">{{ card.name }}</span>
                        </el-checkbox>
                      </div>
                    </el-checkbox-group>
                  </div>
                  <div v-if="Object.keys(groupedCards).length === 0" class="v6-empty-state">
                    <el-icon><Warning /></el-icon> <span>未搜索到匹配的会员卡</span>
                  </div>
                </el-scrollbar>
              </div>
            </div>
          </el-tab-pane>
        </el-tabs>
      </div>

      <!-- 右侧侧边栏 (Media & Meta) -->
      <div class="side-panel">
        <div class="side-sticky-box">
          <!-- 课程封面 (比例锁定，解决变形) -->
          <div class="v6-side-card">
            <h4 class="side-title">课程封面</h4>
            <div class="v6-aspect-box">
              <el-upload
                class="v6-full-uploader"
                action="/api/upload"
                :headers="uploadHeaders"
                :show-file-list="false"
                :on-success="handleLogoSuccess"
              >
                <div v-if="form.cover_image" class="v6-cover-preview">
                  <img :src="getFullUrl(form.cover_image)" class="img-fit" />
                  <div class="v6-cover-mask">更换图片</div>
                </div>
                <div v-else class="v6-cover-placeholder">
                  <div class="p-content">
                    <el-icon><Plus /></el-icon>
                    <span>上传海报</span>
                  </div>
                </div>
              </el-upload>
            </div>
            <p class="v6-tip">建议比例 4:3 (800x600)</p>
          </div>

          <!-- 难度评估 -->
          <div class="v6-side-card">
            <h4 class="side-title">难度评估</h4>
            <div class="difficulty-control">
              <el-rate v-model="form.difficulty" :max="5" />
              <span class="diff-text">{{ getDifficultyText(form.difficulty) }}</span>
            </div>
          </div>

          <!-- 摘要数据 -->
          <div class="v6-side-card meta-summary">
            <h4 class="side-title">配置摘要</h4>
            <div class="m-list">
              <div class="m-item"><label>时长</label><span>{{ form.duration }}m</span></div>
              <div class="m-item"><label>人数</label><span>{{ form.capacity }}人</span></div>
              <div class="m-item"><label>权限</label><span>{{ form.allowed_cards.length }}种卡</span></div>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import request from '../utils/request'
import { ElMessage } from 'element-plus'
import { ArrowLeft, CircleCheck, Ticket, InfoFilled, Plus, Setting, Search, Warning } from '@element-plus/icons-vue'

const route = useRoute()
const router = useRouter()
const isEdit = ref(false)
const saving = ref(false)
const activeTab = ref('basic')
const cardSearch = ref('')

const categories = ref([])
const teachers = ref([])
const cardTemplates = ref([])

const form = ref({ 
  id: null, category_id: 1, name: '', duration: 60, base_fee: 100, 
  teacher_id: null, description: '', allowed_cards: [], 
  difficulty: 3, capacity: 20, max_waiting_list: 5, color: '#EF8D65',
  cover_image: '', auto_check_in: 0, allow_cancel: 1, 
  cancel_before_min: 60, min_people: 2, auto_cancel: 1
})

const getCardTypeLabel = (type) => ({'count':'次数卡', 'value':'储值卡', 'duration':'期限卡'}[type] || '通用卡')
const getDifficultyText = (val) => ['入门', '简单', '中等', '进阶', '高难'][val-1] || '待定'

// 会员卡分类聚合逻辑
const groupedCards = computed(() => {
  const filtered = cardTemplates.value.filter(c => 
    (c.name || '').toLowerCase().includes(cardSearch.value.toLowerCase())
  )
  const groups = {}
  filtered.forEach(c => {
    const type = c.type || 'count'
    if (!groups[type]) groups[type] = []
    groups[type].push(c)
  })
  return groups
})

const isGroupSelected = (group) => group.every(c => form.value.allowed_cards.includes(c.id))
const toggleGroupSelection = (group) => {
  const ids = group.map(c => c.id)
  if (isGroupSelected(group)) {
    form.value.allowed_cards = form.value.allowed_cards.filter(id => !ids.includes(id))
  } else {
    const toAdd = ids.filter(id => !form.value.allowed_cards.includes(id))
    form.value.allowed_cards.push(...toAdd)
  }
}

const fetchCategories = async () => { try { const res = await request.get('/categories'); categories.value = res || [] } catch (e) {} }
const fetchTeachers = async () => { try { const res = await request.get('/staff', { params: { is_teacher: true } }); teachers.value = res || [] } catch (e) {} }
const fetchCardTemplates = async () => { try { const res = await request.get('/cards'); cardTemplates.value = res || [] } catch (e) {} }

const fetchDetail = async (id) => {
  try {
    const data = await request.get(`/courses/detail/${id}`)
    let allowed = data.allowed_cards
    if (typeof allowed === 'string') {
      try { allowed = JSON.parse(allowed) } catch (e) { allowed = [] }
    }
    form.value = { ...data, allowed_cards: allowed || [] }
  } catch (err) { ElMessage.error('获取详情失败') }
}

const uploadHeaders = {
  Authorization: `Bearer ${localStorage.getItem('v6_admin_token')}`,
  'X-Store-Id': localStorage.getItem('v6_current_store_id') || '1'
}

const getFullUrl = (url) => {
  if (!url) return ''
  if (url.startsWith('http')) return url
  return `${window.location.origin.replace(':5173', ':3000')}${url}`
}

const handleLogoSuccess = (response) => {
  if (response.success) {
    form.value.cover_image = response.url
    ElMessage.success('封面已同步')
  }
}

const handleSubmit = async () => {
  if (!form.value.name) return ElMessage.warning('课程名称必填')
  saving.value = true
  try {
    if (isEdit.value) await request.put(`/courses/${form.value.id}`, form.value)
    else await request.post('/courses', { ...form.value, store_id: 1 })
    ElMessage.success('课程信息已更新')
    router.push('/courses')
  } catch (e) { ElMessage.error('保存失败') }
  saving.value = false
}

onMounted(() => {
  fetchCategories(); fetchTeachers(); fetchCardTemplates()
  const id = route.params.id
  if (id) { isEdit.value = true; fetchDetail(id) }
})
</script>

<style scoped>
.course-edit-container { padding: 32px; background: #F8F9FA; min-height: 100vh; }

.page-header-v2 { display: flex; justify-content: space-between; align-items: center; margin-bottom: 32px; }
.header-left { display: flex; align-items: center; gap: 24px; }
.back-btn { color: #7A7471; font-weight: 600; }
.title-v3 { font-family: 'Playfair Display', serif; font-size: 32px; font-weight: 900; color: #332D2B; margin: 0; }
.save-btn-v6 { background: #EF8D65; border: none; padding: 0 40px; height: 52px; font-weight: 700; border-radius: 16px; }

.v6-edit-layout { display: grid; grid-template-columns: 1fr 340px; gap: 40px; align-items: start; }

/* Tabs 重塑 */
.main-form-content { background: white; border-radius: 40px; padding: 10px 40px 40px; border: 1px solid rgba(0,0,0,0.03); box-shadow: 0 15px 50px rgba(0,0,0,0.02); }
:deep(.v6-standard-tabs .el-tabs__item) { height: 70px; font-size: 16px; font-weight: 600; }
:deep(.v6-standard-tabs .el-tabs__active-bar) { background-color: #EF8D65; }
.tab-label-custom { display: flex; align-items: center; gap: 8px; }

.tab-body-card { padding-top: 10px; }
.color-picker-v6 { display: flex; align-items: center; gap: 12px; background: #FDF6F2; padding: 6px 16px; border-radius: 12px; }
.color-code { font-family: 'JetBrains Mono', monospace; font-size: 12px; color: #EF8D65; }

.sub-section-v2 { background: #F8F9FA; border-radius: 24px; padding: 32px; border: 1px solid #F0EEEB; }
.sub-title { font-size: 12px; color: #B5B0AE; margin-bottom: 24px; text-transform: uppercase; letter-spacing: 2px; }

/* 适用会员卡 - 分类紧凑布局 */
.access-header-v4 { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 30px; }
.h-desc { font-size: 14px; color: #7A7471; margin: 0 0 6px; }
.h-count { font-size: 12px; color: #EF8D65; font-weight: 700; }

.card-grouped-scroller { background: #FDF6F2; border-radius: 32px; padding: 32px; border: 1px solid rgba(239, 141, 101, 0.05); }
.v6-card-group-block { margin-bottom: 32px; }
.v6-card-group-block:last-child { margin-bottom: 0; }

.group-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 16px; border-bottom: 1px solid rgba(239, 141, 101, 0.1); padding-bottom: 8px; }
.g-title { display: flex; align-items: center; gap: 10px; font-size: 15px; font-weight: 800; color: #332D2B; }
.g-indicator { width: 6px; height: 6px; border-radius: 50%; }
.g-indicator.count { background: #0288D1; }
.g-indicator.value { background: #2E7D32; }
.g-indicator.duration { background: #EF6C00; }
.g-title small { font-size: 12px; color: #B5B0AE; font-weight: normal; margin-left: 4px; }

.v6-mini-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(180px, 1fr)); gap: 12px; }
.v6-mini-checkbox :deep(.el-checkbox) { 
  width: 100%; margin: 0; height: auto; display: flex; align-items: center; 
}
.mini-label { font-size: 13px; font-weight: 600; color: #555; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; max-width: 140px; display: inline-block; }

/* 侧边栏及封面修复 */
.side-sticky-box { position: sticky; top: 32px; display: flex; flex-direction: column; gap: 24px; }
.v6-side-card { background: white; border-radius: 32px; padding: 24px; border: 1px solid rgba(0,0,0,0.03); }
.side-title { font-size: 15px; font-weight: 900; color: #332D2B; margin-bottom: 16px; }

/* 关键修复：锁定 4:3 比例 */
.v6-aspect-box { 
  width: 100%; 
  aspect-ratio: 4 / 3; 
  background: #FDF6F2; 
  border-radius: 20px; 
  overflow: hidden; 
  border: 1px solid #F0EEEB;
  position: relative;
}
.v6-full-uploader { width: 100%; height: 100%; cursor: pointer; }
:deep(.el-upload), :deep(.el-upload-dragger) { width: 100%; height: 100%; border: none !important; background: transparent !important; }

.v6-cover-preview, .v6-cover-placeholder { width: 100%; height: 100%; position: relative; }
.img-fit { width: 100%; height: 100%; object-fit: cover; }
.v6-cover-mask { position: absolute; inset: 0; background: rgba(0,0,0,0.4); color: white; display: flex; align-items: center; justify-content: center; opacity: 0; transition: 0.3s; font-size: 12px; font-weight: bold; }
.v6-cover-preview:hover .v6-cover-mask { opacity: 1; }

.v6-cover-placeholder { display: flex; align-items: center; justify-content: center; }
.p-content { display: flex; flex-direction: column; align-items: center; color: #EF8D65; gap: 8px; }
.v6-tip { font-size: 11px; color: #B5B0AE; text-align: center; margin-top: 10px; }

.difficulty-control { display: flex; align-items: center; justify-content: space-between; }
.diff-text { font-size: 12px; font-weight: 800; color: #EF8D65; }

.m-list { display: grid; grid-template-columns: 1fr; gap: 10px; }
.m-item { display: flex; justify-content: space-between; padding: 10px 16px; background: #F8F9FA; border-radius: 12px; font-size: 13px; color: #7A7471; }
.m-item span { font-weight: 800; color: #332D2B; }
</style>
