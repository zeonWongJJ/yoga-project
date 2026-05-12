<template>
  <div class="platform-container">
    <div class="page-header">
      <div class="title-wrap">
        <h2 class="title">入驻申请管理</h2>
        <p class="subtitle">在这里审批新品牌的加盟申请，审批通过后系统将自动开通门店及商户账号</p>
      </div>
    </div>

    <div class="apps-grid" v-loading="loading">
      <el-empty v-if="list.length === 0" description="暂无待处理的申请项" />
      
      <el-table :data="list" style="width: 100%" class="v6-table">
        <el-table-column prop="brand_name" label="品牌/门店名称" width="220">
          <template #default="{ row }">
            <div class="brand-cell">
              <div class="b-name">{{ row.brand_name || row.store_name }}</div>
              <div class="b-addr">{{ row.address }}</div>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="联系人" width="180">
          <template #default="{ row }">
            <div class="contact-info">
              <span>{{ row.applicant_name }}</span>
              <small>{{ row.applicant_phone }}</small>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="120">
          <template #default="{ row }">
            <el-tag :type="getStatusType(row.status)" effect="dark" size="small">
              {{ getStatusText(row.status) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="created_at" label="提交时间" width="180" />
        <el-table-column label="操作" fixed="right">
          <template #default="{ row }">
            <div v-if="row.status === 'pending'" class="row-actions">
              <el-button type="success" size="small" round @click="handleApprove(row)">审批通过</el-button>
              <el-button type="danger" size="small" link @click="handleReject(row)">驳回</el-button>
            </div>
            <div v-else class="done-info">
              已于 {{ row.updated_at || '最近' }} 处理
            </div>
          </template>
        </el-table-column>
      </el-table>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue';
import { ElMessage, ElMessageBox } from 'element-plus';
import request from '../../utils/request';

const list = ref([]);
const loading = ref(false);

const getStatusType = (s) => ({ pending: 'warning', approved: 'success', rejected: 'danger' }[s] || 'info');
const getStatusText = (s) => ({ pending: '待审批', approved: '已准入', rejected: '已驳回' }[s] || s);

const fetchData = async () => {
  loading.value = true;
  try {
    const res = await request.get('/platform/applications');
    list.value = res || [];
  } finally {
    loading.value = false;
  }
};

const handleApprove = (row) => {
  ElMessageBox.confirm(
    `确定通过「${row.brand_name}」的入驻申请吗？<br><br>系统将自动：<br>1. 创建商户主体<br>2. 开通正式门店<br>3. 发放管理账号(${row.applicant_phone})`,
    '准入审批确认',
    { dangerouslyUseHTMLString: true, confirmButtonText: '通过并开通', type: 'success' }
  ).then(async () => {
    try {
      await request.post(`/platform/applications/${row.id}/approve`);
      ElMessage.success('审批完成，门店已开通');
      fetchData();
    } catch (e) {}
  });
};

onMounted(fetchData);
</script>

<style scoped>
.platform-container { padding: 32px; background: #fcfaf7; min-height: 100vh; }
.page-header { margin-bottom: 32px; }
.title { font-size: 28px; font-weight: 900; color: #332d2b; margin: 0; }
.subtitle { color: #b5b0ae; font-size: 13px; margin-top: 8px; }

.v6-table { background: white; border-radius: 24px; overflow: hidden; border: none; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.brand-cell .b-name { font-weight: 800; color: #333; }
.brand-cell .b-addr { font-size: 11px; color: #999; margin-top: 2px; }
.contact-info { display: flex; flex-direction: column; }
.contact-info small { color: #b5b0ae; font-size: 11px; }

.done-info { font-size: 12px; color: #b5b0ae; font-style: italic; }
</style>
