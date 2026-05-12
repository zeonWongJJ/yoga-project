<template>
  <div class="member-edit-container">
    <div class="page-header-v2">
      <div class="header-info">
        <el-button link @click="$router.back()"><el-icon><ArrowLeftBold /></el-icon> 返回名录</el-button>
        <h2 class="title-v3">{{ isEdit ? '编辑会员档案' : '录入新会员' }}</h2>
      </div>
    </div>

    <div class="form-wrapper">
      <el-form :model="form" label-position="top" class="custom-form">
        <el-row :gutter="40">
          <el-col :span="12">
            <el-form-item label="手机号码 (必填)" required>
              <el-input v-model="form.phone" placeholder="请输入会员手机号" :disabled="isEdit" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="真实姓名 (必填)" required>
              <el-input v-model="form.name" placeholder="请输入姓名" />
            </el-form-item>
          </el-col>
        </el-row>

        <el-row :gutter="40">
          <el-col :span="12">
            <el-form-item label="性别">
              <el-radio-group v-model="form.gender">
                <el-radio label="female">女性</el-radio>
                <el-radio label="male">男性</el-radio>
              </el-radio-group>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="出生日期">
              <el-date-picker v-model="form.birthday" type="date" value-format="YYYY-MM-DD" style="width:100%" />
            </el-form-item>
          </el-col>
        </el-row>

        <el-form-item label="内部备注">
          <el-input v-model="form.notes" type="textarea" :rows="4" placeholder="可以记录会员的身体情况、练习偏好等..." />
        </el-form-item>

        <div class="form-actions">
          <el-button @click="$router.back()" round>放弃修改</el-button>
          <el-button type="primary" @click="handleSubmit" round class="submit-btn">保存档案</el-button>
        </div>
      </el-form>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import axios from 'axios'
import { ElMessage } from 'element-plus'
import { ArrowLeftBold } from '@element-plus/icons-vue'

const route = useRoute()
const router = useRouter()
const isEdit = computed(() => !!route.params.phone)

const form = ref({
  phone: '',
  name: '',
  gender: 'female',
  birthday: '',
  notes: ''
})

const fetchData = async () => {
  if (!isEdit.value) return
  try {
    const res = await axios.get(`/api/members/${route.params.phone}`)
    if (res.data.success) form.value = res.data.data
  } catch (e) {}
}

const handleSubmit = async () => {
  if (!form.value.phone || !form.value.name) return ElMessage.warning('请填写必填项')
  try {
    if (isEdit.value) {
      await axios.put(`/api/members/${form.value.phone}`, form.value)
      ElMessage.success('更新成功')
    } else {
      await axios.post('/api/members', form.value)
      ElMessage.success('录入成功')
    }
    router.push('/members')
  } catch (e) { ElMessage.error('操作失败') }
}

onMounted(fetchData)
</script>

<style scoped>
.member-edit-container { padding: 32px; background: white; min-height: 100%; }
.form-wrapper { max-width: 800px; margin-top: 40px; }
.submit-btn { padding: 0 40px; height: 44px; background: #EF8D65; border: none; }
</style>
