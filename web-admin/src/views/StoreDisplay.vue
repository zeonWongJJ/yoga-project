<template>
  <div class="v6-studio-root animate-fade">
    <!-- 1. 顶部操作栏：极致极简 -->
    <header class="studio-header">
      <div class="h-left">
        <h1 class="h-title">门店装修 <small>STUDIO V6.3</small></h1>
        <p class="h-subtitle">配置门店档案，并实时装修 C 端小程序首页</p>
      </div>
      <div class="h-right">
        <el-button class="v6-btn-ghost" @click="fetchData">撤销修改</el-button>
        <el-button type="primary" class="v6-btn-publish" @click="handleSaveAll" :loading="saving">
          发布并应用至小程序
        </el-button>
      </div>
    </header>

    <div class="studio-workspace">
      <!-- 2. 左侧：配置流（参考截图布局） -->
      <section class="config-flow scroll-y">
        <div class="glass-island main-form-island">
          <el-form :model="storeForm" label-width="120px" class="v6-standard-form">
            
            <div class="form-section-title">基础档案</div>
            
            <el-form-item label="门店 Logo" class="v6-flex-item">
              <el-upload 
                action="/api/upload" 
                :show-file-list="false" 
                :headers="uploadHeaders"
                :on-success="handleLogoSuccess" 
                class="v6-avatar-uploader"
              >
                <div class="v6-avatar-flex">
                  <el-avatar :size="80" :src="getFullUrl(storeForm.logo_url)" class="v6-avatar-premium" />
                  <div class="avatar-tip">点击更换</div>
                </div>
              </el-upload>
            </el-form-item>

            <el-form-item label="* 门店名称">
              <el-input v-model="storeForm.name" placeholder="请输入门店全称" />
            </el-form-item>

            <el-form-item label="客服电话">
              <el-input v-model="storeForm.phone" placeholder="联系手机或座机" />
            </el-form-item>

            <el-form-item label="场馆介绍">
              <el-input v-model="storeForm.description" type="textarea" :rows="4" placeholder="写点什么吸引学员..." />
            </el-form-item>

            <el-form-item label="* 营业时间">
              <div class="flex items-center gap-4">
                <el-time-select v-model="storeForm.business_hours_start" start="06:00" step="00:15" end="23:45" style="width: 140px" />
                <span class="sep">-</span>
                <el-time-select v-model="storeForm.business_hours_end" start="06:00" step="00:15" end="23:45" style="width: 140px" />
              </div>
              <div class="week-picker mt-4">
                <el-checkbox-group v-model="storeForm.work_days">
                  <el-checkbox v-for="d in ['周一','周二','周三','周四','周五','周六','周日']" :key="d" :label="d">{{d}}</el-checkbox>
                </el-checkbox-group>
              </div>
            </el-form-item>

            <el-form-item label="门店设施">
              <div class="tag-group">
                <el-tag v-for="f in storeForm.facilities" :key="f" closable @close="removeTag('facilities', f)" class="v6-tag">{{f}}</el-tag>
                <el-button size="small" link type="primary" @click="addTag('facilities')">+ 选择设施</el-button>
              </div>
            </el-form-item>

            <el-form-item label="场馆标签">
              <div class="tag-group">
                <el-tag v-for="t in storeForm.tags" :key="t" closable @close="removeTag('tags', t)" type="warning" class="v6-tag">{{t}}</el-tag>
                <el-button size="small" link type="primary" @click="addTag('tags')">+ 选择标签</el-button>
              </div>
            </el-form-item>

            <el-form-item label="默认门店">
              <el-radio-group v-model="storeForm.is_default">
                <el-radio :label="1">是</el-radio>
                <el-radio :label="0">否</el-radio>
              </el-radio-group>
            </el-form-item>

            <el-form-item label="详细地址">
              <el-input v-model="storeForm.address" type="textarea" :rows="2" />
            </el-form-item>

            <!-- 🌟 补全：轮播图管理模块 -->
            <div class="form-section-title mt-10">轮播图管理</div>
            <div class="banner-manage-grid mt-4">
              <div v-for="(b, idx) in banners" :key="idx" class="banner-manage-item">
                <el-image :src="getFullUrl(b.image_url)" fit="cover" class="bm-img" />
                <div class="bm-del" @click="removeBanner(idx)"><el-icon><Close /></el-icon></div>
              </div>
              <el-upload 
                action="/api/upload" 
                :show-file-list="false" 
                :headers="uploadHeaders"
                :on-success="handleBannerSuccess" 
                class="bm-adder"
              >
                <div class="bm-plus">
                  <el-icon><Plus /></el-icon>
                  <span>添加轮播</span>
                </div>
              </el-upload>
            </div>
            <p class="g-tip">建议尺寸 750*400，最多上传 5 张</p>

            <div class="form-section-title mt-10">场馆相册</div>
            <div class="gallery-grid mt-4">
              <div v-for="(img, idx) in gallery" :key="idx" class="gallery-item">
                <el-image :src="getFullUrl(img)" fit="cover" class="g-img" />
                <div class="g-check"><el-icon><Check /></el-icon></div>
                <div class="g-del" @click="removeGallery(idx)"><el-icon><Close /></el-icon></div>
              </div>
              <el-upload 
                action="/api/upload" 
                :show-file-list="false" 
                :headers="uploadHeaders"
                :on-success="handleGallerySuccess" 
                class="g-adder"
              >
                <div class="g-plus"><el-icon><Plus /></el-icon></div>
              </el-upload>
            </div>
            <p class="g-tip">图片建议尺寸 750*1000</p>
          </el-form>
        </div>
      </section>

      <!-- 3. 右侧：1:1 C端同步预览区 -->
      <aside class="preview-area">
        <div class="iphone-16-frame">
          <div class="iphone-bezel">
            <div class="dynamic-island"></div>
            <div class="screen-content scroll-y" @dragover.prevent @drop="onDrop">
              
              <!-- 顶部问候：同步 C 端 -->
              <div class="c-header">
                <div class="c-user-info">
                  <div class="welcome">WELCOME BACK</div>
                  <div class="nickname">新会员8000</div>
                </div>
                <div class="c-bell"><el-icon><Bell /></el-icon></div>
              </div>

              <!-- 🌟 真实物理排序区 -->
              <div class="c-layout-stack">
                <div v-for="(comp, index) in layout" :key="comp" 
                     class="c-widget" :class="{'dragging': dragIndex === index}"
                     draggable="true" @dragstart="onDragStart(index)" @dragend="onDragEnd" @dragenter="onDragEnter(index)">
                  
                  <!-- 1. 轮播图组件 -->
                  <div v-if="comp === 'banners'" class="c-banners">
                    <el-carousel v-if="banners.length > 0" height="180px" arrow="never" class="v6-mini-carousel">
                      <el-carousel-item v-for="(item, idx) in banners" :key="idx">
                        <img :src="getFullUrl(item.image_url)" />
                      </el-carousel-item>
                    </el-carousel>
                    <div v-else class="empty-b">暂无轮播图</div>
                  </div>

                  <!-- 2. 预约卡片组件 -->
                  <div v-if="comp === 'booking_card'" class="c-booking-island">
                    <div class="b-left">
                      <div class="b-title">开启今日修习</div>
                      <div class="b-sub">FIND YOUR INNER PEACE</div>
                      <div class="v6-mini-btn">立即预约</div>
                    </div>
                    <div class="b-icon-mock">🌸</div>
                  </div>

                  <!-- 3. 动态列表组件 -->
                  <div v-if="comp === 'dynamics'" class="c-dynamics">
                    <div class="d-head"><span>门店动态</span><small>查看全部</small></div>
                    <div class="d-card">
                      <div class="d-img-mock"></div>
                      <div class="d-info">
                        <div class="d-title">今日份的流汗与拉伸</div>
                        <div class="d-desc">阴瑜伽真的太舒服了，感觉全身经络都被打开了...</div>
                      </div>
                    </div>
                  </div>

                  <!-- 4. 名师推荐组件 -->
                  <div v-if="comp === 'teachers'" class="c-teachers">
                    <div class="t-head">名师推荐</div>
                    <div class="t-list">
                      <div v-for="t in (teachers.length ? teachers : [1, 2, 3])" :key="t.id || t" class="t-item">
                        <div class="t-avatar">
                          <img v-if="t.avatar" :src="getFullUrl(t.avatar)" />
                          <span v-else>🧘</span>
                        </div>
                        <div class="t-name">{{ t.name || '瑜伽老师' }}</div>
                      </div>
                    </div>
                  </div>

                  <!-- DND 蒙层 -->
                  <div class="dnd-handle">长按拖动该模块位置</div>
                </div>
              </div>
            </div>

            <!-- 底部导航模拟 (固定在 bezel 底部) -->
            <div class="c-tab-bar">
              <div class="tab active"><el-icon><HomeFilled /></el-icon><span>首页</span></div>
              <div class="tab"><el-icon><Calendar /></el-icon><span>约课</span></div>
              <div class="tab"><el-icon><Wallet /></el-icon><span>卡包</span></div>
              <div class="tab"><el-icon><Compass /></el-icon><span>发现</span></div>
              <div class="tab"><el-icon><User /></el-icon><span>我的</span></div>
            </div>
          </div>
          <!-- 物理按钮 -->
          <div class="p-btn p-p"></div><div class="p-btn p-u"></div><div class="p-btn p-d"></div>
        </div>
        <div class="preview-caption">C 端首页实时同步预览</div>
      </aside>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { Plus, Close, Check, Bell, HomeFilled, Calendar, Wallet, Compass, User, MoreFilled, ArrowLeft } from '@element-plus/icons-vue'
