<template>
  <div class="dynamics-v6-container">
    <!-- 顶部看板 -->
    <div class="v6-page-header">
      <div class="header-left">
        <h2 class="v6-title">动态创作中心</h2>
        <p class="v6-subtitle">管理门店动态流、视频教程及用户评论互动</p>
      </div>
      <div class="header-right">
        <div class="v6-filter-group">
          <el-select v-model="filterType" placeholder="所有类型" clearable class="v6-select">
            <el-option label="图文内容" :value="1" />
            <el-option label="短视频" :value="2" />
          </el-select>
          <el-input v-model="search" placeholder="检索标题..." clearable class="v6-search">
            <template #prefix><el-icon><Search /></el-icon></template>
          </el-input>
          <el-button type="primary" class="v6-create-btn" @click="router.push('/dynamics/add')">
            <el-icon><Plus /></el-icon> 创作动态
          </el-button>
        </div>
      </div>
    </div>

    <!-- 核心表格列表 -->
    <div class="v6-table-card">
      <el-table :data="list" v-loading="loading" style="width: 100%" class="v6-premium-table">
        <el-table-column label="内容预览" width="120">
          <template #default="{ row }">
            <div class="v6-thumb-box">
              <el-image :src="getThumbnail(row)" fit="cover" class="v6-thumb" />
              <div v-if="row.type === 2" class="v6-play-icon"><el-icon><VideoPlay /></el-icon></div>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="标题内容" min-width="300">
          <template #default="{ row }">
            <div class="v6-content-cell">
              <h4 class="v6-post-title">{{ row.title || '无标题动态' }}</h4>
              <p class="v6-post-snippet">{{ row.content }}</p>
              <div class="v6-post-tags">
                <el-tag size="small" :type="row.type === 1 ? 'success' : 'warning'" effect="plain">
                  {{ row.type === 1 ? '图文' : '视频' }}
                </el-tag>
                <span class="v6-location" v-if="row.location"><el-icon><Location /></el-icon> {{ row.location }}</span>
              </div>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="互动数据" width="180">
          <template #default="{ row }">
            <div class="v6-stats-cell">
              <div class="s-item clickable" @click="openComments(row)">
                <el-icon><ChatDotRound /></el-icon>
                <span>{{ row.comment_count_actual || 0 }} 评论</span>
              </div>
              <div class="s-item">
                <el-icon><Pointer /></el-icon>
                <span>{{ row.like_count_actual || 0 }} 点赞</span>
              </div>
            </div>
          </template>
        </el-table-column>

        <el-table-column label="发布状态" width="140" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'info'" round>
              {{ row.status === 1 ? '已发布' : '草稿' }}
            </el-tag>
          </template>
        </el-table-column>

        <el-table-column label="发布日期" width="160" align="center">
          <template #default="{ row }">
             <span class="v6-date">{{ dayjs(row.created_at).format('YYYY-MM-DD HH:mm') }}</span>
          </template>
        </el-table-column>

        <el-table-column label="操作" width="150" fixed="right" align="center">
          <template #default="{ row }">
            <div class="v6-actions">
              <el-button link type="primary" @click="router.push(`/dynamics/edit/${row.id}`)">编辑</el-button>
              <el-divider direction="vertical" />
              <el-button link type="danger" @click="handleDelete(row)">删除</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>

      <div v-loading="loading" class="mobile-dynamics-list">
        <el-empty v-if="list.length === 0" description="暂无动态内容" />
        <article v-for="row in list" :key="row.id" class="mobile-dynamic-card">
          <div class="mobile-card-main">
            <div class="mobile-thumb-box">
              <el-image :src="getThumbnail(row)" fit="cover" class="v6-thumb" />
              <div v-if="row.type === 2" class="v6-play-icon"><el-icon><VideoPlay /></el-icon></div>
            </div>
            <div class="mobile-card-content">
              <div class="mobile-card-title-row">
                <h3 class="mobile-post-title">{{ row.title || '无标题动态' }}</h3>
                <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small" round>
                  {{ row.status === 1 ? '已发布' : '草稿' }}
                </el-tag>
              </div>
              <p class="mobile-post-snippet">{{ row.content || '暂无正文内容' }}</p>
              <div class="mobile-post-meta">
                <el-tag size="small" :type="row.type === 1 ? 'success' : 'warning'" effect="plain">
                  {{ row.type === 1 ? '图文' : '视频' }}
                </el-tag>
                <span v-if="row.location" class="v6-location"><el-icon><Location /></el-icon> {{ row.location }}</span>
              </div>
            </div>
          </div>

          <div class="mobile-card-foot">
            <button class="mobile-stat-btn comment" type="button" @click="openComments(row)">
              <el-icon><ChatDotRound /></el-icon>
              <span>{{ row.comment_count_actual || 0 }} 评论</span>
            </button>
            <div class="mobile-stat-btn">
              <el-icon><Pointer /></el-icon>
              <span>{{ row.like_count_actual || 0 }} 点赞</span>
            </div>
            <span class="mobile-date">{{ dayjs(row.created_at).format('MM-DD HH:mm') }}</span>
          </div>

          <div class="mobile-card-actions">
            <el-button plain round type="primary" @click="router.push(`/dynamics/edit/${row.id}`)">编辑</el-button>
            <el-button plain round type="danger" @click="handleDelete(row)">删除</el-button>
          </div>
        </article>
      </div>

      <!-- 分页器 -->
      <div class="v6-pagination-footer">
        <el-pagination v-model:current-page="page" :page-size="15" layout="total, prev, pager, next" :total="total" background @current-change="fetchData" />
      </div>
    </div>

    <!-- 🌟 评论管理：轻量侧边抽屉 -->
    <el-drawer
      v-model="commentDrawer"
      :size="isMobile ? '88%' : '500px'"
      :direction="isMobile ? 'btt' : 'rtl'"
      custom-class="v6-drawer-lite"
    >
      <template #header>
        <div class="comment-drawer-header">
          <span class="comment-drawer-label">用户评论</span>
          <strong>{{ activePost?.title || '动态评论' }}</strong>
        </div>
      </template>
      <div v-loading="commentLoading" class="v6-drawer-content">
        <div v-if="comments.length === 0" class="v6-empty-placeholder">
           <el-empty description="暂无用户评论" />
        </div>
        <div v-else class="v6-comment-list">
          <div v-for="c in comments" :key="c.id" class="v6-comment-node">
            <div class="node-main">
              <el-avatar :size="36" :src="getFullUrl(c.avatar)" />
              <div class="node-body">
                <div class="node-top">
                  <span class="nick">{{ c.nickname || '会员' }}</span>
                  <span class="time">{{ dayjs(c.created_at).fromNow() }}</span>
                </div>
                <div class="text">{{ c.content }}</div>
                <div class="node-btns">
                  <el-button link type="danger" size="small" @click="deleteComment(c)">删除</el-button>
                </div>
              </div>
            </div>
            
            <div v-if="c.replies?.length > 0" class="node-replies">
               <div v-for="r in c.replies" :key="r.id" class="r-item">
                 <b>{{ r.nickname }}:</b> {{ r.content }}
                 <el-button link type="danger" size="small" @click="deleteComment(r)">删除回复</el-button>
               </div>
            </div>
          </div>
        </div>
      </div>
    </el-drawer>
  </div>
