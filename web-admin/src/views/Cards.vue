<template>
  <div class="v6-card-template-page">
    <div class="v6-header-flex">
      <div class="v6-header-left">
        <h1 class="v6-page-title">会员卡项设置 / Templates</h1>
        <p class="v6-page-subtitle">设计并发布各类课时卡、储值卡及习练计划</p>
      </div>
      <el-button type="primary" class="v6-pill-btn shadow-orange" @click="$router.push('/cards/add')">
        <el-icon><Plus /></el-icon>新增方案
      </el-button>
    </div>

    <!-- 🌟 精致化卡片网格 -->
    <div class="v6-templates-grid" v-loading="loading">
      <div v-for="card in list" :key="card.id" class="v6-template-item">
        <div class="v6-mini-visual" :class="card.type">
          <div class="v6-type-indicator">{{ getTypeName(card.type) }}</div>
          <div class="v6-card-inner">
            <h2 class="v6-name">{{ card.name }}</h2>
            <div class="v6-benefit">
               <span v-if="card.type === 'count'">{{ card.total_count }} 次习练</span>
               <span v-else-if="card.type === 'value'">¥{{ card.total_value }} 余额</span>
               <span v-else>{{ card.validity_days }} 天有效</span>
            </div>
          </div>
          <div class="v6-price-tag">
            <small>¥</small>{{ card.price }}
          </div>
        </div>

        <div class="v6-card-ops">
          <div class="status-wrap">
            <el-switch v-model="card.is_published" size="small" :active-value="1" :inactive-value="0" active-color="#EF8D65" />
            <span class="status-label">{{ card.is_published ? '已上架' : '已下架' }}</span>
          </div>
          <div class="btns-wrap">
            <el-button link @click="$router.push(`/cards/edit/${card.id}`)">编辑</el-button>
            <el-button link type="danger" @click="handleDelete(card)">删除</el-button>
          </div>
        </div>
      </div>

      <!-- 快捷添加 -->
      <div class="v6-add-placeholder" @click="$router.push('/cards/add')">
        <el-icon class="icon"><Plus /></el-icon>
        <span>创建新方案</span>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { Plus } from '@element-plus/icons-vue'
import { getCardTemplates, deleteCardTemplate } from '../api/cards'
import { ElMessage, ElMessageBox } from 'element-plus'

const list = ref([])
const loading = ref(false)

const getTypeName = (t) => ({ count: '计次卡', duration: '期限卡', value: '储值卡' }[t] || '会员卡')

const fetchData = async () => {
  loading.value = true
  try {
    const res = await getCardTemplates()
    list.value = res || []
  } finally {
    loading.value = false
  }
}

const handleDelete = (card) => {
  ElMessageBox.confirm(`确认删除方案「${card.name}」吗？`, '提示').then(async () => {
    await deleteCardTemplate(card.id)
    ElMessage.success('已移除')
    fetchData()
  })
}

onMounted(fetchData)
</script>

<style scoped>
.v6-card-template-page { padding: 10px; }
.v6-header-flex { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 50px; }
.v6-page-title { font-size: 32px; font-weight: 900; color: #332D2B; margin: 0; }
.v6-page-subtitle { font-size: 14px; color: #B5B0AE; margin-top: 8px; }

/* 🌟 精致网格布局 */
.v6-templates-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 30px; }

.v6-template-item { 
  background: #ffffff; border-radius: 24px; overflow: hidden; 
  transition: all 0.4s cubic-bezier(0.25, 0.8, 0.25, 1);
  border: 1px solid rgba(0,0,0,0.03);
}
.v6-template-item:hover { transform: translateY(-8px); box-shadow: 0 20px 40px rgba(0,0,0,0.04); }

/* 🌟 卡片视觉区：缩小尺寸，增加灵动感 */
.v6-mini-visual {
  height: 160px; padding: 25px; position: relative; color: white;
  display: flex; flex-direction: column; justify-content: space-between;
}
.v6-mini-visual.count { background: linear-gradient(135deg, #EF8D65 0%, #FFB085 100%); }
.v6-mini-visual.duration { background: linear-gradient(135deg, #67c23a 0%, #95de64 100%); }
.v6-mini-visual.value { background: linear-gradient(135deg, #332D2B 0%, #5D5451 100%); }

.v6-type-indicator { font-size: 10px; font-weight: 900; background: rgba(255,255,255,0.2); padding: 4px 10px; border-radius: 8px; width: fit-content; }
.v6-name { font-size: 18px; font-weight: 900; margin: 10px 0 5px; }
.v6-benefit { font-size: 12px; opacity: 0.8; }
.v6-price-tag { position: absolute; bottom: 25px; right: 25px; font-size: 24px; font-weight: 900; }
.v6-price-tag small { font-size: 14px; margin-right: 2px; }

/* 操作区 */
.v6-card-ops { padding: 15px 20px; display: flex; justify-content: space-between; align-items: center; border-top: 1px solid #fcfaf8; }
.status-wrap { display: flex; align-items: center; gap: 8px; }
.status-label { font-size: 11px; color: #B5B0AE; font-weight: bold; }
.btns-wrap { display: flex; gap: 5px; }

.v6-add-placeholder {
  height: 235px; border-radius: 24px; border: 2px dashed #F0EEEB;
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  color: #B5B0AE; cursor: pointer; transition: 0.3s;
}
.v6-add-placeholder:hover { border-color: #EF8D65; color: #EF8D65; background: #fdf6f2; }
.v6-add-placeholder .icon { font-size: 32px; margin-bottom: 10px; }

.v6-pill-btn { border-radius: 12px; background: #EF8D65; border: none; height: 44px; font-weight: 900; padding: 0 24px; }
.shadow-orange { box-shadow: 0 8px 20px rgba(239, 141, 101, 0.2); }

@media (max-width: 768px) {
  .v6-card-template-page {
    padding: 8px 4px 28px;
  }

  .v6-header-flex {
    flex-direction: column;
    align-items: stretch;
    gap: 14px;
    margin-bottom: 18px;
  }

  .v6-page-title {
    font-size: 22px;
    line-height: 1.25;
  }

  .v6-pill-btn {
    width: 100%;
  }

  .v6-templates-grid {
    grid-template-columns: 1fr;
    gap: 16px;
  }

  .v6-card-ops {
    align-items: flex-start;
    gap: 12px;
  }

  .btns-wrap {
    flex-shrink: 0;
  }
}
</style>