import request from '../utils/request'
import { ElMessage, ElMessageBox } from 'element-plus'

const storeId = localStorage.getItem('v6_current_store_id') || '1'
const saving = ref(false)

// 🌟 修正：定义上传 Header，带上 Token 确保通过可能的网关限制
const uploadHeaders = {
  Authorization: `Bearer ${localStorage.getItem('v6_admin_token')}`
}

const banners = ref([])
const gallery = ref([])
const teachers = ref([])
const layout = ref(['banners', 'booking_card', 'dynamics', 'teachers'])

// 🌟 URL 补全工具
const getFullUrl = (url) => {
  if (!url) return ''
  if (url.startsWith('http')) return url
  return `${window.location.origin.replace(':5173', ':3000')}${url}`
}

const storeForm = ref({
  name: '', logo_url: '', phone: '', address: '', description: '',
  business_hours_start: '09:00', business_hours_end: '21:00',
  work_days: ['周一','周二','周三','周四','周五','周六','周日'],
  facilities: ['更衣室', '淋浴间', '免费茶点'],
  tags: ['零基础友好', '名师授课'],
  is_default: 1
})

// DND 原生引擎
const dragIndex = ref(-1)
const onDragStart = (i) => dragIndex.value = i
const onDragEnd = () => dragIndex.value = -1
const onDragEnter = (i) => {
  if (dragIndex.value === i) return
  const cur = layout.value[dragIndex.value]
  layout.value.splice(dragIndex.value, 1)
  layout.value.splice(i, 0, cur)
  dragIndex.value = i
}
const onDrop = () => {}

