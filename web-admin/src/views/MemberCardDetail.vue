<template>
  <div class="member-card-detail-container">
    <!-- 顶部导航 -->
    <div class="v5-header-action-bar">
      <el-button link @click="router.back()" class="back-btn">
        <el-icon><ArrowLeftBold /></el-icon> 会员卡列表
      </el-button>
      <div class="right-tools">
        <el-button round class="v5-secondary-btn">更多操作</el-button>
        <el-button type="primary" round class="v5-primary-btn" @click="openEditDialog">编辑/调账</el-button>
      </div>
    </div>

    <div class="detail-grid">
      <!-- 左侧：卡片形象与会员简报 -->
      <aside class="sidebar-card">
        <div class="visual-card-wrapper" :class="getCardTheme(card.card_type)">
          <div class="card-status-seal">{{ card.status === 1 ? '使用中' : '已失效' }}</div>
          <div class="card-content">
            <h4 class="card-name-text">{{ card.template_name }}</h4>
            <p class="card-type-text">{{ getCardTypeName(card.card_type) }}</p>
            <div class="card-balance-large">
              <template v-if="card.card_type === 'count'">{{ card.remaining_count ?? 0 }} <small>次</small></template>
              <template v-else-if="card.card_type === 'value'"><small>¥</small> {{ card.remaining_value ?? 0 }}</template>
              <template v-else><span class="num">∞</span> <small>天</small></template>
            </div>
          </div>
        </div>

        <div class="member-mini-profile">
          <div class="m-header">
            <el-avatar :size="48" :src="`https://api.dicebear.com/7.x/avataaars/svg?seed=${card.member_phone}`" />
            <div class="m-info">
              <span class="m-name">{{ card.member_name || '加载中...' }}</span>
              <span class="m-phone">{{ card.member_phone }}</span>
            </div>
          </div>
          <div class="m-stats">
            <div class="stat-item">
              <label>性别</label>
              <span>{{ card.member_gender === 'male' ? '男' : '女' }}</span>
            </div>
            <div class="stat-item">
              <label>状态</label>
              <el-tag size="small" :type="card.status === 1 ? 'success' : 'danger'" round>
                {{ card.status === 1 ? '正常' : '失效' }}
              </el-tag>
            </div>
          </div>
        </div>
      </aside>

      <!-- 右侧：详情参数与记录 -->
      <main class="main-info">
        <section class="info-section">
          <h3 class="section-title">会员卡核心信息</h3>
          <div class="v5-property-grid">
            <div class="p-item"><label>会员卡号</label><span>{{ card.id?.toString().padStart(12, '0') }}</span></div>
            <div class="p-item"><label>发卡时间</label><span>{{ formatDate(card.created_at) }}</span></div>
            <div class="p-item"><label>有效期至</label><span>{{ card.expire_date || '永久有效' }}</span></div>
            <div class="p-item">
              <label>当前余额</label>
              <span class="highlight">
                <template v-if="card.card_type === 'count'">{{ card.remaining_count ?? 0 }} 次</template>
                <template v-else-if="card.card_type === 'value'">¥{{ card.remaining_value ?? 0 }}</template>
                <template v-else>不限次数</template>
              </span>
            </div>
            <div class="p-item"><label>实收金额</label><span>¥{{ card.base_price || 0 }}</span></div>
            <div class="p-item"><label>推荐办卡人</label><span>-</span></div>
          </div>
          <div class="v5-note-box">
            <label>备注说明</label>
            <p>{{ card.notes || '暂无备注信息' }}</p>
          </div>
        </section>

        <section class="tabs-section">
          <el-tabs v-model="activeTab" class="v5-tabs">
            <el-tab-pane label="资产变更记录" name="history">
              <el-table :data="history" size="small" class="record-table">
                <el-table-column prop="created_at" label="变更时间" width="160">
                   <template #default="{ row }">{{ formatDate(row.created_at, true) }}</template>
                </el-table-column>
                <el-table-column prop="item_name" label="变更项" />
                <el-table-column label="变更数值" width="120">
                  <template #default="{ row }">
                    <span :class="row.amount > 0 ? 'text-inc' : 'text-dec'">{{ row.amount > 0 ? '+' : '' }}{{ row.amount }}</span>
                  </template>
                </el-table-column>
                <el-table-column prop="operator" label="操作人" width="100" />
              </el-table>
            </el-tab-pane>
            <el-tab-pane label="预约消课记录" name="usage">
              <el-table :data="usage" size="small" class="record-table">
                <el-table-column prop="date" label="课程日期" width="120" />
                <el-table-column prop="course_name" label="课程名称" />
                <el-table-column prop="teacher_name" label="上课老师" width="100" />
                <el-table-column label="消耗" width="100">
                  <template #default="{ row }">-{{ row.fee || 1 }}</template>
                </el-table-column>
                <el-table-column label="状态" width="100">
                  <template #default="{ row }">
                    <el-tag :type="row.status === 'checked_in' ? 'success' : 'info'" size="small" round>
                      {{ row.status === 'checked_in' ? '已签到' : '待上课' }}
                    </el-tag>
                  </template>
                </el-table-column>
              </el-table>
            </el-tab-pane>
          </el-tabs>
        </section>
      </main>
    </div>

    <!-- 引用 MemberCards 中的编辑逻辑，保持一致 -->
    <el-dialog v-model="editVisible" title="调整资产" width="480px" round>
       <p style="color:#B5B0AE; margin-bottom: 20px;">正在调整 {{ card.member_name }} 的 {{ card.template_name }}</p>
       <el-form :model="editForm" label-position="top">
          <el-form-item :label="card.card_type === 'count' ? '剩余次数' : '余额 (¥)'">
             <el-input-number v-model="editForm[card.card_type === 'count' ? 'remaining_count' : 'remaining_value']" :min="0" style="width: 100%"/>
          </el-form-item>
          <el-form-item label="有效期">
             <el-date-picker v-model="editForm.expire_date" type="date" value-format="YYYY-MM-DD" style="width: 100%"/>
          </el-form-item>
          <el-form-item label="原因" required>
             <el-input v-model="editForm.reason" type="textarea" placeholder="变更原因..."/>
          </el-form-item>
       </el-form>
       <template #footer>
          <el-button @click="editVisible = false" round>取消</el-button>
          <el-button type="primary" :disabled="!editForm.reason" @click="submitEdit" round class="v5-primary-btn">保存变更</el-button>
       </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import axios from 'axios'
