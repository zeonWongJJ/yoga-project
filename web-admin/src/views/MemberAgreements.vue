<template>
  <div class="v6-agreements-premium">
    <!-- 1. 数字化合规看板 -->
    <header class="v6-stats-board">
      <div class="stats-item glass-card animate-up">
        <div class="icon-wrap bg-orange"><el-icon><DocumentChecked /></el-icon></div>
        <div class="data">
          <div class="num">{{ stats.totalSigned }}</div>
          <div class="label">累计签署存证</div>
        </div>
      </div>
      <div class="stats-item glass-card animate-up" style="animation-delay: 0.1s">
        <div class="icon-wrap bg-purple"><el-icon><Warning /></el-icon></div>
        <div class="data">
          <div class="num">{{ stats.pendingCount }}</div>
          <div class="label">待签署会员</div>
        </div>
      </div>
      <div class="stats-item glass-card animate-up" style="animation-delay: 0.2s">
        <div class="icon-wrap bg-blue"><el-icon><PieChart /></el-icon></div>
        <div class="data">
          <div class="num">{{ stats.signRate }}%</div>
          <div class="label">全馆合规率</div>
        </div>
      </div>
    </header>

    <!-- 2. 搜索与筛选工具栏 -->
    <div class="v6-action-bar animate-up" style="animation-delay: 0.3s">
      <div class="bar-left">
        <h2 class="section-title">签署记录流水</h2>
        <p class="section-subtitle">每一份协议都具备法律级的数字化时间戳存证</p>
      </div>
      <div class="bar-right">
        <el-input
          v-model="searchQuery"
          placeholder="搜索会员、手机号或协议名..."
          class="v6-search-pill"
          :prefix-icon="Search"
          clearable
          @change="fetchData"
        />
        <el-button type="primary" link :icon="Refresh" @click="fetchData">刷新数据</el-button>
      </div>
    </div>

    <!-- 3. 精瓷版签署列表 -->
    <div v-loading="loading" class="v6-agreements-list">
      <el-empty v-if="list.length === 0" description="暂无签署记录" />
      
      <div v-for="(item, index) in list" :key="item.id" class="v6-agreement-row glass-card animate-up" :style="{animationDelay: `${0.4 + index * 0.05}s`}">
        <!-- 会员身份区 -->
        <div class="col-member">
          <el-avatar :size="48" :src="item.avatar || `https://api.dicebear.com/7.x/avataaars/svg?seed=${item.member_phone}`" />
          <div class="m-info">
            <span class="m-name">{{ item.member_name || '习练者' }}</span>
            <span class="m-phone">{{ item.member_phone }}</span>
          </div>
        </div>

        <!-- 协议详情区 -->
        <div class="col-agreement">
          <div class="t-title">{{ item.title }}</div>
          <div class="t-type">
             <el-tag size="small" :type="item.template_type === 'membership' ? 'primary' : 'warning'" effect="plain">
               {{ item.template_type === 'membership' ? '入会协议' : '专项协议' }}
             </el-tag>
          </div>
        </div>

        <!-- 签署状态区 -->
        <div class="col-status">
          <template v-if="item.status === 'signed'">
            <div class="status-seal signed">
              <el-icon><CircleCheckFilled /></el-icon>
              <span>存证生效</span>
            </div>
            <div class="sign-time">{{ formatDate(item.signed_at) }}</div>
          </template>
          <template v-else>
            <div class="status-seal pending">
              <el-icon><Clock /></el-icon>
              <span>待签署</span>
            </div>
            <div class="sign-time">下发于：{{ formatDate(item.created_at) }}</div>
          </template>
        </div>

        <!-- 操作区 -->
        <div class="col-actions">
          <el-button v-if="item.status === 'signed'" type="primary" link @click="viewCertificate(item)">查看凭证</el-button>
          <el-button v-else type="warning" link @click="remindMember(item)">提醒签署</el-button>
          <el-divider direction="vertical" />
          <el-button link @click="viewTemplate(item)">原文</el-button>
        </div>
      </div>
    </div>

    <!-- 4. 存证凭证抽屉 -->
    <el-drawer v-model="drawer.visible" title="数字化签署凭证" size="500px" custom-class="v6-glass-drawer">
      <div v-if="drawer.data" class="v6-certificate-panel">
        <div class="cert-header">
          <el-icon class="cert-icon"><Stamp /></el-icon>
          <h3>智策数字化存证</h3>
          <p>Certificate of Digital Signature</p>
        </div>
        
        <div class="cert-body">
          <div class="info-row"><span>签署会员：</span><strong>{{ drawer.data.member_name }}</strong></div>
          <div class="info-row"><span>手机号：</span><strong>{{ drawer.data.member_phone }}</strong></div>
          <div class="info-row"><span>协议名称：</span><strong>{{ drawer.data.title }}</strong></div>
          <div class="info-row"><span>存证时间：</span><strong>{{ drawer.data.signed_at }}</strong></div>
          <div class="info-row"><span>流水编号：</span><code class="cert-no">TXN_{{ drawer.data.id }}_2026_X</code></div>
          
          <div class="signature-area">
            <p>电子签名轨迹回放</p>
            <div class="sign-canvas">
               <span class="mock-sign">{{ drawer.data.member_name }}</span>
               <div class="seal-overlay">已核验</div>
            </div>
          </div>
        </div>
        
        <div class="cert-footer">
          <el-button type="primary" class="w-full shadow-orange" @click="downloadCert">下载存证 PDF</el-button>
        </div>
      </div>
    </el-drawer>
  </div>
