import request from '../utils/request';

/**
 * 智策管理端认证 API (V6 Admin 纯净版)
 */

// 管理员账号密码登录
export function login(data) {
  return request({
    url: '/auth/admin/login',
    method: 'post',
    data // { username, password }
  });
}

// 获取管理员个人信息
export function getInfo() {
  return request({
    url: '/auth/admin/me',
    method: 'get'
  });
}

// 注销
export function logout() {
  return Promise.resolve();
}