import { ArrowLeftBold } from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import dayjs from 'dayjs'

const route = useRoute()
const router = useRouter()
const card = ref({})
const history = ref([])
const usage = ref([])
const activeTab = ref('history')
const editVisible = ref(false)
const editForm = ref({ reason: '' })

const fetchData = async () => {
  const id = route.params.id
  if (!id) return
  
  try {
    const [cRes, hRes, uRes] = await Promise.all([
      axios.get(`/api/member-cards/detail/${id}`).catch(err => ({ data: { success: false, message: err.message } })),
      axios.get(`/api/member-cards/${id}/history`).catch(err => ({ data: { success: false, data: [] } })),
      axios.get(`/api/member-cards/${id}/usage`).catch(err => ({ data: { success: false, data: { usage: [] } } }))
    ])
    
    if (cRes.data.success) {
      card.value = cRes.data.data
    } else {
      ElMessage.warning('基本信息加载失败: ' + (cRes.data.message || '未知错误'))
    }
    
    history.value = hRes.data.success ? hRes.data.data : []
    usage.value = uRes.data.success ? (uRes.data.data.usage || []) : []
    
  } catch (e) {
    console.error('Fetch Data Error:', e)
    ElMessage.error('网络同步异常')
  }
}

const formatDate = (d, full = false) => d ? dayjs(d).format(full ? 'YYYY-MM-DD HH:mm' : 'YYYY-MM-DD') : '-'
const getCardTheme = (type) => ({ 'count': 'v5-dark', 'value': 'v5-orange', 'period': 'v5-glass' }[type] || 'v5-orange')
const getCardTypeName = (type) => ({ 'count': '次卡', 'value': '储值卡', 'duration': '期限卡' }[type] || '通用')

