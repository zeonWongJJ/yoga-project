<template>
  <div class="platform-container">
    <div class="page-header">
      <div class="title-wrap">
        <h2 class="title">门店总览与控制</h2>
        <p class="subtitle">在此查看全平台已开通门店，管理其业务生命周期及 SaaS 功能授权</p>
      </div>
    </div>

    <el-card class="v6-table-card glass" v-loading="loading">
      <el-table :data="stores" style="width: 100%">
        <el-table-column prop="name" label="门店名称" width="200">
          <template #default="{ row }">
            <div class="store-name-cell">
              <span class="name">{{ row.name }}</span>
              <span class="merchant">商户: {{ row.merchant_name }}</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="business_status" label="业务状态" width="120">
          <template #default="{ row }">
            <el-tag :type="getStatusType(row.business_status)" size="small" effect="plain">
              {{ getStatusText(row.business_status) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="SaaS 功能包" width="300">
          <template #default="{ row }">
            <div class="features-cell">
              <el-tag v-for="f in row.activeFeatures" :key="f" size="small" class="f-tag">{{ f }}</el-tag>
              <el-link type="primary" :underline="false" @click="showFeatureConfig(row)">配置包</el-link>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="created_at" label="开通时间" width="180" />
        <el-table-column label="快捷操作" fixed="right">
          <template #default="{ row }">
            <el-button-group>
              <el-button size="small" @click="toggleStoreStatus(row)">
                {{ row.business_status === 'suspended' ? '恢复运营' : '暂停服务' }}
              </el-button>
              <el-button size="small" type="primary" plain @click="enterStoreView(row)">进入门店</el-button>
            </el-button-group>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 弹窗：功能包配置 (SaaS 核心) -->
    <el-dialog v-model="featureVisible" :title="`功能授权 - ${currentStore?.name}`" width="400px">
      <el-form label-position="left" label-width="120px">
        <el-divider content-position="left">经营模块</el-divider>
        <el-form-item label="瑜伽商城">
          <el-switch v-model="featureForm.mall" />
        </el-form-item>
        <el-form-item label="高级经营报表">
          <el-switch v-model="featureForm.advanced_stats" />
        </el-form-item>
        
        <el-divider content-position="left">营销工具</el-divider>
        <el-form-item label="限时秒杀">
          <el-switch v-model="featureForm.flash_sale" />
        </el-form-item>
        <el-form-item label="团购活动">
          <el-switch v-model="featureForm.group_buy" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="featureVisible = false">取消</el-button>
        <el-button type="primary" @click="saveFeatures">保存并下发</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted, reactive } from 'vue';
import { ElMessage, ElMessageBox } from 'element-plus';
import request from '../../utils/request';

const stores = ref([]);
const loading = ref(false);

const getStatusType = (s) => ({ active: 'success', trial: 'warning', suspended: 'danger' }[s] || 'info');
const getStatusText = (s) => ({ active: '运营中', trial: '试用期', suspended: '已挂起' }[s] || s);

const fetchData = async () => {
  loading.value = true;
  try {
    const list = await request.get('/platform/stores');
    // 这里简单处理：后续可联查功能包列表并合并
    stores.value = list.map(s => ({ ...s, activeFeatures: ['约课核心'] }));
  } finally {
    loading.value = false;
  }
};

const toggleStoreStatus = (row) => {
  const newStatus = row.business_status === 'suspended' ? 'active' : 'suspended';
  ElMessageBox.confirm(`确定要将门店「${row.name}」的状态变更为 ${getStatusText(newStatus)} 吗？`, '状态调整确认').then(async () => {
    await request.put(`/platform/stores/${row.id}/status`, { status: newStatus });
    ElMessage.success('调整成功');
    fetchData();
  });
};

// 功能包配置逻辑
const featureVisible = ref(false);
const currentStore = ref(null);
const featureForm = reactive({ mall: false, advanced_stats: false, flash_sale: false, group_buy: false });

const showFeatureConfig = async (row) => {
  currentStore.value = row;
  featureVisible.value = true;
  // 加载该店当前的功能包状态
  const config = await request.get(`/platform/stores/${row.id}/features`);
  // 初始化 Form
  Object.keys(featureForm).forEach(k => featureForm[k] = false);
  config.forEach(item => {
    if (featureForm.hasOwnProperty(item.feature_code)) {
      featureForm[item.feature_code] = !!item.enabled;
    }
  });
};

const saveFeatures = async () => {
  await request.put(`/platform/stores/${currentStore.value.id}/features`, { features: featureForm });
  ElMessage.success('授权已成功下发至门店');
  featureVisible.value = false;
};

const enterStoreView = (row) => {
  localStorage.setItem('v6_current_store_id', row.id);
  ElMessage.success(`正在进入「${row.name}」的视图...`);
  window.location.href = '/dashboard';
};

onMounted(fetchData);
</script>

<style scoped>
.platform-container { padding: 32px; background: #fcfaf7; min-height: 100vh; }
.page-header { margin-bottom: 32px; }
.title { font-size: 28px; font-weight: 900; color: #332d2b; margin: 0; }
.subtitle { color: #b5b0ae; font-size: 13px; margin-top: 8px; }

.v6-table-card { border-radius: 24px; border: none; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.store-name-cell .name { display: block; font-weight: 800; color: #333; }
.store-name-cell .merchant { font-size: 11px; color: #999; margin-top: 2px; }

.features-cell { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
.f-tag { border-radius: 6px; }
</style>
