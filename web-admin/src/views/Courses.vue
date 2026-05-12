<template>
  <div class="v6-courses-grid-page" v-loading="loading">
    <!-- 1. 极致瘦身头部 -->
    <header class="v6-compact-header">
      <div class="h-left">
        <h1 class="v6-title">课程体系 <small>Course Library</small></h1>
        <div class="v6-header-tip">构建标准化的课程产品，支持多维度难度标注与分类</div>
      </div>
      <div class="h-right">
        <el-button type="primary" class="v6-btn-pill shadow-orange" @click="handleAdd">
          <el-icon><Plus /></el-icon>创建新课程
        </el-button>
      </div>
    </header>

    <!-- 2. 分类过滤栏 (微光药丸) -->
    <div class="v6-filter-strip">
      <div 
        class="filter-pill" 
        :class="{ active: activeCat === null }"
        @click="filterByCat(null)"
      >全部课程</div>
      <div 
        v-for="cat in categories" 
        :key="cat.id" 
        class="filter-pill"
        :class="{ active: activeCat === cat.id }"
        @click="filterByCat(cat.id)"
      >{{ cat.name }}</div>
    </div>

    <!-- 3. 精瓷课程网格 -->
    <div class="v6-course-matrix">
      <div 
        v-for="c in filteredList" 
        :key="c.id" 
        class="v6-course-card glass-card"
        @click="handleEdit(c)"
      >
        <div class="course-cover">
          <img :src="c.cover_url || 'https://picsum.photos/400/300?random=' + c.id" alt="cover">
          <div class="course-badge" :class="c.type">{{ c.type === 'group' ? '团课' : '私教' }}</div>
          <div class="course-status-dot" :class="{ online: c.status === 1 }"></div>
        </div>
        
        <div class="card-body">
          <h2 class="c-name">{{ c.name }}</h2>
          <div class="c-meta">
            <span><el-icon><Timer /></el-icon> {{ c.duration }}min</span>
            <el-divider direction="vertical" />
            <span>{{ c.category_name || '未分类' }}</span>
          </div>
          
          <div class="c-difficulty">
            <span v-for="i in 5" :key="i" class="dot" :class="{ fill: i <= (c.difficulty || 3) }"></span>
            <small>难度 L{{ c.difficulty || 3 }}</small>
          </div>
        </div>

        <div class="card-footer">
          <div class="c-price">¥{{ c.base_price || '0.00' }} <small>/节</small></div>
          <el-button link type="primary" class="v6-link-btn">编辑资料 &gt;</el-button>
        </div>
      </div>

      <!-- 快速添加槽位 -->
      <div class="v6-course-card add-box" @click="handleAdd">
        <el-icon class="icon"><Plus /></el-icon>
        <span>新增课程模版</span>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { Plus, Timer } from '@element-plus/icons-vue'
import { getCourseList, getCategories } from '../api/courses'

const router = useRouter()
const list = ref([])
const categories = ref([])
const loading = ref(false)
const activeCat = ref(null)

const fetchData = async () => {
  loading.value = true
  try {
    const [cRes, catRes] = await Promise.all([getCourseList(), getCategories()])
    list.value = cRes || []
    categories.value = catRes || []
  } finally {
    loading.value = false
  }
}

const filterByCat = (id) => {
  activeCat.value = id
}

const filteredList = computed(() => {
  if (activeCat.value === null) return list.value
  return list.value.filter(item => item.category_id === activeCat.value)
})

const handleAdd = () => {
  router.push('/courses/add')
}

const handleEdit = (c) => {
  router.push(`/courses/edit/${c.id}`)
}

onMounted(fetchData)
</script>

<style scoped>
.v6-courses-grid-page { padding: 40px 60px; }

