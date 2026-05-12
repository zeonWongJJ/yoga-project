import request from '../utils/request';

/**
 * 预约与核销 API (V6 智策版)
 */

// 获取预约列表 (带筛选)
export function getBookingList(params) {
  return request({
    url: '/bookings',
    method: 'get',
    params
  });
}

// 确认到店核销
export function checkInBooking(id) {
  return request({
    url: `/bookings/${id}/check-in`,
    method: 'put'
  });
}

// 取消预约
export function cancelBooking(id, data) {
  return request({
    url: `/bookings/${id}/cancel`,
    method: 'put',
    data
  });
}

// 手动创建预约
export function createBooking(data) {
  return request({
    url: '/bookings',
    method: 'post',
    data
  });
}

// 获取某排课下的所有预约 (工作台专用)
export function getBookingsBySchedule(scheduleId) {
  return request({
    url: `/bookings/schedule/${scheduleId}`,
    method: 'get'
  });
}
