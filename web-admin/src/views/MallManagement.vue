<template>
  <div class="v6-page-container">
    <div class="v6-header-actions">
      <div class="left">
        <h1 class="v6-title">周边商城 / Mall</h1>
        <p class="v6-subtitle">管理瑜伽周边、教辅器材与习练好物</p>
      </div>
      <div class="right">
        <el-button type="primary" class="v6-btn-primary" @click="handleAdd">
          <el-icon><Plus /></el-icon>上架商品
        </el-button>
      </div>
    </div>

    <!-- 1. 商品分类快速导航 -->
    <div class="mall-categories">
      <div 
        v-for="cat in ['全部', '教辅器材', '习练服饰', '健康轻食']" 
        :key="cat"
        class="cat-tag glass"
        :class="{ active: activeCat === cat }"
        @click="activeCat = cat"
      >
        {{ cat }}
      </div>
    </div>

    <!-- 2. 商品瀑布流列表 (V6 Pencil 设计) -->
    <div class="v6-content-card glass">
      <el-row :gutter="24">
        <el-col :span="6" v-for="i in 4" :key="i">
          <div class="product-card glass-card clickable">
            <div class="prod-image">
              <img :src="`https://picsum.photos/400/400?random=${i}`" />
              <div class="prod-tag">热销</div>
            </div>
            <div class="prod-info">
              <h3 class="prod-title">瑜伽辅助按摩球</h3>
              <p class="prod-desc">深层放松，小巧便携</p>
              <div class="prod-footer">
                <span class="price">¥128.00</span>
                <el-button link type="primary">编辑详情</el-button>
              </div>
            </div>
          </div>
        </el-col>
      </el-row>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { Plus } from '@element-plus/icons-vue'

const activeCat = ref('全部')
const handleAdd = () => {}
</script>

<style scoped>
.v6-page-container { padding: 40px; }
.v6-header-actions { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 30px; }
.v6-title { font-size: 32px; font-weight: 900; color: #333; }

.mall-categories { display: flex; gap: 15px; margin-bottom: 30px; }
.cat-tag { padding: 10px 24px; border-radius: 12px; font-size: 14px; cursor: pointer; transition: all 0.3s; }
.cat-tag.active { background: #ef8d65; color: #fff; border: none; }

.glass-card { background: rgba(255,255,255,0.4); border-radius: 32px; border: 1px solid rgba(255,255,255,0.6); overflow: hidden; margin-bottom: 24px; }
.prod-image { height: 200px; position: relative; }
.prod-image img { width: 100%; height: 100%; object-fit: cover; }
.prod-tag { position: absolute; top: 15px; left: 15px; background: #ef8d65; color: #fff; font-size: 10px; padding: 4px 10px; border-radius: 8px; }

.prod-info { padding: 20px; }
.prod-title { font-size: 16px; font-weight: bold; margin-bottom: 5px; }
.prod-desc { font-size: 12px; color: #999; margin-bottom: 15px; }
.prod-footer { display: flex; justify-content: space-between; align-items: center; }
.prod-footer .price { font-weight: 900; color: #ef8d65; font-size: 18px; }

.v6-btn-primary { border-radius: 15px; background: #ef8d65; border: none; height: 45px; }
.glass { backdrop-filter: blur(20px); }
</style>