const fetchData = async () => {
  try {
    const sRes = await request.get(`/stores/${storeId}`)
    const bRes = await request.get(`/stores/${storeId}/banners`)
    const tRes = await request.get(`/staff?is_teacher=1`)
    const d = sRes.data || (sRes.id ? sRes : null)
    if (d) {
      Object.assign(storeForm.value, d)
      storeForm.value.phone = d.phone || d.manager_phone || ''
      if (d.home_layout) {
        const L = typeof d.home_layout === 'string' ? JSON.parse(d.home_layout) : d.home_layout
        if (Array.isArray(L) && !L.includes('teachers')) L.push('teachers')
        layout.value = L
      }
      if (d.gallery) gallery.value = typeof d.gallery === 'string' ? JSON.parse(d.gallery) : d.gallery
    }
    banners.value = Array.isArray(bRes) ? bRes : (bRes.data || [])
    teachers.value = Array.isArray(tRes) ? tRes : (tRes.data || [])
  } catch (e) {}
}

const handleBannerSuccess = (res) => {
  const url = res.url || (typeof res === 'string' ? res : '')
  if (url) banners.value.push({ image_url: url, sort_order: banners.value.length })
}

const handleLogoSuccess = (res) => {
  const url = res.url || (typeof res === 'string' ? res : '')
  if (url) storeForm.value.logo_url = url
}

const handleGallerySuccess = (res) => {
  const url = res.url || (typeof res === 'string' ? res : '')
  if (url) gallery.value.push(url)
}

