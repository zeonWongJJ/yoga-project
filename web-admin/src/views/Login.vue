<template>
  <div class="login-container">
    <el-card class="login-card glass">
      <template #header>
        <div class="card-header">
          <span class="title">智策系统 V6</span>
          <el-tag size="small" effect="dark" type="warning">SaaS 总控制台</el-tag>
        </div>
      </template>
      
      <div class="login-intro">
        <p>管理员登录 / Admin Login</p>
      </div>

      <el-form :model="adminForm" label-position="top">
        <el-form-item label="用户名">
          <el-input v-model="adminForm.username" placeholder="请输入管理员账号" prefix-icon="User" />
        </el-form-item>
        <el-form-item label="密码">
          <el-input 
            v-model="adminForm.password" 
            type="password" 
            show-password 
            placeholder="请输入密码" 
            prefix-icon="Lock"
            @keyup.enter="handleLogin"
          />
        </el-form-item>
      </el-form>
      
      <el-button type="primary" class="login-btn" @click="handleLogin" :loading="loading">
        进入智策中心
      </el-button>

      <div class="login-footer">
        <span>TaiTai Light Yoga Management System</span>
      </div>
    </el-card>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue';
import { useRouter, useRoute } from 'vue-router';
import { login } from '../api/auth'; // 🌟 移除了 sendCode
import { ElMessage } from 'element-plus';
import { User, Lock } from '@element-plus/icons-vue';

const router = useRouter();
const route = useRoute();
const loading = ref(false);

const adminForm = reactive({ username: 'admin', password: 'root123' });

const handleLogin = async () => {
  if (!adminForm.username || !adminForm.password) {
    return ElMessage.warning('请输入账号和密码');
  }
  
  loading.value = true;
  try {
    const data = await login(adminForm);
    
    // 存储 SaaS 全局状态
    localStorage.setItem('v6_admin_token', data.token);
    localStorage.setItem('v6_user_info', JSON.stringify(data.user));
    localStorage.setItem('v6_user_perms', JSON.stringify(data.permissions || []));
    localStorage.setItem('v6_my_stores', JSON.stringify(data.stores || []));
    
    // 智能选择初始门店
    const defaultStoreId = data.stores?.find(s => s.is_primary)?.id || data.stores?.[0]?.id || '1';
    localStorage.setItem('v6_current_store_id', String(defaultStoreId));

    ElMessage.success('欢迎回来，' + (data.user.real_name || data.user.username));
    const redirect = route.query.redirect || '/dashboard';
    router.push(redirect);
  } catch (e) {
    // 错误已由 request.js 拦截处理
  } finally {
    loading.value = false;
  }
};
</script>

<style scoped>
.login-container { height: 100vh; display: flex; justify-content: center; align-items: center; background: #fcfaf7; }
.login-card { width: 400px; border-radius: 32px; border: none; padding: 20px; box-shadow: 0 20px 60px rgba(0,0,0,0.05); }
.glass { background: rgba(255, 255, 255, 0.8); backdrop-filter: blur(10px); }
.title { font-size: 22px; font-weight: 900; margin-right: 10px; }
.login-intro { margin-bottom: 30px; color: #999; font-size: 14px; }
.login-btn { width: 100%; margin-top: 20px; height: 50px; border-radius: 15px; font-weight: bold; font-size: 16px; }
.login-footer { margin-top: 40px; text-align: center; color: #ccc; font-size: 12px; }

@media (max-width: 768px) {
  .login-container {
    min-height: 100vh;
    height: auto;
    padding: 24px;
    align-items: center;
    box-sizing: border-box;
  }

  .login-card {
    width: 100%;
    max-width: 420px;
    padding: 10px;
    border-radius: 24px;
  }

  .card-header {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 10px;
  }

  .title {
    font-size: 20px;
  }

  .login-footer {
    margin-top: 28px;
  }
}
</style>