</template>

<script setup>
import { ref, onMounted, reactive } from 'vue'
import { Search, Refresh, DocumentChecked, Warning, PieChart, CircleCheckFilled, Clock, Stamp } from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import request from '../utils/request'
import dayjs from 'dayjs'

const loading = ref(false)
const searchQuery = ref('')
const list = ref([])
const stats = reactive({ totalSigned: 0, pendingCount: 0, signRate: 0 })

const drawer = reactive({ visible: false, data: null })

const fetchData = async () => {
  loading.value = true
  try {
    // 🌟 由于这是一个复杂的聚合页面，我们一次性拉取所有协议记录
    const res = await request.get('/agreements/member/all') // 我们稍后在后端补全这个聚合接口
    if (res) {
      list.value = res
      // 计算统计
      const signed = res.filter(i => i.status === 'signed').length
      stats.totalSigned = signed
      stats.pendingCount = res.length - signed
      stats.signRate = res.length ? Math.round((signed / res.length) * 100) : 0
    }
  } finally {
    loading.value = false
  }
}

const formatDate = (d) => d ? dayjs(d).format('YYYY-MM-DD HH:mm') : '-'

const viewCertificate = (item) => {
  drawer.data = item
  drawer.visible = true
}

const remindMember = (item) => {
  ElMessage.success(`已向 ${item.member_phone} 发送签署提醒推送`)
}

const viewTemplate = (item) => {
  // 逻辑：弹窗显示原文
}

const downloadCert = () => ElMessage.info('存证 PDF 生成中...')

onMounted(fetchData)
</script>

