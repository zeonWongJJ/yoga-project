import request from '../utils/request';

/**
 * 排课与课表领域 API (V6 智策版)
 */

// 获取排课列表 (支持日期、老师筛选)
export function getScheduleList(params) {
  return request({
    url: '/schedules',
    method: 'get',
    params
  });
}

// 修改/更新排课
export function updateSchedule(id, data) {
  return request({
    url: `/schedules/${id}`,
    method: 'put',
    data
  });
}

// 删除排课
export function deleteSchedule(id) {
  return request({
    url: `/schedules/${id}`,
    method: 'delete'
  });
}

// 快速排课 (创建)
export function createSchedule(data) {
  return request({
    url: '/schedules',
    method: 'post',
    data
  });
}
