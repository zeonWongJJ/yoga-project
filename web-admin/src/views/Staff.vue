<template>
  <div class="v6-staff-grid-page" v-loading="loading">
    <!-- 1. 极致瘦身头部 -->
    <header class="v6-compact-header">
      <div class="h-left">
        <h1 class="v6-title">教练团队 <small>Teachers</small></h1>
        <div class="v6-header-tip">管理全馆导师档案、教学年限及专业擅长</div>
      </div>
      <div class="h-right">
        <el-button type="primary" class="v6-btn-pill shadow-orange" @click="router.push('/staff/add')">
          <el-icon><Plus /></el-icon>入驻新导师
        </el-button>
      </div>
    </header>

    <!-- 2. 精瓷版网格：告别“霸道”布局 -->
    <div class="v6-staff-matrix">
      <div 
        v-for="s in list" 
        :key="s.id" 
        class="v6-teacher-card glass-card"
        @click="router.push(`/staff/edit/${s.id}`)"
      >
        <div class="card-visual">
          <el-avatar :size="72" :src="s.avatar" class="t-avatar shadow-orange">
            {{ s.name?.charAt(0) }}
          </el-avatar>
          <div class="t-gender-tag" :class="s.gender"></div>
        </div>
        
        <div class="card-content">
          <h2 class="t-name">{{ s.name }}</h2>
          <p class="t-exp">{{ s.teaching_years }}年教学经验</p>
          <el-divider border-style="dashed" class="compact-div" />
          <div class="t-expertise">
            <span v-for="tag in parseExpertise(s.expertise)" :key="tag" class="t-tag">
              {{ tag }}
            </span>
          </div>
        </div>

        <!-- 装饰性：鼠标滑过显示的更多提示 -->
        <div class="card-hover-hint">
          <span>点击编辑资料 &gt;</span>
        </div>
      </div>

      <!-- 快捷添加位 -->
      <div class="v6-teacher-card add-box" @click="router.push('/staff/add')">
        <el-icon class="icon"><Plus /></el-icon>
        <span>添加导师</span>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { Plus } from '@element-plus/icons-vue'
import { getStaffList } from '../api/staff'

const router = useRouter()
const list = ref([])
const loading = ref(false)

const fetchData = async () => {
  loading.value = true
  try {
    const res = await getStaffList({ is_teacher: true })
    list.value = res || []
  } finally {
    loading.value = false
  }
}

const parseExpertise = (str) => {
  if (!str) return []
  return str.split(/[,，]/).slice(0, 2) // 只展示前两个标签，保持整洁
}

onMounted(fetchData)
</script>

<style scoped>
.v6-staff-grid-page { padding: 40px 60px; }

/* 🌟 紧凑型头部 */
.v6-compact-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 50px; }
.h-left .v6-title { font-size: 28px; font-weight: 900; color: #332D2B; margin: 0; }
.h-left .v6-title small { font-size: 14px; color: #B5B0AE; font-weight: normal; margin-left: 8px; }
.v6-header-tip { font-size: 13px; color: #B5B0AE; margin-top: 5px; }

/* 🌟 导师矩阵：收敛、高效、精致 */
.v6-staff-matrix { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 30px; }

.v6-teacher-card {
  background: #ffffff; border-radius: 32px; padding: 30px 24px; text-align: center;
  border: 1px solid #F0EEEB; transition: all 0.4s cubic-bezier(0.23, 1, 0.32, 1);
  position: relative; overflow: hidden; cursor: pointer;
}
.v6-teacher-card:hover { transform: translateY(-10px); box-shadow: 0 20px 40px rgba(180, 160, 150, 0.08); border-color: #EF8D65; }

.card-visual { position: relative; width: 72px; height: 72px; margin: 0 auto 20px; }
.t-avatar { border: 3px solid #fff; box-shadow: 0 10px 20px rgba(0,0,0,0.05); }

.t-gender-tag { position: absolute; bottom: 0; right: 0; width: 14px; height: 14px; border-radius: 50%; border: 2px solid #fff; }
.t-gender-tag.female { background: #ff4d4f; }
.t-gender-tag.male { background: #1890ff; }

.t-name { font-size: 18px; font-weight: 900; color: #332D2B; margin: 0 0 8px; }
.t-exp { font-size: 12px; color: #B5B0AE; font-weight: 800; }

.compact-div { margin: 20px 0; }

.t-expertise { display: flex; flex-wrap: wrap; justify-content: center; gap: 8px; }
.t-tag { font-size: 11px; font-weight: 800; color: #EF8D65; background: #FDF6F2; padding: 4px 12px; border-radius: 8px; }

.card-hover-hint { 
  position: absolute; bottom: -40px; left: 0; right: 0; height: 40px; background: #EF8D65;
  color: #fff; font-size: 11px; font-weight: 900; display: flex; align-items: center; justify-content: center;
  transition: all 0.3s;
}
.v6-teacher-card:hover .card-hover-hint { bottom: 0; }

.add-box { 
  border: 2px dashed #F0EEEB; background: transparent; display: flex; flex-direction: column; align-items: center; justify-content: center;
  color: #B5B0AE; font-weight: 900; gap: 10px;
}
.add-box:hover { border-color: #EF8D65; color: #EF8D65; background: #FDF6F2; }
.add-box .icon { font-size: 32px; }

/* 基础样式 */
.glass-card { background: #fff; border-radius: 32px; border: 1px solid #F0EEEB; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.v6-btn-pill { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; padding: 0 25px; height: 44px; }
.shadow-orange { box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2); }

@media (max-width: 768px) {
  .v6-staff-grid-page {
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

  .v6-staff-matrix {
    grid-template-columns: 1fr;
    gap: 16px;
  }

  .v6-teacher-card {
    border-radius: 22px;
    padding: 24px 18px;
  }

  .card-hover-hint {
    position: static;
    margin: 20px -18px -24px;
    height: 38px;
  }
}
</style>
