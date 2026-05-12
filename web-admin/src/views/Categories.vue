<template>
  <div class="v6-categories-premium">
    <!-- 1. 瘦身头部 -->
    <header class="v6-compact-header">
      <div class="h-left">
        <h1 class="v6-title">分类管理 <small>Categories</small></h1>
        <div class="v6-header-tip">定义课程体系分类，方便习练者快速筛选</div>
      </div>
      <div class="h-right">
        <el-button type="primary" class="v6-btn-pill shadow-orange" @click="showAddDialog = true">
          <el-icon><Plus /></el-icon>新增分类
        </el-button>
      </div>
    </header>

    <!-- 2. 精瓷数据仓 -->
    <div class="v6-table-stage glass-card">
      <el-table :data="list" v-loading="loading" class="v6-clean-table">
        <el-table-column label="分类图标" width="120" align="center">
          <template #default="{ row }">
            <div class="v6-cat-icon">🏷️</div>
          </template>
        </el-table-column>
        <el-table-column prop="name" label="分类名称" width="200">
          <template #default="{ row }">
            <span class="v6-row-title">{{ row.name }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="description" label="分类描述" show-overflow-tooltip />
        <el-table-column label="操作" fixed="right" width="150">
          <template #default="{ row }">
            <div class="v6-row-actions">
              <el-button link type="danger" @click="handleDelete(row)">删除</el-button>
            </div>
          </template>
        </el-table-column>
      </el-table>
    </div>

    <!-- 3. 新增/编辑弹窗 -->
    <el-dialog v-model="showAddDialog" title="分类配置" width="460px" custom-class="v6-rounded-dialog">
      <el-form :model="form" label-position="top">
        <el-form-item label="分类名称" required>
          <el-input v-model="form.name" placeholder="如：流瑜伽、普拉提" />
        </el-form-item>
        <el-form-item label="分类描述">
          <el-input v-model="form.description" type="textarea" :rows="3" placeholder="简述该分类下的课程特色" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="showAddDialog = false" round>取消</el-button>
        <el-button type="primary" round class="v6-btn-pill shadow-orange" :loading="submitting" @click="submitAdd">确认保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue';
import { Plus } from '@element-plus/icons-vue';
import { ElMessage, ElMessageBox } from 'element-plus';
import { getCategories, addCategory, deleteCategory } from '../api/courses';

const list = ref([]);
const loading = ref(false);
const submitting = ref(false);
const showAddDialog = ref(false);
const form = ref({ name: '', description: '' });

const fetchData = async () => {
  loading.value = true;
  try {
    const res = await getCategories();
    list.value = res || [];
  } finally {
    loading.value = false;
  }
};

const submitAdd = async () => {
  if (!form.value.name) return ElMessage.warning('请输入分类名称');
  submitting.value = true;
  try {
    await addCategory(form.value);
    ElMessage.success('分类创建成功');
    showAddDialog.value = false;
    form.value = { name: '', description: '' };
    fetchData();
  } finally {
    submitting.value = false;
  }
};

const handleDelete = (row) => {
  ElMessageBox.confirm(`确认删除分类「${row.name}」吗？删除后不可恢复。`, '危险操作', {
    confirmButtonText: '确定删除',
    cancelButtonText: '取消',
    type: 'warning',
    confirmButtonClass: 'v6-danger-btn'
  }).then(async () => {
    try {
      await deleteCategory(row.id);
      ElMessage.success('分类已移除');
      fetchData();
    } catch (e) {
      // 错误已由拦截器处理
    }
  });
};

onMounted(fetchData);
</script>

<style scoped>
.v6-categories-premium { padding: 40px 60px; }

/* 🌟 紧凑头部 */
.v6-compact-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 40px; }
.h-left .v6-title { font-size: 28px; font-weight: 900; color: #332D2B; margin: 0; }
.h-left .v6-title small { font-size: 14px; color: #B5B0AE; font-weight: normal; margin-left: 8px; }
.v6-header-tip { font-size: 13px; color: #B5B0AE; margin-top: 5px; }

/* 🌟 数据仓 */
.v6-table-stage { padding: 20px; }
.v6-row-title { font-weight: 800; color: #332D2B; }
.v6-cat-icon { font-size: 20px; background: #FDFBF9; width: 40px; height: 40px; border-radius: 12px; display: flex; align-items: center; justify-content: center; margin: 0 auto; }

/* 基础样式 */
.glass-card { background: #fff; border-radius: 36px; border: 1px solid #F0EEEB; box-shadow: 0 10px 40px rgba(0,0,0,0.02); }
.v6-btn-pill { border-radius: 12px; background: #EF8D65; border: none; font-weight: 900; padding: 0 25px; height: 44px; }
.shadow-orange { box-shadow: 0 8px 16px rgba(239, 141, 101, 0.2); }
</style>
