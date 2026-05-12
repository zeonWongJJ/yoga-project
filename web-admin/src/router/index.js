import { createRouter, createWebHistory } from 'vue-router'
import { ElMessage } from 'element-plus'

const routes = [
  { path: '/login', component: () => import('../views/Login.vue') },
  { path: '/', redirect: '/dashboard' },
  { path: '/dashboard', component: () => import('../views/Dashboard.vue'), meta: { requiresAuth: true } },
  { path: '/reports', component: () => import('../views/Reports.vue'), meta: { requiresAuth: true } },
  { path: '/reports/:section', component: () => import('../views/Reports.vue'), meta: { requiresAuth: true, activeMenu: '/reports' } },
  { path: '/store-display', component: () => import('../views/StoreDisplay.vue'), meta: { requiresAuth: true } },
  { path: '/stores', component: () => import('../views/Stores.vue'), meta: { requiresAuth: true } },
  { path: '/staff', component: () => import('../views/Staff.vue'), meta: { requiresAuth: true } },
  { path: '/staff/add', component: () => import('../views/StaffEdit.vue'), meta: { requiresAuth: true } },
  { path: '/staff/edit/:id', component: () => import('../views/StaffEdit.vue'), meta: { requiresAuth: true } },
  { path: '/staff/schedule/:id', component: () => import('../views/TeacherSchedule.vue'), meta: { requiresAuth: true } },
  { path: '/categories', component: () => import('../views/Categories.vue'), meta: { requiresAuth: true } },
  { path: '/courses', component: () => import('../views/Courses.vue'), meta: { requiresAuth: true } },
  { path: '/courses/add', component: () => import('../views/CourseEdit.vue'), meta: { requiresAuth: true } },
  { path: '/courses/edit/:id', component: () => import('../views/CourseEdit.vue'), meta: { requiresAuth: true } },
  { path: '/schedules', component: () => import('../views/ScheduleCalendar.vue'), meta: { requiresAuth: true } },
  
  // 会员管理模块
  { path: '/members', component: () => import('../views/Members.vue'), meta: { requiresAuth: true } },
  { path: '/members/add', component: () => import('../views/MemberEdit.vue'), meta: { requiresAuth: true } },
  { path: '/members/edit/:phone', component: () => import('../views/MemberEdit.vue'), meta: { requiresAuth: true } },
  { path: '/members/detail/:phone', component: () => import('../views/MemberDetail.vue'), meta: { requiresAuth: true } },
  { path: '/member-agreements', component: () => import('../views/MemberAgreements.vue'), meta: { requiresAuth: true } },
  { path: '/agreement-templates', component: () => import('../views/AgreementTemplates.vue'), meta: { requiresAuth: true } },
  
  // 访客管理
  { path: '/visitors', component: () => import('../views/Visitors.vue'), meta: { requiresAuth: true } },
  
  // 会员卡设置
  { path: '/cards', component: () => import('../views/Cards.vue'), meta: { requiresAuth: true } },
  { path: '/member-cards', component: () => import('../views/MemberCards.vue'), meta: { requiresAuth: true } },
  { path: '/member-cards/detail/:id', component: () => import('../views/MemberCardDetail.vue'), meta: { requiresAuth: true } },
  { path: '/cards/add', component: () => import('../views/CardTemplateEdit.vue'), meta: { requiresAuth: true } },
  { path: '/cards/edit/:id', component: () => import('../views/CardTemplateEdit.vue'), meta: { requiresAuth: true } },
  
  { path: '/workbench', component: () => import('../views/Workbench.vue'), meta: { requiresAuth: true } },
  { path: '/dynamics', component: () => import('../views/DynamicsList.vue'), meta: { requiresAuth: true } },
  { path: '/dynamics/add', component: () => import('../views/DynamicsEdit.vue'), meta: { requiresAuth: true } },
  { path: '/dynamics/edit/:id', component: () => import('../views/DynamicsEdit.vue'), meta: { requiresAuth: true } },
  
  { path: '/mall', component: () => import('../views/MallManagement.vue'), meta: { requiresAuth: true } },
  { path: '/practice', component: () => import('../views/PracticeManagement.vue'), meta: { requiresAuth: true } },
  { path: '/appointment-query', component: () => import('../views/AppointmentQuery.vue'), meta: { requiresAuth: true } },

  // 🌟 SaaS 平台总后台管理 (Platform Admin)
  { path: '/platform/dashboard', component: () => import('../views/platform/Dashboard.vue'), meta: { requiresAuth: true, requiresPlatform: true } },
  { path: '/platform/applications', component: () => import('../views/platform/Applications.vue'), meta: { requiresAuth: true, requiresPlatform: true } },
  { path: '/platform/stores', component: () => import('../views/platform/Stores.vue'), meta: { requiresAuth: true, requiresPlatform: true } }
]

const router = createRouter({ history: createWebHistory(), routes })

// 🌟 全局路由守卫 (V6 智策认证)
router.beforeEach((to, from, next) => {
  const token = localStorage.getItem('v6_admin_token');
  const userInfo = JSON.parse(localStorage.getItem('v6_user_info') || '{}');
  
  if (to.meta.requiresAuth && !token) {
    // 1. 未登录拦截
    next({ path: '/login', query: { redirect: to.fullPath } });
  } else if (to.meta.requiresPlatform && userInfo.user_type !== 'platform') {
    // 2. 权限拦截：非总部平台人员禁止进入平台管理模块
    ElMessage.error('权限不足，仅限总部管理员访问');
    next({ path: '/dashboard' });
  } else if (to.path === '/login' && token) {
    // 3. 已登录防止回跳登录页
    next({ path: '/' });
  } else {
    next();
  }
});

export default router
