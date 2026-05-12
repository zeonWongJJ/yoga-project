<template>
  <div class="card-edit-container">
    <div class="page-header-v2">
      <div class="header-info">
        <el-button link @click="$router.push('/cards')"><el-icon><ArrowLeftBold /></el-icon> 返回列表</el-button>
        <h2 class="title-v3">{{ isEdit ? '修改卡项配置' : '设计新会员卡' }}</h2>
      </div>
    </div>

    <div class="form-wrapper">
      <el-form :model="form" label-position="top" class="custom-form">
        <el-row :gutter="40">
          <el-col :span="12">
            <el-form-item label="卡项名称" required>
              <el-input v-model="form.name" placeholder="如：至尊瑜伽年卡 / 10次入门卡" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="卡项类型" required>
              <el-select v-model="form.type" style="width:100%">
                <el-option label="次数卡 (扣减次数)" value="count" />
                <el-option label="储值卡 (扣减余额)" value="value" />
                <el-option label="期限卡 (有效期内无限次)" value="duration" />
              </el-select>
            </el-form-item>
          </el-col>
        </el-row>

        <el-row :gutter="40">
          <el-col :span="12">
            <el-form-item label="销售价格 (元)" required>
              <el-input-number v-model="form.price" :min="0" style="width:100%" />
            </el-form-item>
          </el-col>
          
          <el-col :span="12">
            <el-form-item label="有效天数 (办卡起算)" required>
              <el-input-number v-model="form.validity_days" :min="1" style="width:100%" />
            </el-form-item>
          </el-col>
        </el-row>

        <el-row :gutter="40">
          <el-col :span="12" v-if="form.type === 'count'">
            <el-form-item label="包含次数" required>
              <el-input-number v-model="form.total_count" :min="1" style="width:100%" />
            </el-form-item>
          </el-col>
          <el-col :span="12" v-if="form.type === 'value'">
            <el-form-item label="账户面值 (元)" required>
              <el-input-number v-model="form.total_value" :min="100" style="width:100%" />
            </el-form-item>
          </el-col>
        </el-row>

        <el-form-item label="V6 权益说明 (用于用户端弹窗显示)">
          <el-input 
            v-model="form.description" 
            type="textarea" 
            :rows="4" 
            placeholder="请详细描述会员权益，如：支持跨店、支持请假、包含赠送礼包等" 
          />
        </el-form-item>

        <el-form-item label="适用课程 (可预约范围)" required>
          <div class="course-selector-box">
            <el-checkbox-group v-model="form.bound_courses">
              <el-checkbox v-for="c in allCourses" :key="c.id" :label="c.id" border class="course-check">
                {{ c.name }} <small>({{ c.category_name }})</small>
              </el-checkbox>
            </el-checkbox-group>
          </div>
        </el-form-item>

        <el-row :gutter="40">
          <el-col :span="12">
            <el-form-item label="售卖控制">
              <el-switch 
                v-model="form.is_published" 
                active-text="发布到用户端售卖" 
                inactive-text="仅在后台可见" 
                :active-value="1" 
                :inactive-value="0" 
              />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="配置状态">
              <el-switch 
                v-model="form.status" 
                active-text="配置已启用" 
                inactive-text="配置已禁用" 
                :active-value="1" 
                :inactive-value="0" 
              />
            </el-form-item>
          </el-col>
        </el-row>

        <div class="form-actions">
          <el-button @click="$router.push('/cards')" round>放弃</el-button>
          <el-button type="primary" @click="handleSubmit" round class="submit-btn">
            {{ isEdit ? '保存修改' : '发布卡项' }}
          </el-button>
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
const isEdit = computed(() => !!route.params.id)

const allCourses = ref([])
const form = ref({
  name: '',
  description: '',
  type: 'count',
  price: 0,
  total_count: 10,
  total_value: 0,
  validity_days: 365,
  bound_courses: [],
  is_published: 1,
  status: 1
})

const fetchCourses = async () => {
  try {
    const res = await axios.get('/api/courses')
    // 兼容可能包装在 data 字段中的返回
    allCourses.value = res.data.data || res.data
  } catch (e) {}
}

const fetchData = async () => {
  if (!isEdit.value) return
  try {
    const res = await axios.get(`/api/cards/${route.params.id}`)
    if (res.data.success) {
      const data = res.data.data
      
      // 核心修复：更健壮的 JSON 解析逻辑
      if (data.bound_courses) {
        if (typeof data.bound_courses === 'string') {
          try {
            data.bound_courses = JSON.parse(data.bound_courses)
          } catch (e) {
            data.bound_courses = []
          }
        }
      } else {
        data.bound_courses = []
      }
      
      form.value = { ...form.value, ...data }
    }
  } catch (e) {}
}

const handleSubmit = async () => {
  if (!form.value.name) return ElMessage.warning('请填写卡项名称')
  if (form.value.bound_courses.length === 0) return ElMessage.warning('请至少选择一门适用课程')
  
  try {
    // 接口已升级，直接发送对象，后端会处理 JSON
    if (isEdit.value) await axios.post('/api/cards', { ...form.value, id: route.params.id })
    else await axios.post('/api/cards', form.value)
    ElMessage.success(isEdit.value ? '修改已保存' : '新卡项已发布')
    router.push('/cards')
  } catch (e) { ElMessage.error('操作失败') }
}

onMounted(() => { fetchCourses(); fetchData() })
</script>

<style scoped>
.card-edit-container { padding: 32px; background: white; min-height: 100%; }
.form-wrapper { max-width: 900px; margin-top: 40px; }
.course-selector-box { background: #FDF6F2; padding: 24px; border-radius: 20px; border: 1px dashed #EF8D6540; }
.course-check { margin-bottom: 12px; margin-right: 12px !important; background: white; border-radius: 12px !important; }
.submit-btn { padding: 0 40px; height: 44px; background: #EF8D65; border: none; font-weight: 700; }
.title-v3 { margin: 16px 0; font-family: "Serif", serif; color: #332D2B; }
</style>