/* 🌟 紧凑型头部 */
.v6-compact-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 30px; }
.h-left .v6-title { font-size: 28px; font-weight: 900; color: #332D2B; margin: 0; }
.h-left .v6-title small { font-size: 14px; color: #B5B0AE; font-weight: normal; margin-left: 8px; }
.v6-header-tip { font-size: 13px; color: #B5B0AE; margin-top: 5px; }

/* 🌟 药丸过滤栏 */
.v6-filter-strip { display: flex; gap: 12px; margin-bottom: 40px; overflow-x: auto; padding: 5px; }
.filter-pill { 
  padding: 8px 24px; border-radius: 12px; background: #fff; color: #8E837F; font-size: 13px; font-weight: 800;
  cursor: pointer; transition: all 0.3s; border: 1px solid #F0EEEB; white-space: nowrap;
}
.filter-pill:hover { border-color: #EF8D65; color: #EF8D65; }
.filter-pill.active { background: #EF8D65; color: #fff; border-color: #EF8D65; box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2); }

/* 🌟 课程矩阵 */
.v6-course-matrix { display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 30px; }

.v6-course-card {
  background: #ffffff; border-radius: 32px; overflow: hidden;
  border: 1px solid #F0EEEB; transition: all 0.4s cubic-bezier(0.23, 1, 0.32, 1);
  cursor: pointer; position: relative;
}
.v6-course-card:hover { transform: translateY(-12px); box-shadow: 0 25px 50px rgba(180, 160, 150, 0.12); border-color: #EF8D65; }

.course-cover { height: 180px; position: relative; overflow: hidden; background: #F9F8F6; }
.course-cover img { width: 100%; height: 100%; object-fit: cover; transition: transform 0.6s; }
.v6-course-card:hover .course-cover img { transform: scale(1.1); }

.course-badge { 
  position: absolute; top: 16px; left: 16px; padding: 4px 12px; border-radius: 8px; font-size: 10px; font-weight: 900; color: #fff;
  background: rgba(0,0,0,0.3); backdrop-filter: blur(4px);
}
.course-badge.group { background: #EF8D65; }
.course-badge.private { background: #74B9FF; }

.course-status-dot { position: absolute; top: 16px; right: 16px; width: 10px; height: 10px; border-radius: 50%; background: #C7BDB9; border: 2px solid #fff; }
.course-status-dot.online { background: #52c41a; box-shadow: 0 0 10px #52c41a; }

.card-body { padding: 24px; }
.c-name { font-size: 18px; font-weight: 900; color: #332D2B; margin: 0 0 12px; }
.c-meta { display: flex; align-items: center; gap: 8px; font-size: 12px; color: #B5B0AE; font-weight: 800; margin-bottom: 16px; }

.c-difficulty { display: flex; align-items: center; gap: 4px; }
.c-difficulty .dot { width: 6px; height: 6px; border-radius: 50%; background: #F0EEEB; }
.c-difficulty .dot.fill { background: #EF8D65; }
.c-difficulty small { margin-left: 6px; color: #B5B0AE; font-size: 10px; font-weight: 800; }

.card-footer { 
  padding: 16px 24px; background: #FDFBF9; display: flex; justify-content: space-between; align-items: center;
  border-top: 1px solid #F0EEEB;
}
.c-price { font-size: 18px; font-weight: 900; color: #332D2B; }
.c-price small { font-size: 10px; color: #B5B0AE; font-weight: normal; }
.v6-link-btn { font-size: 12px; font-weight: 900; padding: 0; }

.add-box { 
  border: 2px dashed #F0EEEB; background: transparent; display: flex; flex-direction: column; align-items: center; justify-content: center;
  color: #B5B0AE; font-weight: 900; gap: 10px; height: 360px;
}
.add-box:hover { border-color: #EF8D65; color: #EF8D65; background: #FDF6F2; }
.add-box .icon { font-size: 32px; }

/* 基础样式 */
.glass-card { background: #fff; border-radius: 32px; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.v6-btn-pill { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; padding: 0 25px; height: 44px; }
.shadow-orange { box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2); }

@media (max-width: 768px) {
  .v6-courses-grid-page {
    padding: 8px 4px 28px;
  }

  .v6-compact-header {
    flex-direction: column;
    align-items: stretch;
    gap: 14px;
    margin-bottom: 18px;
  }

  .v6-btn-pill {
    width: 100%;
  }

  .v6-filter-strip {
    margin-bottom: 18px;
  }

  .filter-pill {
    padding: 8px 16px;
  }

  .v6-course-matrix {
    grid-template-columns: 1fr;
    gap: 16px;
  }

  .v6-course-card {
    border-radius: 22px;
  }

  .course-cover {
    height: 150px;
  }

  .card-body {
    padding: 18px;
  }

  .card-footer {
    padding: 14px 18px;
  }

  .add-box {
    height: 180px;
  }
}
</style>