<style scoped>
.v6-agreements-premium { padding: 40px 60px; background: #f9f8f6; min-height: 100%; }

/* 🌟 看板设计 */
.v6-stats-board { display: grid; grid-template-columns: repeat(3, 1fr); gap: 24px; margin-bottom: 48px; }
.stats-item { padding: 24px; display: flex; align-items: center; gap: 20px; }
.icon-wrap { width: 60px; height: 60px; border-radius: 20px; display: flex; align-items: center; justify-content: center; font-size: 28px; color: #fff; }
.bg-orange { background: linear-gradient(135deg, #ef8d65, #ffb199); }
.bg-purple { background: linear-gradient(135deg, #a29bfe, #c7c2fe); }
.bg-blue { background: linear-gradient(135deg, #74b9ff, #a2d2ff); }
.num { font-size: 32px; font-weight: 900; color: #332D2B; line-height: 1; }
.label { font-size: 13px; color: #B5B0AE; margin-top: 6px; font-weight: bold; }

/* 🌟 操作栏 */
.v6-action-bar { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 32px; }
.section-title { font-size: 22px; font-weight: 900; color: #332D2B; margin: 0; }
.section-subtitle { font-size: 13px; color: #B5B0AE; margin: 4px 0 0; }
.bar-right { display: flex; align-items: center; gap: 16px; }
.v6-search-pill { width: 320px; }

/* 🌟 协议行设计 */
.v6-agreements-list { display: flex; flex-direction: column; gap: 16px; }
.v6-agreement-row {
  padding: 24px 32px; display: flex; align-items: center; justify-content: space-between;
  transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
}
.v6-agreement-row:hover { transform: scale(1.01) translateY(-2px); box-shadow: 0 15px 30px rgba(0,0,0,0.05); }

.col-member { display: flex; align-items: center; gap: 16px; width: 220px; }
.m-info { display: flex; flex-direction: column; }
.m-name { font-size: 16px; font-weight: 900; color: #332D2B; }
.m-phone { font-size: 12px; color: #B5B0AE; font-weight: bold; }

.col-agreement { flex: 1; padding: 0 40px; }
.t-title { font-size: 15px; font-weight: 800; color: #5D5451; margin-bottom: 6px; }

.col-status { width: 180px; text-align: center; }
.status-seal { display: inline-flex; align-items: center; gap: 6px; padding: 6px 16px; border-radius: 100px; font-size: 12px; font-weight: 900; margin-bottom: 6px; }
.status-seal.signed { background: #f0f9eb; color: #67c23a; }
.status-seal.pending { background: #fff1eb; color: #ef8d65; }
.sign-time { font-size: 11px; color: #C7C1BD; }

.col-actions { width: 200px; display: flex; align-items: center; justify-content: flex-end; }

/* 🌟 凭证设计 */
.v6-certificate-panel { padding: 24px; }
.cert-header { text-align: center; margin-bottom: 40px; }
.cert-icon { font-size: 60px; color: var(--v6-primary); opacity: 0.2; }
.cert-header h3 { font-size: 22px; font-weight: 900; margin: 16px 0 4px; }
.cert-header p { font-size: 12px; color: #B5B0AE; letter-spacing: 2px; }

.cert-body { background: #FDFBF9; padding: 32px; border-radius: 24px; border: 1px dashed #E0DCD9; }
.info-row { display: flex; justify-content: space-between; margin-bottom: 16px; font-size: 14px; }
.info-row span { color: #7A7471; }
.cert-no { background: #F0EEEB; padding: 2px 8px; border-radius: 4px; font-family: monospace; }

.signature-area { margin-top: 40px; }
.signature-area p { font-size: 12px; color: #B5B0AE; margin-bottom: 12px; }
.sign-canvas {
  height: 120px; background: #fff; border-radius: 16px; border: 1px solid #F0EEEB;
  display: flex; align-items: center; justify-content: center; position: relative; overflow: hidden;
}
.mock-sign { font-family: 'Brush Script MT', cursive, serif; font-size: 40px; color: #1a1a1a; }
.seal-overlay {
  position: absolute; right: 20px; bottom: 10px; width: 60px; height: 60px;
  border: 2px solid rgba(255,0,0,0.3); border-radius: 50%; color: rgba(255,0,0,0.3);
  display: flex; align-items: center; justify-content: center; font-size: 10px; font-weight: 900;
  transform: rotate(-15deg);
}

.w-full { width: 100%; height: 54px; border-radius: 16px; font-weight: 900; }

/* 动画 */
.animate-up { animation: v6SlideUp 0.6s cubic-bezier(0.23, 1, 0.32, 1) both; }
@keyframes v6SlideUp {
  from { opacity: 0; transform: translateY(20px); }
  to { opacity: 1; transform: translateY(0); }
}

.glass-card { background: #fff; border-radius: 32px; border: 1px solid #F0EEEB; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
</style>