const openEditDialog = () => {
  editForm.value = { ...card.value, reason: '' }
  editVisible.value = true
}

const submitEdit = async () => {
  try {
    await axios.put(`/api/member-cards/${card.value.id}`, editForm.value)
    ElMessage.success('更新成功')
    editVisible.value = false
    fetchData()
  } catch (e) { ElMessage.error('更新失败') }
}

onMounted(fetchData)
</script>

<style scoped>
.member-card-detail-container { padding: 30px; background-color: #FCFAF7; min-height: 100vh; }
.v5-header-action-bar { display: flex; justify-content: space-between; align-items: center; margin-bottom: 30px; }
.back-btn { font-weight: 800; color: #332D2B; font-size: 16px; }

.detail-grid { display: grid; grid-template-columns: 320px 1fr; gap: 30px; align-items: start; }

/* 侧边栏卡片展示 */
.visual-card-wrapper { 
  height: 180px; border-radius: 32px; padding: 25px; color: white; 
  position: relative; overflow: hidden; box-shadow: 0 15px 35px rgba(0,0,0,0.1);
  display: flex; flex-direction: column; justify-content: flex-end;
}
.card-status-seal { 
  position: absolute; top: 15px; right: 15px; 
  background: rgba(255,255,255,0.2); backdrop-filter: blur(5px);
  padding: 4px 12px; border-radius: 12px; font-size: 10px; font-weight: 900;
}
.card-name-text { font-size: 20px; font-weight: 900; margin: 0; }
.card-type-text { font-size: 12px; opacity: 0.8; margin: 4px 0 15px; }
.card-balance-large { font-size: 36px; font-weight: 900; }
.card-balance-large small { font-size: 16px; opacity: 0.7; }

.v5-dark { background: linear-gradient(135deg, #332D2B 0%, #5D5451 100%); }
.v5-orange { background: linear-gradient(135deg, #EF8D65 0%, #FFB085 100%); }
.v5-glass { background: linear-gradient(135deg, #74ebd5 0%, #9face6 100%); }

.member-mini-profile { background: white; border-radius: 32px; padding: 25px; margin-top: 25px; }
.m-header { display: flex; align-items: center; gap: 15px; margin-bottom: 20px; }
.m-info { display: flex; flex-direction: column; }
.m-name { font-weight: 900; color: #332D2B; font-size: 16px; }
.m-phone { font-size: 12px; color: #B5B0AE; }
.m-stats { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
.stat-item { background: #FCFAF7; padding: 10px; border-radius: 16px; text-align: center; }
.stat-item label { display: block; font-size: 10px; color: #B5B0AE; margin-bottom: 4px; }
.stat-item span { font-weight: 800; font-size: 13px; }

/* 右侧内容区 */
.info-section { background: white; border-radius: 32px; padding: 30px; margin-bottom: 30px; }
.section-title { font-size: 20px; font-weight: 900; margin: 0 0 25px; color: #332D2B; }
.v5-property-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px 40px; }
.p-item { display: flex; flex-direction: column; gap: 8px; }
.p-item label { font-size: 12px; color: #B5B0AE; font-weight: 700; }
.p-item span { font-size: 15px; font-weight: 800; color: #332D2B; }
.p-item .highlight { color: #EF8D65; font-size: 18px; }

.v5-note-box { margin-top: 30px; background: #FDF6F2; padding: 20px; border-radius: 20px; }
.v5-note-box label { font-size: 12px; font-weight: 900; color: #EF8D65; display: block; margin-bottom: 10px; }
.v5-note-box p { font-size: 14px; color: #7A7471; margin: 0; line-height: 1.6; }

.tabs-section { background: white; border-radius: 32px; padding: 30px; }
.v5-primary-btn { background: #332D2B !important; border: none !important; }
.v5-secondary-btn { border: 2px solid #F0EEEB !important; color: #332D2B !important; font-weight: 800 !important; }

.text-inc { color: #52c41a; font-weight: 800; }
.text-dec { color: #f5222d; font-weight: 800; }
</style>
