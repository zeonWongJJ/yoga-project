<template>
  <!-- 🌟 全局根容器：根据路由判断是否显示侧边栏框架 -->
  <div class="v6-liquid-root" :class="{ 'is-login': isLoginPage }">
    
    <!-- 1. 登录页模式：纯净沉浸 -->
    <template v-if="isLoginPage">
      <router-view />
    </template>

    <!-- 2. 管理页模式：悬浮液态玻框架 -->
    <template v-else>
      <div class="v6-ambient-bg">
        <div class="glow-blob b1"></div>
        <div class="glow-blob b2"></div>
        <div class="glow-blob b3"></div>
      </div>

      <header class="v6-mobile-topbar">
        <button class="mobile-icon-btn" type="button" @click="mobileMenuVisible = true" aria-label="打开菜单">
          <el-icon><Menu /></el-icon>
        </button>
        <div class="mobile-brand">
          <span class="mobile-title">{{ storeInfo.name || '智策后台' }}</span>
          <span class="mobile-subtitle">{{ currentMenuTitle }}</span>
        </div>
        <el-dropdown trigger="click" @command="handleUserCommand">
          <button class="mobile-avatar-btn" type="button" aria-label="用户菜单">
            <el-avatar :size="30" src="https://api.dicebear.com/7.x/avataaars/svg?seed=admin" />
          </button>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="profile">个人中心</el-dropdown-item>
              <el-dropdown-item command="store">门店设置</el-dropdown-item>
              <el-dropdown-item divided command="logout" style="color: #ff4d4f">退出登录</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
      </header>

      <el-drawer
        v-model="mobileMenuVisible"
        direction="ltr"
        size="86%"
        :with-header="false"
        custom-class="v6-mobile-drawer"
      >
        <div class="mobile-drawer-shell">
          <div class="mobile-drawer-head">
            <div>
              <div class="drawer-brand">{{ storeInfo.name || '智策演示店' }}</div>
              <div class="drawer-role">{{ userInfo.real_name || '管理员' }} · 门店管理</div>
            </div>
            <button class="mobile-icon-btn" type="button" @click="mobileMenuVisible = false" aria-label="关闭菜单">
              <el-icon><Close /></el-icon>
            </button>
          </div>

          <el-scrollbar class="mobile-menu-scroll">
            <el-menu
              router
              :default-active="activePath"
              class="v6-prime-nav mobile-prime-nav"
              unique-opened
              @select="handleMenuSelect"
            >
              <template v-for="item in menuConfig" :key="item.title">
                <el-sub-menu v-if="item.children" :index="item.id">
                  <template #title>
                    <el-icon><component :is="item.icon" /></el-icon>
                    <span>{{ item.title }}</span>
                  </template>
                  <el-menu-item
                    v-for="sub in item.children"
                    :key="sub.path"
                    :index="sub.path"
                  >
                    {{ sub.title }}
                  </el-menu-item>
                </el-sub-menu>
                <el-menu-item v-else :index="item.path">
                  <el-icon><component :is="item.icon" /></el-icon>
                  <span>{{ item.title }}</span>
                </el-menu-item>
              </template>
            </el-menu>
          </el-scrollbar>
        </div>
      </el-drawer>

      <nav class="v6-mobile-tabbar" aria-label="移动端快捷导航">
        <button
          v-for="item in mobileQuickNav"
          :key="item.key"
          type="button"
          class="mobile-tab-item"
          :class="{ active: isQuickNavActive(item) }"
          @click="handleQuickNav(item)"
        >
          <el-icon><component :is="item.icon" /></el-icon>
          <span>{{ item.title }}</span>
        </button>
      </nav>

      <el-container class="v6-master-wrap">
        <!-- 侧边栏 -->
        <el-aside width="280px" class="v6-aside-container">
          <div class="v6-floating-sidebar glass-panel">
            <div class="v6-logo-section">
              <div class="logo-circle shadow-orange">
                <el-image 
                  v-if="storeInfo.logo_url" 
                  :src="getFullUrl(storeInfo.logo_url)" 
                  fit="cover" 
                  class="logo-img"
                />
                <span v-else class="logo-placeholder">✨</span>
              </div>
              <h1 class="v6-brand-name">{{ storeInfo.name || '智策演示店' }}</h1>
            </div>

            <div class="v6-menu-area">
              <el-scrollbar>
                <el-menu 
                  router 
                  :default-active="activePath" 
                  class="v6-prime-nav" 
                  unique-opened
                  @select="handleMenuSelect"
                >
                  <template v-for="item in menuConfig" :key="item.title">
                    <el-sub-menu v-if="item.children" :index="item.id">
                      <template #title>
                        <el-icon><component :is="item.icon" /></el-icon>
                        <span>{{ item.title }}</span>
                      </template>
                      <el-menu-item 
                        v-for="sub in item.children" 
                        :key="sub.path" 
                        :index="sub.path"
                      >
                        {{ sub.title }}
                      </el-menu-item>
                    </el-sub-menu>
                    <el-menu-item v-else :index="item.path">
                      <el-icon><component :is="item.icon" /></el-icon>
                      <span>{{ item.title }}</span>
                    </el-menu-item>
                  </template>
                </el-menu>
              </el-scrollbar>
            </div>

            <!-- 🌟 修正：底部用户信息区不再直接登出，而是显示状态 -->
            <div class="v6-sidebar-footer">
              <el-dropdown trigger="click" @command="handleUserCommand">
                <div class="v6-user-badge clickable">
                  <el-avatar :size="32" src="https://api.dicebear.com/7.x/avataaars/svg?seed=admin" />
                  <div class="info">
                    <span class="nick">{{ userInfo.real_name || '管理员' }}</span>
                    <span class="role">门店管理</span>
                  </div>
                  <el-icon class="u-arrow"><ArrowUp /></el-icon>
                </div>
                <template #dropdown>
                  <el-dropdown-menu>
                    <el-dropdown-item command="profile">个人中心</el-dropdown-item>
                    <el-dropdown-item command="store">门店设置</el-dropdown-item>
                    <el-dropdown-item divided command="logout" style="color: #ff4d4f">退出登录</el-dropdown-item>
                  </el-dropdown-menu>
                </template>
              </el-dropdown>
            </div>
          </div>
        </el-aside>

        <!-- 主内容区 -->
        <el-main class="v6-main-viewport">
          <div class="v6-content-stage">
            <router-view v-slot="{ Component }">
              <transition name="v6-page-slide" mode="out-in">
                <component :is="Component" />
              </transition>
            </router-view>
          </div>
        </el-main>
      </el-container>
    </template>
  </div>
