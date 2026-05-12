import request from '../utils/request';

/**
 * 统计与报表领域 API (V6 智策版)
 */

// 1. 获取工作台经营简报 (Workbench 使用)
export function getSummaryStats(params) {
  return request({
    url: '/stats/dashboard-summary', // 🌟 指向原本的核心接口
    method: 'get',
    params
  });
}

// 2. 获取用户习练足迹 (会员详情使用)
export function getUserFootprint(phone) {
  return request({
    url: `/stats/user-footprint/${phone}`,
    method: 'get'
  });
}

// 3. 获取课程预约热力图
export function getCourseHeatmap(params) {
  return request({
    url: '/stats/course-heatmap',
    method: 'get',
    params
  });
}
