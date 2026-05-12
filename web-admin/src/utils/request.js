import axios from 'axios';
import { ElMessage } from 'element-plus';

const service = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api',
  timeout: 15000
});

// 请求拦截器
service.interceptors.request.use(
  config => {
    // 1. 注入认证 Token
    const token = localStorage.getItem('v6_admin_token');
    if (token) {
      config.headers['Authorization'] = `Bearer ${token}`;
    }

    // 2. 🌟 SaaS 增强：注入当前选中的门店 ID
    const storeId = localStorage.getItem('v6_current_store_id') || '1';
    config.headers['X-Store-Id'] = storeId;

    return config;
  },
  error => Promise.reject(error)
);

// 响应拦截器
service.interceptors.response.use(
  response => {
    const res = response.data;

    // 解包 V6 标准响应结构
    if (res.success === false) {
      const errorMsg = res.message || res.error?.message || '请求失败';
      ElMessage.error(errorMsg);

      // 处理 401
      if (response.status === 401 || res.error?.code === 'UNAUTHORIZED') {
        localStorage.removeItem('v6_admin_token');
        if (!window.location.pathname.includes('/login')) {
            window.location.href = '/login?redirect=' + encodeURIComponent(window.location.pathname);
        }
      }
      return Promise.reject(new Error(errorMsg));
    }
    
    return res.data; // 直接返回业务数据
  },
  error => {
    const status = error.response?.status;
    const msg = error.response?.data?.message || error.message;

    if (status === 401) {
      localStorage.removeItem('v6_admin_token');
      if (!window.location.pathname.includes('/login')) {
        window.location.href = '/login?redirect=' + encodeURIComponent(window.location.pathname);
      }
    } else {
      ElMessage.error(msg || '网络繁忙');
    }
    return Promise.reject(error);
  }
);

export default service;