</template>

<script setup>
import { computed, ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import request from './utils/request'
import { 
    Reading, Avatar, Search, ChatLineRound, DataBoard, Collection, ArrowUp, Menu, Close, Calendar, PieChart
} from '@element-plus/icons-vue'

const route = useRoute()
const router = useRouter()

// 🌟 核心：判断当前是否是登录页，避免侧边栏残留
const isLoginPage = computed(() => route.path === '/login')

// 🌟 修正：动态激活路径计算逻辑，支持三级页面高亮
const activePath = computed(() => {
  const path = route.path
  // 1. 如果有配置 meta.activeMenu，则优先使用（最灵活）
  if (route.meta && route.meta.activeMenu) return route.meta.activeMenu
  
  // 2. 自动降级匹配：如果当前路径包含子页面（如 /staff/edit），则返回父级路径 /staff
  // 逻辑：如果是 /xxx/yyy/zzz，尝试返回 /xxx
  const parts = path.split('/')
  if (parts.length > 2) {
    // 特殊处理：如果是在“立体展示”或“课程管理”下的子页面
    const parentPath = `/${parts[1]}`
    return parentPath
  }
  
  return path
})

const userInfo = ref(JSON.parse(localStorage.getItem('v6_user_info') || '{}'))
const storeInfo = ref({ name: '加载中...', logo_url: '' })
const mobileMenuVisible = ref(false)

const menuConfig = [
  { title: '运营概览', path: '/dashboard', icon: DataBoard },
  { title: '统计报表', path: '/reports', icon: PieChart },
  { title: '工作台', path: '/workbench', icon: Collection },
  {
    title: '立体展示', id: 'marketing', icon: ChatLineRound,
    children: [
      { title: '员工管理', path: '/staff' },
      { title: '门店展示', path: '/store-display' },
      { title: '动态与视频', path: '/dynamics' }
    ]
  },
  { 
    title: '课程管理', id: 'edu', icon: Reading,
    children: [
      { title: '课程表', path: '/schedules' },
      { title: '全部课程', path: '/courses' },
      { title: '课程分类', path: '/categories' },
    ]
  },
  {
    title: '会员资产', id: 'member', icon: Avatar,
    children: [
      { title: '会员档案', path: '/members' },
      { title: '协议签署', path: '/member-agreements' },
      { title: '协议模板', path: '/agreement-templates' },
      { title: '持有卡包', path: '/member-cards' },
      { title: '卡项模板', path: '/cards' }
    ]
  },
  { title: '预约查询', path: '/appointment-query', icon: Search },
  
]

const mobileQuickNav = [
  { key: 'workbench', title: '工作台', path: '/workbench', icon: Collection },
  { key: 'booking', title: '预约', path: '/appointment-query', icon: Search },
  { key: 'schedule', title: '排课', path: '/schedules', icon: Calendar },
  { key: 'members', title: '会员', path: '/members', icon: Avatar },
  { key: 'more', title: '更多', action: 'menu', icon: Menu }
]

const getFullUrl = (url) => {
  if (!url) return ''
  if (url.startsWith('http')) return url
  return `${window.location.origin.replace(':5173', ':3000')}${url}`
}

const flatMenuItems = computed(() => {
  return menuConfig.flatMap(item => item.children ? item.children : [item])
})

const currentMenuTitle = computed(() => {
  return flatMenuItems.value.find(item => activePath.value === item.path)?.title || '移动管理后台'
})

const fetchStoreInfo = async () => {
    try {
        const sid = localStorage.getItem('v6_current_store_id') || '1'
        const res = await request.get(`/stores/${sid}`)
        if (res) storeInfo.value = res
    } catch (e) {}
}

const handleUserCommand = (cmd) => {
  if (cmd === 'logout') {
    localStorage.clear()
    router.push('/login')
  } else if (cmd === 'store') {
    router.push('/store-display')
  }
}

const handleMenuSelect = () => {
  mobileMenuVisible.value = false
}

const isQuickNavActive = (item) => {
  if (item.action === 'menu') {
    return !mobileQuickNav.slice(0, -1).some(nav => activePath.value === nav.path)
  }
  return activePath.value === item.path
}

const handleQuickNav = (item) => {
  if (item.action === 'menu') {
    mobileMenuVisible.value = true
    return
  }
  router.push(item.path)
  mobileMenuVisible.value = false
}

onMounted(fetchStoreInfo)
</script>

<style>
:root {
  --v6-primary: #ef8d65;
  --v6-glass: rgba(255, 255, 255, 0.6);
}

body { margin: 0; padding: 0; background: #f9f8f6; font-family: 'PingFang SC', sans-serif; overflow: hidden; }

/* 🌟 登录页沉浸式样式 */
.v6-liquid-root.is-login { background: #fcfaf7; overflow: auto; }

.v6-ambient-bg { position: fixed; inset: 0; z-index: 0; pointer-events: none; background: #fdfaf8; }
.glow-blob { position: absolute; border-radius: 50%; filter: blur(120px); opacity: 0.12; }
.b1 { width: 1000px; height: 1000px; background: radial-gradient(circle, var(--v6-primary) 0%, rgba(239, 141, 101, 0) 70%); top: -300px; left: -200px; }
.b2 { width: 800px; height: 800px; background: radial-gradient(circle, #a29bfe 0%, rgba(162, 155, 254, 0) 70%); bottom: -200px; right: -100px; opacity: 0.08; }
.b3 { width: 600px; height: 600px; background: radial-gradient(circle, #74b9ff 0%, rgba(116, 185, 255, 0) 70%); top: 20%; left: 35%; opacity: 0.04; }

.v6-liquid-root { height: 100vh; width: 100vw; position: relative; z-index: 1; }
.v6-master-wrap { height: 100%; padding: 24px; gap: 24px; display: flex; }
.v6-mobile-topbar { display: none !important; }

.v6-aside-container { background: transparent; overflow: visible; }
.glass-panel {
  height: 100%; background: var(--v6-glass); 
  backdrop-filter: blur(50px) saturate(200%);
  border-radius: 32px; border: 1px solid rgba(255, 255, 255, 0.5);
  display: flex; flex-direction: column; box-shadow: 0 20px 50px rgba(0, 0, 0, 0.02);
  overflow-x: hidden;
}

.v6-logo-section { padding: 50px 24px 30px; text-align: center; }
.logo-circle { width: 72px; height: 72px; border-radius: 50%; margin: 0 auto 16px; background: #fff; display: flex; align-items: center; justify-content: center; overflow: hidden; }
.v6-brand-name { font-size: 22px; font-weight: 900; color: #332D2B; margin: 0; letter-spacing: -1px; }
.v6-menu-area { flex: 1; padding: 0 12px; overflow-x: hidden; }

.v6-prime-nav.el-menu { background: transparent !important; border: none !important; width: 100%; }
.v6-prime-nav .el-menu--inline { background: transparent !important; padding: 0 !important; }
.v6-prime-nav .el-menu-item, 
.v6-prime-nav .el-sub-menu__title {
  background: transparent !important;
  color: #5D5451 !important;
  height: 50px !important;
  line-height: 50px !important;
  border-radius: 16px !important;
  margin: 2px 0 !important;
  font-weight: 600 !important;
  width: calc(100% - 10px);
  transition: all 0.3s cubic-bezier(0.25, 0.8, 0.25, 1) !important;
}

.v6-prime-nav .el-menu-item:hover, 
.v6-prime-nav .el-sub-menu__title:hover {
  background: rgba(255, 255, 255, 0.3) !important;
  transform: translateX(4px);
}

/* 🌟 侧边栏视觉全统一：V6.3 旗舰版导航 */

/* 1. 统一所有顶级项（一级）的外观 */
.v6-prime-nav .el-menu-item, 
.v6-prime-nav .el-sub-menu__title {
  height: 50px !important;
  line-height: 50px !important;
  font-size: 15px !important;
  font-weight: 900 !important;
  color: #332D2B !important;
  padding: 0 20px !important;
  display: flex !important;
  align-items: center !important;
  border-radius: 16px !important;
  margin: 4px 10px !important;
  width: auto !important;
  transition: all 0.3s cubic-bezier(0.25, 0.8, 0.25, 1) !important;
}

/* 2. 统一顶级图标的物理占位（核心修复：防止重叠） */
.v6-prime-nav .el-icon {
  width: 24px !important;
  min-width: 24px !important;
  margin-right: 12px !important;
  font-size: 20px !important;
  text-align: center !important;
  flex-shrink: 0 !important;
}

/* 3. 二级菜单容器风格 */
.v6-prime-nav .el-menu--inline {
  background: rgba(0, 0, 0, 0.02) !important;
  border-radius: 20px;
  margin: 4px 20px !important;
  padding: 6px 0 !important;
}

/* 4. 二级菜单项：极致细节 */
.v6-prime-nav .el-menu--inline .el-menu-item {
  height: 40px !important;
  line-height: 40px !important;
  padding-left: 45px !important; /* 精确缩进 */
  font-size: 13px !important;
  font-weight: 600 !important;
  color: #7D7471 !important;
  margin: 2px 0 !important;
  background: transparent !important;
}

/* 二级项引导点（替代图标） */
.v6-prime-nav .el-menu--inline .el-menu-item::before {
  content: "";
  position: absolute;
  left: 24px;
  top: 50%;
  width: 4px;
  height: 4px;
  background: #C7C1BD;
  border-radius: 50%;
  transform: translateY(-50%);
  transition: all 0.3s;
}

/* 5. 激活态统一 */
/* 一级激活（无子菜单项） */
.v6-prime-nav > .el-menu-item.is-active {
  background: var(--v6-primary) !important;
  color: #ffffff !important;
  box-shadow: 0 10px 20px rgba(239, 141, 101, 0.3) !important;
}
.v6-prime-nav > .el-menu-item.is-active .el-icon { color: #fff !important; }

/* 二级激活 */
.v6-prime-nav .el-menu--inline .el-menu-item.is-active {
  color: var(--v6-primary) !important;
  background: transparent !important;
  transform: translateX(4px);
}
.v6-prime-nav .el-menu--inline .el-menu-item.is-active::before {
  background: var(--v6-primary);
  width: 10px;
  border-radius: 4px;
}

.v6-sidebar-footer { padding: 30px 16px; position: relative; }
.v6-user-badge { 
  padding: 12px; background: rgba(255,255,255,0.6); border-radius: 20px; 
  display: flex; align-items: center; gap: 12px; border: 1px solid rgba(255,255,255,0.8);
  transition: all 0.3s;
}
.v6-user-badge:hover { background: #fff; transform: translateY(-2px); box-shadow: 0 10px 20px rgba(0,0,0,0.05); }
.v6-user-badge .info { flex: 1; display: flex; flex-direction: column; }
.v6-user-badge .nick { font-size: 13px; font-weight: 900; color: #332D2B; }
.v6-user-badge .role { font-size: 11px; color: #B5B0AE; font-weight: bold; }
.v6-user-badge .u-arrow { font-size: 12px; color: #C7C1BD; }

/* 🌟 全局沉浸式重构：去掉“死盒子” */
.v6-main-viewport { 
  padding: 0 !important; 
  flex: 1; 
  height: calc(100vh - 48px); 
  box-sizing: border-box; 
  overflow-x: hidden;
  overflow-y: auto;
  overscroll-behavior: contain;
}

.v6-content-stage { 
  min-height: 100%; 
  width: 100%;
  padding: 0; /* 让页面自己控制 padding */
  overflow: visible; 
  position: relative;
}

/* 🌟 全局滚动条美化：极简、透明、纤细 */
::-webkit-scrollbar { width: 6px; height: 6px; }
::-webkit-scrollbar-track { background: transparent; }
::-webkit-scrollbar-thumb { background: rgba(239, 141, 101, 0.15); border-radius: 10px; }
::-webkit-scrollbar-thumb:hover { background: rgba(239, 141, 101, 0.3); }

.clickable { cursor: pointer; }
.shadow-orange { box-shadow: 0 10px 20px rgba(239, 141, 101, 0.2); }

.v6-page-slide-enter-active { transition: all 0.4s cubic-bezier(0.4, 0, 0.2, 1); }
.v6-page-slide-enter-from { opacity: 0; transform: scale(0.99) translateY(10px); }

.mobile-icon-btn,
.mobile-avatar-btn {
  border: none;
  background: rgba(255,255,255,0.72);
  color: #332D2B;
  border-radius: 16px;
  width: 42px;
  height: 42px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  padding: 0;
}

.mobile-icon-btn .el-icon { font-size: 20px; }
.mobile-avatar-btn { background: transparent; }

.mobile-drawer-shell { height: 100%; display: flex; flex-direction: column; background: #FCFAF7; }
.mobile-drawer-head { display: flex; align-items: center; justify-content: space-between; padding: 22px 18px 16px; }
.drawer-brand { font-size: 20px; font-weight: 900; color: #332D2B; }
.drawer-role { margin-top: 4px; font-size: 12px; font-weight: 700; color: #B5B0AE; }
.mobile-menu-scroll { flex: 1; padding: 0 8px 18px; }
.v6-mobile-drawer .el-drawer__body { padding: 0; background: #FCFAF7; }
.v6-mobile-tabbar { display: none; }

@media (max-width: 768px) {
  html, body, #app {
    min-height: 100%;
    overflow: auto;
  }

  body {
    background: #FCFAF7;
    overflow-x: hidden;
    overflow-y: auto;
  }

  .v6-liquid-root {
    min-height: 100vh;
    height: auto;
    width: 100%;
    background: #FCFAF7;
  }

  .v6-mobile-topbar {
    position: sticky;
    top: 0;
    z-index: 90;
    height: 64px;
    display: flex !important;
    flex-direction: row;
    align-items: center;
    gap: 12px;
    padding: max(10px, env(safe-area-inset-top)) 14px 10px;
    border-radius: 0 0 24px 24px;
    border: none;
    border-bottom: 1px solid rgba(240, 238, 235, 0.9);
    box-shadow: 0 8px 24px rgba(0,0,0,0.04);
    box-sizing: content-box;
    overflow: visible;
  }

  .mobile-brand {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
  }

  .mobile-title {
    font-size: 15px;
    font-weight: 900;
    color: #332D2B;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .mobile-subtitle {
    margin-top: 2px;
    font-size: 11px;
    font-weight: 800;
    color: #EF8D65;
  }

  .v6-master-wrap {
    height: auto;
    min-height: calc(100vh - 84px);
    display: block;
    padding: 12px 12px calc(92px + env(safe-area-inset-bottom));
  }

  .v6-aside-container {
    display: none;
  }

  .v6-main-viewport {
    height: auto;
    min-height: calc(100vh - 96px);
    overflow: visible;
  }

  .v6-content-stage {
    height: auto;
    min-height: calc(100vh - 96px);
    overflow: visible;
  }

  .v6-ambient-bg,
  .glow-blob {
    display: none;
  }

  .v6-prime-nav .el-menu-item,
  .v6-prime-nav .el-sub-menu__title {
    margin: 6px 8px !important;
    height: 48px !important;
    line-height: 48px !important;
    border-radius: 14px !important;
  }

  .mobile-prime-nav .el-menu--inline {
    margin: 2px 16px !important;
  }

  .v6-mobile-drawer {
    border-radius: 0 28px 28px 0 !important;
  }

  .mobile-drawer-shell {
    background: #fff;
  }

  .mobile-drawer-head {
    padding: calc(28px + env(safe-area-inset-top)) 26px 22px;
  }

  .drawer-brand {
    font-size: 24px;
    line-height: 1.2;
    letter-spacing: -0.2px;
  }

  .drawer-role {
    margin-top: 8px;
    font-size: 14px;
    line-height: 1.35;
    color: #A8A19D;
  }

  .mobile-drawer-head .mobile-icon-btn {
    width: 48px;
    height: 48px;
    border-radius: 18px;
    background: #FCFAF7;
  }

  .mobile-drawer-head .mobile-icon-btn .el-icon {
    font-size: 24px;
  }

  .mobile-menu-scroll {
    padding: 18px 16px 26px;
  }

  .mobile-prime-nav.el-menu {
    --el-menu-active-color: var(--v6-primary);
  }

  .mobile-prime-nav .el-menu-item,
  .mobile-prime-nav .el-sub-menu__title {
    height: 58px !important;
    line-height: 58px !important;
    margin: 4px 0 !important;
    padding: 0 18px !important;
    border-radius: 18px !important;
    font-size: 18px !important;
    font-weight: 900 !important;
    color: #332D2B !important;
    letter-spacing: 0 !important;
    transform: none !important;
  }

  .mobile-prime-nav .el-icon {
    width: 28px !important;
    min-width: 28px !important;
    margin-right: 16px !important;
    font-size: 23px !important;
    color: currentColor !important;
  }

  .mobile-prime-nav .el-sub-menu__icon-arrow {
    right: 18px !important;
    margin-right: 0 !important;
    font-size: 17px !important;
  }

  .mobile-prime-nav .el-menu--inline {
    background: transparent !important;
    border-radius: 0 !important;
    margin: 0 0 8px !important;
    padding: 0 0 0 44px !important;
  }

  .mobile-prime-nav .el-menu--inline .el-menu-item {
    position: relative;
    height: 48px !important;
    line-height: 48px !important;
    margin: 4px 0 !important;
    padding: 0 14px 0 18px !important;
    border-radius: 14px !important;
    font-size: 16px !important;
    font-weight: 800 !important;
    color: #8A827E !important;
  }

  .mobile-prime-nav .el-menu--inline .el-menu-item::before {
    left: 2px;
    width: 5px;
    height: 5px;
    background: #D6D0CD;
  }

  .mobile-prime-nav > .el-menu-item.is-active,
  .mobile-prime-nav .el-menu--inline .el-menu-item.is-active {
    background: #FFF1EA !important;
    color: var(--v6-primary) !important;
    box-shadow: none !important;
    transform: none !important;
  }

  .mobile-prime-nav > .el-menu-item.is-active::before,
  .mobile-prime-nav .el-menu--inline .el-menu-item.is-active::before {
    content: "";
    position: absolute;
    left: 0;
    top: 14px;
    bottom: 14px;
    width: 4px;
    height: auto;
    border-radius: 4px;
    background: var(--v6-primary);
    transform: none;
  }

  .mobile-prime-nav .el-sub-menu.is-active > .el-sub-menu__title {
    color: #332D2B !important;
  }

  .v6-mobile-tabbar {
    position: fixed;
    left: 12px;
    right: 12px;
    bottom: max(10px, env(safe-area-inset-bottom));
    z-index: 95;
    height: 66px;
    display: grid;
    grid-template-columns: repeat(5, 1fr);
    align-items: center;
    padding: 6px;
    border-radius: 24px;
    background: rgba(255,255,255,0.96);
    border: 1px solid rgba(240,238,235,0.95);
    box-shadow: 0 16px 40px rgba(0,0,0,0.1);
    backdrop-filter: blur(20px);
  }

  .mobile-tab-item {
    border: none;
    background: transparent;
    color: #8A827E;
    height: 54px;
    border-radius: 18px;
    display: inline-flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 4px;
    font: inherit;
    font-size: 11px;
    font-weight: 900;
    padding: 0;
  }

  .mobile-tab-item .el-icon {
    font-size: 22px;
  }

  .mobile-tab-item.active {
    background: #FFF1EA;
    color: var(--v6-primary);
  }

  .mobile-tab-item:active {
    transform: scale(0.96);
  }
}
</style>
