<template>
  <div>
    <el-card>
      <template #header>
        <span>门店管理</span>
        <el-button type="primary" @click="handleAdd">新增门店</el-button>
      </template>
      <el-table :data="list" v-loading="loading">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="name" label="门店名称" />
        <el-table-column prop="address" label="地址" />
        <el-table-column prop="phone" label="电话" />
        <el-table-column label="操作" width="150">
          <template #default="{ row }">
            <el-button size="small" @click="handleEdit(row)">编辑</el-button>
            <el-button size="small" type="danger" @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import axios from 'axios'
import { ElMessage } from 'element-plus'

const list = ref([])
const loading = ref(false)

const fetchData = async () => {
  loading.value = true
  try {
    const res = await axios.get('/api/stores')
    list.value = res.data
  } catch (err) {
    ElMessage.error('获取数据失败')
  }
  loading.value = false
}

const handleAdd = () => { ElMessage.info('新增功能待实现') }
const handleEdit = (row) => { ElMessage.info('编辑功能待实现') }
const handleDelete = (row) => { ElMessage.info('删除功能待实现') }

onMounted(fetchData)
</script>