<template>
  <div class="v6-members-premium">
    <!-- 1. 紧凑型头部 -->
    <header class="v6-compact-header">
      <div class="h-left">
        <h1 class="v6-title">会员档案 <small>Members</small></h1>
        <div class="v6-header-tip">管理全馆瑜伽习练者的核心数据与资产</div>
      </div>
      <div class="h-right">
        <el-input
          v-model="searchQuery"
          placeholder="搜索姓名、手机号..."
          class="v6-search-pill"
          :prefix-icon="Search"
          clearable
          @change="handleSearch"
        />
        <el-button type="primary" class="v6-btn-pill shadow-orange" @click="handleAdd">
          <el-icon><Plus /></el-icon>录入新会员
        </el-button>
      </div>
    </header>

    <!-- 2. 精瓷版数据仓 -->
    <div class="v6-table-container glass-card">
      <el-table :data="memberList" v-loading="loading" class="v6-clean-table">
        <el-table-column label="习练者" width="260">
          <template #default="{ row }">
            <div class="v6-member-cell">
              <el-avatar :size="44" :src="row.avatar" class="v6-avatar-ring">{{ row.name?.charAt(0) }}</el-avatar>
              <div class="m-info">
                <div class="m-name">{{ row.name }}</div>
                <div class="m-phone">{{ row.phone }}</div>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="等级/类型" width="140">
          <template #default="{ row }">
            <el-tag :type="getTagType(row.member_type)" effect="light" class="v6-pill-tag">
              {{ row.member_type === 'premium' ? '金牌VIP' : '普通习练者' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="created_at" label="入馆日期" width="160">
          <template #default="{ row }">{{ row.created_at?.split('T')[0] }}</template>
        </el-table-column>
        <el-table-column label="签约状态" width="140">
          <template #default="{ row }">
            <div class="v6-status-pill" :class="{ active: row.has_signed_contract }">
              <span class="dot"></span>
              {{ row.has_signed_contract ? '已签署' : '待签署' }}
            </div>
          </template>
        </el-table-column>
        <el-table-column label="操作" fixed="right" width="280">
          <template #default="{ row }">
            <div class="v6-row-actions">
              <el-button link type="primary" @click="handleDetail(row)">详情</el-button>
              <el-button link type="warning" @click="openAssignDialog(row)">下发协议</el-button>
              <el-button link @click="handleEdit(row)">编辑</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>
      
      <div class="v6-footer-pagination">
        <el-pagination 
          v-model:current-page="currentPage"
          background 
          layout="total, prev, pager, next" 
          :total="total" 
          @current-change="handleSearch"
        />
      </div>
    </div>

    <!-- 🌟 下发协议对话框 -->
    <el-dialog v-model="assignDialog.visible" title="下发协议" width="450px" custom-class="v6-glass-dialog">
      <div class="assign-info" style="margin-bottom: 20px;">
        <p>为会员 <strong>{{ assignDialog.member?.name }}</strong> 下发待签署协议</p>
      </div>
      <el-form label-position="top">
        <el-form-item label="选择协议模板" required>
          <el-select v-model="assignDialog.templateId" placeholder="请选择协议模板" style="width: 100%">
            <el-option v-for="t in templates" :key="t.id" :label="t.title" :value="t.id" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="assignDialog.visible = false">取 消</el-button>
        <el-button type="primary" :loading="assignDialog.loading" @click="handleAssign">确认下发</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { Search, Plus } from '@element-plus/icons-vue'
import { getMemberList } from '../api/members'
import { useRouter } from 'vue-router'
import request from '../utils/request'
import { ElMessage } from 'element-plus'

const router = useRouter()
const memberList = ref([])
const loading = ref(false)
const searchQuery = ref('')
const total = ref(0)
const currentPage = ref(1)

const templates = ref([])
const assignDialog = reactive({
  visible: false,
  loading: false,
  member: null,
  templateId: null
})

const fetchData = async () => {
  loading.value = true
  try {
    const res = await getMemberList({ 
      keyword: searchQuery.value,
      page: currentPage.value
    })
    memberList.value = res || []
    total.value = memberList.value.length
  } finally {
    loading.value = false
  }
}

const fetchTemplates = async () => {
  try {
    const res = await request.get('/agreements/templates')
    templates.value = res || []
  } catch (e) {}
}

const openAssignDialog = (row) => {
  assignDialog.member = row
  assignDialog.templateId = null
  assignDialog.visible = true
  fetchTemplates()
}

const handleAssign = async () => {
  if (!assignDialog.templateId) return ElMessage.warning('请选择协议模板')
  assignDialog.loading = true
  try {
    await request.post('/agreements/assign', {
      memberPhone: assignDialog.member.phone,
      templateId: assignDialog.templateId
    })
    ElMessage.success('协议已成功下发')
    assignDialog.visible = false
  } finally {
    assignDialog.loading = false
  }
}

const handleSearch = () => {
  currentPage.value = 1
  fetchData()
}

const handleAdd = () => router.push('/members/add')
const handleDetail = (row) => router.push(`/members/detail/${row.phone}`)
const handleEdit = (row) => router.push(`/members/edit/${row.phone}`)

const getTagType = (type) => {
    if (type === 'premium') return 'warning'
    return 'info'
}

onMounted(fetchData)
</script>

<style scoped>
.v6-members-premium { padding: 40px 60px; }

/* 🌟 紧凑型头部 */
.v6-compact-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 40px; }
.h-left .v6-title { font-size: 28px; font-weight: 900; color: #332D2B; margin: 0; }
.h-left .v6-title small { font-size: 14px; color: #B5B0AE; font-weight: normal; margin-left: 8px; }
.v6-header-tip { font-size: 13px; color: #B5B0AE; margin-top: 5px; }

.h-right { display: flex; gap: 15px; }
.v6-search-pill { width: 280px; }
.v6-search-pill :deep(.el-input__wrapper) { border-radius: 12px; background: #FDFBF9; border: 1px solid #F0EEEB; box-shadow: none !important; }

/* 🌟 数据仓卡片 */
.v6-table-container { padding: 30px; }
.v6-member-cell { display: flex; align-items: center; gap: 15px; }
.m-name { font-weight: 900; color: #332D2B; font-size: 15px; }
.m-phone { font-size: 12px; color: #B5B0AE; font-weight: bold; }

.v6-avatar-ring { border: 2px solid #fff; box-shadow: 0 5px 15px rgba(0,0,0,0.05); }

.v6-pill-tag { border-radius: 8px; font-weight: 800; border: none; }

.v6-status-pill { display: inline-flex; align-items: center; gap: 6px; font-size: 12px; color: #B5B0AE; font-weight: 800; background: #FDFBF9; padding: 4px 12px; border-radius: 100px; }
.v6-status-pill.active { color: #67c23a; background: #f0f9eb; }
.v6-status-pill .dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }

.v6-row-actions :deep(.el-button) { font-weight: 800; }

.v6-footer-pagination { margin-top: 40px; display: flex; justify-content: center; }

/* 基础样式 */
.glass-card { background: #fff; border-radius: 40px; border: 1px solid #F0EEEB; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.v6-btn-pill { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; padding: 0 25px; height: 44px; }
.shadow-orange { box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2); }

@media (max-width: 768px) {
  .v6-members-premium {
    padding: 8px 4px 28px;
  }

  .v6-compact-header {
    flex-direction: column;
    align-items: stretch;
    gap: 14px;
    margin-bottom: 18px;
  }

  .h-right {
    flex-direction: column;
    gap: 10px;
  }

  .v6-search-pill,
  .v6-btn-pill {
    width: 100%;
  }

  .v6-table-container {
    padding: 12px;
    overflow-x: auto;
  }

  .v6-clean-table {
    min-width: 780px;
  }

  .v6-footer-pagination {
    margin-top: 18px;
  }
}
</style>