const removeBanner = (idx) => banners.value.splice(idx, 1)
const removeGallery = (idx) => gallery.value.splice(idx, 1)

const addTag = (type) => {
  ElMessageBox.prompt('请输入名称', '添加').then(({ value }) => {
    if (value) storeForm.value[type].push(value)
  })
}

const removeTag = (type, tag) => {
  storeForm.value[type] = storeForm.value[type].filter(i => i !== tag)
}

const handleSaveAll = async () => {
  if (!storeForm.value.name) return ElMessage.warning('门店名称必填')
  saving.value = true
  try {
    const payload = {
      ...storeForm.value,
      home_layout: layout.value,
      gallery: gallery.value,
      business_hours: `${storeForm.value.business_hours_start}-${storeForm.value.business_hours_end}`
    }
    await request.put(`/stores/${storeId}`, payload)
    try { await request.post('/banners/sync', { banners: banners.value, store_id: storeId }) } catch (e) {}
    ElMessage.success('装修已发布，小程序同步生效')
    fetchData()
  } catch (e) { ElMessage.error('发布失败') }
  finally { saving.value = false }
}

onMounted(fetchData)
</script>

<style scoped>
.v6-studio-root { 
  padding: 40px; 
  height: 100%; 
  box-sizing: border-box; 
  display: flex; 
  flex-direction: column; 
  position: relative;
  overflow: hidden; 
}
.studio-header { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 40px; }
.h-title { font-size: 32px; font-weight: 900; color: #1a1a1a; margin: 0; }
.h-title small { font-size: 12px; color: #EF8D65; border: 1px solid #EF8D65; padding: 2px 8px; border-radius: 4px; margin-left: 10px; }
.h-subtitle { font-size: 14px; color: #B5B0AE; margin-top: 8px; }

.studio-workspace { display: flex; gap: 60px; flex: 1; overflow: hidden; justify-content: center; }
.config-flow { flex: 1; max-width: 800px; height: 100%; padding-bottom: 120px; }
.glass-island { background: #fff; border-radius: 40px; padding: 40px; box-shadow: 0 20px 60px rgba(0,0,0,0.02); }

.form-section-title { font-size: 18px; font-weight: 900; color: #332D2B; margin-bottom: 30px; position: relative; padding-left: 15px; }
.form-section-title::before { content: ""; position: absolute; left: 0; top: 4px; bottom: 4px; width: 4px; background: #EF8D65; border-radius: 4px; }

/* 🌟 全量样式深度覆盖：消除默认感 */
.v6-standard-form {
  --el-color-primary: #ef8d65;
  --el-color-primary-light-3: #f5af93;
  --el-color-primary-light-5: #f9c7b2;
  --el-color-primary-light-7: #fbd9cc;
  --el-color-primary-light-8: #fde6dd;
  --el-color-primary-light-9: #fef2ee;
}

/* 标签垂直居中与加粗 */
.v6-standard-form :deep(.el-form-item__label) {
  font-weight: 800;
  color: #7A7471;
  height: 40px;
  line-height: 40px !important;
  display: flex;
  align-items: center;
  padding-right: 20px !important;
}

.v6-standard-form :deep(.el-form-item__content) {
  line-height: 40px;
  display: flex;
  align-items: center;
}

/* 输入框与文本域美化 */
.v6-standard-form :deep(.el-input__wrapper),
.v6-standard-form :deep(.el-textarea__inner) {
  background: #FDFBF9 !important;
  border: 1px solid #F0EBE8 !important;
  border-radius: 12px !important;
  box-shadow: none !important;
  transition: all 0.3s;
  padding: 8px 15px;
}

.v6-standard-form :deep(.el-input__wrapper.is-focus),
.v6-standard-form :deep(.el-textarea__inner:focus) {
  border-color: #ef8d65 !important;
  background: #fff !important;
  box-shadow: 0 0 0 1px #ef8d65 inset !important;
}

/* 复选框与单选框美化 */
.v6-standard-form :deep(.el-checkbox__inner),
.v6-standard-form :deep(.el-radio__inner) {
  border-radius: 4px;
}

.v6-standard-form :deep(.el-checkbox__label),
.v6-standard-form :deep(.el-radio__label) {
  font-weight: 700;
  color: #7A7471;
}

.v6-standard-form :deep(.el-checkbox.is-checked .el-checkbox__label),
.v6-standard-form :deep(.el-radio.is-checked .el-radio__label) {
  color: #ef8d65;
}

/* 时间选择器对齐补强 */
.v6-standard-form :deep(.el-time-select) {
  width: 140px !important;
}

.sep { margin: 0 10px; color: #B5B0AE; font-weight: bold; }

/* 修复对齐 */
.v6-avatar-flex { display: flex; align-items: center; gap: 20px; }
.avatar-tip { font-size: 14px; color: #B5B0AE; font-weight: bold; cursor: pointer; }

/* 表单细节 */
.v6-avatar-premium { border: 4px solid #F9F8F6; box-shadow: 0 10px 25px rgba(0,0,0,0.05); cursor: pointer; transition: 0.3s; }
.v6-avatar-premium:hover { transform: scale(1.05); border-color: #EF8D65; }
.tag-group { display: flex; flex-wrap: wrap; gap: 8px; }
.v6-tag { border-radius: 100px; padding: 0 15px; border: none; background: #F9F8F6; color: #7D7471; font-weight: 600; }

/* 🌟 轮播图管理样式 */
.banner-manage-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 15px; }
.banner-manage-item { position: relative; border-radius: 20px; overflow: hidden; height: 120px; border: 1px solid #eee; background: #F9F8F6; }
.bm-img { width: 100%; height: 100%; }
.bm-del { position: absolute; inset: 0; background: rgba(0,0,0,0.4); display: flex; align-items: center; justify-content: center; color: #fff; opacity: 0; transition: 0.3s; cursor: pointer; }
.banner-manage-item:hover .bm-del { opacity: 1; }
.bm-adder { border: 2px dashed #eee; border-radius: 20px; height: 120px; display: flex; align-items: center; justify-content: center; cursor: pointer; transition: 0.3s; }
.bm-adder:hover { border-color: #EF8D65; color: #EF8D65; background: #FFF9F7; }
.bm-plus { display: flex; flex-direction: column; align-items: center; gap: 8px; font-size: 12px; font-weight: bold; color: #B5B0AE; }
.bm-plus .el-icon { font-size: 24px; }

/* 相册风格 */
.gallery-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 15px; }
.gallery-item { position: relative; border-radius: 20px; overflow: hidden; height: 120px; border: 1px solid #eee; }
.g-check { position: absolute; top: 8px; right: 8px; background: #55efc4; color: #fff; width: 20px; height: 20px; border-radius: 50%; display: flex; align-items: center; justify-content: center; font-size: 12px; }
.g-del { position: absolute; inset: 0; background: rgba(0,0,0,0.4); display: flex; align-items: center; justify-content: center; color: #fff; opacity: 0; transition: 0.3s; cursor: pointer; }
.gallery-item:hover .g-del { opacity: 1; }
.g-adder { height: 120px; border: 2px dashed #eee; border-radius: 20px; display: flex; align-items: center; justify-content: center; cursor: pointer; }
.g-adder:hover { border-color: #EF8D65; color: #EF8D65; }
.g-tip { font-size: 12px; color: #ccc; margin-top: 15px; }

/* iPhone 16 Pro 模型：绝对同步版 */
.preview-area { width: 400px; position: sticky; top: 0; }
.iphone-16-frame { width: 340px; height: 690px; background: #1a1a1a; border-radius: 58px; padding: 12px; position: relative; box-shadow: 0 40px 100px rgba(0,0,0,0.15); }
.iphone-bezel { width: 100%; height: 100%; background: #F9F8F6; border-radius: 46px; overflow: hidden; position: relative; border: 1px solid #000; }
.dynamic-island { width: 90px; height: 28px; background: #000; border-radius: 20px; position: absolute; top: 12px; left: 50%; transform: translateX(-50%); z-index: 100; }

/* 手机内 C 端 UI 同步 */
.screen-content { height: calc(100% - 80px); display: flex; flex-direction: column; }
.scroll-y { overflow-y: auto; overflow-x: hidden; scroll-behavior: smooth; }
.scroll-y::-webkit-scrollbar { width: 0; }
.c-header { padding: 50px 20px 20px; display: flex; justify-content: space-between; align-items: center; background: #F9F8F6; }
.welcome { font-size: 10px; color: #B5B0AE; letter-spacing: 1px; }
.nickname { font-size: 20px; font-weight: 900; color: #332D2B; }
.c-bell { width: 40px; height: 40px; background: #fff; border-radius: 50%; display: flex; align-items: center; justify-content: center; box-shadow: 0 5px 15px rgba(0,0,0,0.03); }

.c-widget { position: relative; margin-bottom: 20px; cursor: grab; transition: 0.3s; }
.c-widget:hover { transform: scale(0.98); }
.c-widget.dragging { opacity: 0.2; }
.dnd-handle { position: absolute; inset: 0; background: rgba(239,141,101,0.8); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 10px; font-weight: bold; opacity: 0; transition: 0.2s; border-radius: 20px; z-index: 10; }
.c-widget:active .dnd-handle { opacity: 1; }

.c-banners { height: 180px; margin: 0 15px; border-radius: 24px; overflow: hidden; background: #eee; }
.c-banners img { width: 100%; height: 100%; object-fit: cover; }

/* 🌟 模拟器轮播图美化 */
.v6-mini-carousel :deep(.el-carousel__button) {
  width: 6px !important;
  height: 6px !important;
  border-radius: 50% !important;
  background-color: #EF8D65 !important;
  opacity: 0.3;
}
.v6-mini-carousel :deep(.is-active .el-carousel__button) {
  width: 18px !important;
  border-radius: 10px !important;
  opacity: 1;
}
.v6-mini-carousel :deep(.el-carousel__indicators--horizontal) {
  bottom: 10px;
}

.c-booking-island { margin: 0 15px; background: linear-gradient(135deg, #EF8D65, #FFB08E); border-radius: 32px; padding: 25px; display: flex; justify-content: space-between; align-items: center; color: #fff; }
.b-title { font-size: 18px; font-weight: 900; }
.b-sub { font-size: 9px; opacity: 0.8; margin-bottom: 15px; }
.v6-mini-btn { background: #fff; color: #EF8D65; padding: 6px 20px; border-radius: 100px; font-size: 11px; font-weight: 900; display: inline-block; }
.b-icon-mock { font-size: 40px; opacity: 0.3; }

.c-dynamics { padding: 0 20px; }
.d-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 15px; }
.d-head span { font-size: 16px; font-weight: 900; }
.d-head small { font-size: 11px; color: #B5B0AE; }
.d-card { background: #fff; border-radius: 24px; padding: 12px; display: flex; gap: 12px; box-shadow: 0 10px 30px rgba(0,0,0,0.03); }
.d-img-mock { width: 60px; height: 60px; background: #eee; border-radius: 16px; flex-shrink: 0; }
.d-title { font-size: 13px; font-weight: 900; }
.d-desc { font-size: 10px; color: #999; margin-top: 4px; }

.c-teachers { padding: 0 20px; }
.t-head { font-size: 16px; font-weight: 900; margin-bottom: 15px; }
.t-list { display: flex; gap: 15px; overflow-x: auto; padding-bottom: 10px; }
.t-list::-webkit-scrollbar { display: none; }
.t-item { display: flex; flex-direction: column; align-items: center; gap: 8px; flex-shrink: 0; }
.t-avatar { width: 50px; height: 50px; background: #FDF6F2; border-radius: 50%; overflow: hidden; display: flex; align-items: center; justify-content: center; font-size: 20px; }
.t-avatar img { width: 100%; height: 100%; object-fit: cover; }
.t-name { font-size: 11px; font-weight: 900; color: #332D2B; }

.c-tab-bar { position: absolute; bottom: 0; width: 100%; height: 80px; background: #fff; display: flex; justify-content: space-around; padding-top: 10px; border-top: 1px solid #f0f0f0; box-shadow: 0 -5px 20px rgba(0,0,0,0.02); z-index: 50; }
.tab { display: flex; flex-direction: column; align-items: center; gap: 4px; color: #ccc; }
.tab span { font-size: 10px; }
.tab.active { color: #EF8D65; }
.tab.active .el-icon { background: rgba(239,141,101,0.1); width: 40px; height: 32px; border-radius: 12px; display: flex; align-items: center; justify-content: center; }

/* 物理按键 */
.p-btn { position: absolute; background: #1a1a1a; width: 3px; border-radius: 2px; }
.p-p { height: 80px; right: -3px; top: 180px; }
.p-u { height: 45px; left: -3px; top: 130px; }
.p-d { height: 45px; left: -3px; top: 190px; }

.preview-caption { text-align: center; margin-top: 20px; color: #B5B0AE; font-size: 13px; font-weight: bold; }
.v6-btn-publish { border-radius: 100px; height: 50px; padding: 0 35px; font-weight: 900; background: #EF8D65 !important; border: none; box-shadow: 0 10px 20px rgba(239,141,101,0.3); }
.v6-btn-ghost { border-radius: 100px; height: 50px; padding: 0 25px; border: 1.5px solid #F0EEEB; font-weight: bold; color: #B5B0AE; }

@media (max-width: 768px) {
  .v6-studio-root {
    min-height: 100%;
    height: auto;
    padding: 16px 12px 32px;
    overflow: visible;
  }

  .studio-header {
    display: flex;
    flex-direction: column;
    align-items: stretch;
    gap: 14px;
    margin-bottom: 18px;
  }

  .h-title {
    font-size: 24px;
    line-height: 1.25;
  }

  .h-title small {
    display: inline-flex;
    margin-left: 6px;
    vertical-align: middle;
  }

  .h-subtitle {
    font-size: 12px;
    line-height: 1.5;
  }

  .h-right {
    display: grid;
    grid-template-columns: 1fr;
    gap: 10px;
    width: 100%;
  }

  .h-right .el-button,
  .v6-btn-publish,
  .v6-btn-ghost {
    width: 100%;
    height: 46px;
    margin-left: 0 !important;
    padding: 0 18px;
  }

  .studio-workspace {
    display: flex;
    flex-direction: column;
    gap: 18px;
    overflow: visible;
    justify-content: flex-start;
  }

  .config-flow {
    order: 1;
    max-width: none;
    width: 100%;
    height: auto;
    padding-bottom: 0;
    overflow: visible;
  }

  .preview-area {
    order: 2;
    width: 100%;
    position: static;
    display: flex;
    flex-direction: column;
    align-items: center;
    padding: 6px 0 24px;
  }

  .glass-island {
    border-radius: 22px;
    padding: 18px 14px;
    box-shadow: 0 10px 30px rgba(0,0,0,0.03);
  }

  .form-section-title {
    font-size: 16px;
    margin: 24px 0 18px;
  }

  .form-section-title:first-child {
    margin-top: 0;
  }

  .v6-standard-form :deep(.el-form-item) {
    display: block;
    margin-bottom: 18px;
  }

  .v6-standard-form :deep(.el-form-item__label) {
    width: auto !important;
    justify-content: flex-start;
    height: auto;
    line-height: 1.4 !important;
    margin-bottom: 8px;
    padding-right: 0 !important;
  }

  .v6-standard-form :deep(.el-form-item__content) {
    display: block;
    line-height: 1.4;
  }

  .v6-standard-form :deep(.el-time-select) {
    width: 100% !important;
  }

  .v6-flex-item .v6-avatar-flex {
    align-items: center;
  }

  .v6-standard-form :deep(.flex.items-center) {
    display: grid !important;
    grid-template-columns: 1fr auto 1fr;
    gap: 8px !important;
    align-items: center;
  }

  .week-picker :deep(.el-checkbox-group) {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 6px 10px;
  }

  .week-picker :deep(.el-checkbox) {
    margin-right: 0;
  }

  .tag-group {
    align-items: center;
  }

  .banner-manage-grid,
  .gallery-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 10px;
  }

  .banner-manage-item,
  .bm-adder,
  .gallery-item,
  .g-adder {
    height: 104px;
    border-radius: 16px;
  }

  .iphone-16-frame {
    width: min(340px, calc(100vw - 48px));
    height: min(690px, calc((100vw - 48px) * 2.03));
    max-height: 690px;
    border-radius: 42px;
    padding: 9px;
    box-shadow: 0 24px 60px rgba(0,0,0,0.12);
  }

  .iphone-bezel {
    border-radius: 34px;
  }

  .dynamic-island {
    top: 10px;
    width: 78px;
    height: 24px;
  }

  .c-header {
    padding: 44px 18px 18px;
  }

  .c-booking-island {
    border-radius: 24px;
    padding: 20px;
  }

  .preview-caption {
    margin-top: 12px;
    font-size: 12px;
  }

  .p-btn {
    display: none;
  }
}
</style>