</template>

<script setup>
import { ref, onBeforeUnmount, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { Search, Plus, VideoPlay, ChatDotRound, Pointer, Location } from '@element-plus/icons-vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import axios from 'axios'
import dayjs from 'dayjs'
import relativeTime from 'dayjs/plugin/relativeTime'
import 'dayjs/locale/zh-cn'

dayjs.extend(relativeTime)
dayjs.locale('zh-cn')

const router = useRouter()
const list = ref([])
const loading = ref(false)
const search = ref('')
const filterType = ref('')
const page = ref(1)
const total = ref(0)

// 评论相关
const commentDrawer = ref(false)
const activePost = ref(null)
const comments = ref([])
const commentLoading = ref(false)
const isMobile = ref(window.innerWidth <= 768)

const syncViewport = () => {
  isMobile.value = window.innerWidth <= 768
}

const getFullUrl = (url) => {
  if (!url) return ''
  if (url.startsWith('http')) return url
  return `${window.location.origin.replace(':5173', ':3000')}${url}`
}

const getThumbnail = (item) => {
  // 💡 后端 media.js 已经处理好了所有补全和解析
  if (Array.isArray(item.images) && item.images.length > 0) {
    return item.images[0]
  }
  // 如果是旧数据（仍为字符串），尝试兼容
  if (typeof item.images === 'string' && item.images.startsWith('[')) {
    try {
      const imgs = JSON.parse(item.images)
      if (imgs.length > 0) return imgs[0].startsWith('http') ? imgs[0] : `${window.location.origin.replace(':5173', ':3000')}${imgs[0]}`
    } catch(e) {}
  }
  return 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?q=80&w=200' // 高颜值瑜伽占位图
}

const fetchData = async () => {
  loading.value = true
  try {
    const params = { page: page.value, pageSize: 15, store_id: 1 }
    if (filterType.value) params.type = filterType.value
    if (search.value) params.title = search.value
    
    const res = await axios.get('/api/dynamics', { params })
    if (res.data.success) {
      const data = res.data.data.list || res.data.data || []
      list.value = Array.isArray(data) ? data : []
      total.value = res.data.data.pagination?.total || (Array.isArray(data) ? data.length : 0)
    }
  } catch(e) { ElMessage.error('获取动态失败') }
  finally { loading.value = false }
}

const openComments = async (row) => {
  activePost.value = row
  commentDrawer.value = true
  commentLoading.value = true
  try {
    const res = await axios.get(`/api/dynamics/${row.id}/comments`)
    comments.value = res.data.success ? res.data.data : []
  } catch(e) {}
  finally { commentLoading.value = false }
}

const deleteComment = async (c) => {
  try {
    await ElMessageBox.confirm('确定要移除此用户评论吗？', '删除确认', { type: 'warning' })
    await axios.delete(`/api/comments/${c.id}`)
    ElMessage.success('已删除')
    openComments(activePost.value)
  } catch(e) {}
}

const handleDelete = async (row) => {
  try {
    await ElMessageBox.confirm('确定要删除此动态吗？关联的评论也会被移除。', '内容删除', { type: 'warning' })
    await axios.delete(`/api/dynamics/${row.id}`)
    ElMessage.success('已移除')
    fetchData()
  } catch(e) {}
}

onMounted(() => {
  fetchData()
  window.addEventListener('resize', syncViewport)
})

onBeforeUnmount(() => {
  window.removeEventListener('resize', syncViewport)
})
</script>

<style scoped>
.dynamics-v6-container { padding: 40px; background: #FCFAF7; min-height: 100vh; }
.v6-page-header { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 32px; }
.v6-title { font-size: 32px; font-weight: 900; color: #332D2B; margin: 0; }
.v6-subtitle { font-size: 14px; color: #B5B0AE; margin-top: 8px; }

.header-right { display: flex; align-items: center; }
.v6-filter-group { display: flex; gap: 12px; }
.v6-select { width: 120px; }
.v6-select :deep(.el-input__wrapper) { border-radius: 12px; border: 1px solid #F0EBE8; }
.v6-search { width: 220px; }
.v6-search :deep(.el-input__wrapper) { border-radius: 12px; border: 1px solid #F0EBE8; box-shadow: none !important; }
.v6-create-btn { background: #EF8D65; border: none; height: 42px; border-radius: 12px; padding: 0 24px; font-weight: 800; box-shadow: 0 8px 20px rgba(239, 141, 101, 0.2); }

/* 表格化样式 */
.v6-table-card { background: white; border-radius: 24px; padding: 12px; border: 1px solid #F0EBE8; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }

.v6-premium-table :deep(.el-table__header) th { background: #FDFBF9; color: #7A7471; font-weight: 800; height: 54px; }
.v6-premium-table :deep(.el-table__row) { height: 100px; }

.v6-thumb-box { position: relative; width: 80px; height: 80px; border-radius: 12px; overflow: hidden; }
.v6-thumb { width: 100%; height: 100%; }
.v6-play-icon { position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; background: rgba(0,0,0,0.3); color: white; font-size: 24px; }

.v6-content-cell { display: flex; flex-direction: column; gap: 6px; }
.v6-post-title { margin: 0; font-size: 16px; font-weight: 800; color: #332D2B; }
.v6-post-snippet { font-size: 13px; color: #7A7471; display: -webkit-box; -webkit-line-clamp: 1; -webkit-box-orient: vertical; overflow: hidden; line-height: 1.5; }
.v6-post-tags { display: flex; align-items: center; gap: 12px; margin-top: 4px; }
.v6-location { font-size: 11px; color: #EF8D65; font-weight: 700; display: flex; align-items: center; gap: 4px; }

.v6-stats-cell { display: flex; flex-direction: column; gap: 8px; }
.s-item { display: flex; align-items: center; gap: 8px; font-size: 13px; color: #7A7471; font-weight: 700; }
.s-item.clickable { color: #EF8D65; cursor: pointer; }
.s-item.clickable:hover { text-decoration: underline; }

.v6-date { font-family: 'JetBrains Mono', monospace; font-size: 12px; color: #B5B0AE; }
.v6-actions .el-button { font-weight: 800; }

.v6-pagination-footer { padding: 20px; border-top: 1px solid #FDFBF9; display: flex; justify-content: flex-end; }

/* 抽屉样式 */
.v6-drawer-lite :deep(.el-drawer__header) { margin-bottom: 0; padding: 24px; border-bottom: 1px solid #F0EBE8; font-weight: 900; }
.comment-drawer-header { min-width: 0; display: flex; flex-direction: column; gap: 4px; }
.comment-drawer-label { font-size: 12px; font-weight: 900; color: #EF8D65; }
.comment-drawer-header strong { max-width: 100%; color: #332D2B; font-size: 18px; line-height: 1.35; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.v6-drawer-content { padding: 24px; }
.v6-comment-node { margin-bottom: 24px; }
.node-main { display: flex; gap: 15px; }
.node-body { flex: 1; }
.node-top { display: flex; justify-content: space-between; margin-bottom: 4px; }
.node-top .nick { font-weight: 800; color: #332D2B; font-size: 14px; }
.node-top .time { font-size: 11px; color: #B5B0AE; }
.node-body .text { font-size: 14px; color: #5C5552; line-height: 1.6; }
.node-btns { margin-top: 6px; }

.node-replies { margin-top: 10px; margin-left: 50px; background: #FDFBF9; padding: 10px; border-radius: 12px; border-left: 3px solid #EF8D65; }
.r-item { font-size: 12px; color: #7A7471; margin-bottom: 6px; }

.mobile-dynamics-list { display: none; }

@media (max-width: 768px) {
  .dynamics-v6-container {
    padding: 16px 12px 112px;
    min-height: 100%;
  }

  .v6-page-header {
    display: flex;
    flex-direction: column;
    align-items: stretch;
    gap: 16px;
    margin-bottom: 18px;
  }

  .v6-title {
    font-size: 26px;
    line-height: 1.25;
  }

  .v6-subtitle {
    font-size: 14px;
    line-height: 1.5;
  }

  .header-right,
  .v6-filter-group {
    width: 100%;
    display: grid;
    grid-template-columns: 1fr;
    gap: 10px;
  }

  .v6-select,
  .v6-search,
  .v6-create-btn {
    width: 100%;
  }

  .v6-create-btn {
    height: 48px;
    font-size: 15px;
  }

  .v6-table-card {
    padding: 0;
    border: none;
    background: transparent;
    box-shadow: none;
    border-radius: 0;
    overflow: visible;
  }

  .v6-premium-table {
    display: none;
  }

  .mobile-dynamics-list {
    display: flex;
    flex-direction: column;
    gap: 14px;
  }

  .mobile-dynamic-card {
    background: #fff;
    border: 1px solid #F0EBE8;
    border-radius: 22px;
    padding: 14px;
    box-shadow: 0 10px 28px rgba(0,0,0,0.03);
  }

  .mobile-card-main {
    display: flex;
    gap: 12px;
    min-width: 0;
  }

  .mobile-thumb-box {
    position: relative;
    width: 82px;
    height: 82px;
    flex: 0 0 82px;
    border-radius: 16px;
    overflow: hidden;
    background: #F9F8F6;
  }

  .mobile-card-content {
    min-width: 0;
    flex: 1;
  }

  .mobile-card-title-row {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 10px;
  }

  .mobile-post-title {
    margin: 0;
    color: #332D2B;
    font-size: 16px;
    font-weight: 900;
    line-height: 1.35;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }

  .mobile-post-snippet {
    margin: 7px 0 10px;
    color: #7A7471;
    font-size: 13px;
    line-height: 1.5;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }

  .mobile-post-meta {
    display: flex;
    align-items: center;
    gap: 8px;
    flex-wrap: wrap;
  }

  .mobile-card-foot {
    display: grid;
    grid-template-columns: 1fr 1fr auto;
    gap: 8px;
    align-items: center;
    margin-top: 14px;
    padding-top: 12px;
    border-top: 1px solid #F5F1EE;
  }

  .mobile-stat-btn {
    border: none;
    background: #FCFAF7;
    color: #7A7471;
    border-radius: 14px;
    min-height: 40px;
    padding: 0 10px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    font: inherit;
    font-size: 13px;
    font-weight: 800;
  }

  .mobile-stat-btn.comment {
    background: #FFF1EA;
    color: #EF8D65;
  }

  .mobile-date {
    color: #B5B0AE;
    font-size: 12px;
    font-weight: 800;
    white-space: nowrap;
  }

  .mobile-card-actions {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
    margin-top: 12px;
  }

  .mobile-card-actions .el-button {
    margin-left: 0 !important;
    height: 40px;
    font-weight: 800;
  }

  .v6-pagination-footer {
    margin-top: 14px;
    padding: 12px 0 0;
    border-top: 0;
    justify-content: center;
    overflow-x: auto;
  }
}

:global(.v6-drawer-lite) {
  border-radius: 28px 0 0 28px;
}

@media (max-width: 768px) {
  :global(.v6-drawer-lite) {
    border-radius: 24px 24px 0 0 !important;
    overflow: hidden !important;
  }

  :global(.v6-drawer-lite .el-drawer__header) {
    padding: 16px 18px 14px !important;
    margin-bottom: 0 !important;
    min-height: 68px;
    box-sizing: border-box;
  }

  :global(.v6-drawer-lite .el-drawer__body) {
    padding: 0 !important;
    overflow: hidden;
  }

  .v6-drawer-content {
    padding: 16px;
    max-height: calc(88vh - 82px);
    overflow-y: auto;
  }

  .comment-drawer-header strong {
    font-size: 16px;
    white-space: normal;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
  }

  .v6-comment-node {
    margin-bottom: 14px;
    padding: 14px;
    background: #fff;
    border: 1px solid #F0EBE8;
    border-radius: 18px;
  }

  .node-main {
    gap: 10px;
  }

  .node-top {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .node-body .text {
    margin-top: 8px;
    font-size: 14px;
    line-height: 1.6;
  }

  .node-replies {
    margin: 12px 0 0 46px;
    padding: 10px 12px;
  }
}
</style>
