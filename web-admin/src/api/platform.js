import request from '../utils/request';

/**
 * SaaS 平台总控领域 API (V6 Admin 专项)
 */

// 获取全平台经营大盘 (上帝视角)
export function getDashboardStats() {
  return request({
    url: '/platform/stats/overview',
    method: 'get'
  });
}

// 获取所有入驻申请
export function getApplications() {
  return request({
    url: '/platform/applications',
    method: 'get'
  });
}

// 审批入驻申请
export function approveApplication(id, data) {
  return request({
    url: `/platform/applications/${id}/approve`,
    method: 'post',
    data
  });
}

// 获取全平台门店列表
export function getStores() {
  return request({
    url: '/platform/stores',
    method: 'get'
  });
}
