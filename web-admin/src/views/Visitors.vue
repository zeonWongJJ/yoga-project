<template>
  <div class="visitors-container">
    <div class="page-header-v2">
      <div class="header-info">
        <h2 class="title-v3">访客名录</h2>
        <p class="subtitle">这些是尚未办理会员卡的潜在客户，请及时跟进</p>
      </div>
    </div>

    <div v-loading="loading" class="visitor-grid-wrap">
      <el-empty v-if="visitors.length === 0" description="暂无访客记录" />
      <div class="visitor-cards">
        <div v-for="item in visitors" :key="item.phone" class="visitor-card">
          <div class="v-avatar-wrap">
            <el-avatar :size="64" :src="`https://api.dicebear.com/7.x/avataaars/svg?seed=${item.phone}`" />
          </div>
          <div class="v-info">
            <h3>{{ item.name || '神秘访客' }}</h3>
            <p>{{ item.phone }}</p>
            <div class="v-meta">
              <el-tag size="small" type="info" round>入店时间: {{ item.created_at?.split('T')[0] }}</el-tag>
            </div>
          </div>
          <div class="v-actions">
            <el-button type="primary" @click="handleIssue(item)" round size="small">办理会员卡</el-button>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import axios from 'axios'

const router = useRouter()
const visitors = ref([])
const loading = ref(false)

const fetchData = async () => {
  loading.value = true
  try {
    const res = await axios.get('/api/members', { params: { member_type: 'guest' } })
    visitors.value = res.data.success ? res.data.data : res.data
  } catch (e) {}
  loading.value = false
}

const handleIssue = (item) => {
  router.push(`/members/${item.phone}`) // 跳转到详情页进行开卡
}

onMounted(fetchData)
</script>

<style scoped>
.visitors-container { padding: 32px; background: white; min-height: 100%; }
.page-header-v2 { margin-bottom: 40px; }
.title-v3 { font-family: 'Playfair Display', serif; font-size: 28px; }
.subtitle { color: #B5B0AE; margin-top: 8px; }

.visitor-cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 20px; }
.visitor-card { 
  background: #FDF6F2; border-radius: 24px; padding: 24px; text-align: center;
  border: 1px solid rgba(239, 141, 101, 0.05); transition: all 0.3s;
}
.visitor-card:hover { transform: translateY(-5px); box-shadow: 0 10px 30px rgba(239, 141, 101, 0.1); }
.v-avatar-wrap { margin-bottom: 16px; }
.v-info h3 { margin: 0; font-size: 18px; }
.v-info p { color: #B5B0AE; margin: 4px 0 16px; }
.v-actions { margin-top: 20px; }
</style>
