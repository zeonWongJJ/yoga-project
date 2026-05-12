import request from '../utils/request';

/**
 * 员工与老师领域 API (V6 智策版)
 */

// 获取员工列表 (支持老师筛选)
export function getStaffList(params) {
  return request({
    url: '/staff',
    method: 'get',
    params
  });
}

// 获取员工详情
export function getStaffDetail(id) {
  return request({
    url: `/staff/${id}`,
    method: 'get'
  });
}

// 创建员工
export function createStaff(data) {
  return request({
    url: '/staff',
    method: 'post',
    data
  });
}

// 更新员工
export function updateStaff(id, data) {
  return request({
    url: `/staff/${id}`,
    method: 'put',
    data
  });
}

// 删除员工
export function deleteStaff(id) {
  return request({
    url: `/staff/${id}`,
    method: 'delete'
  });
}
