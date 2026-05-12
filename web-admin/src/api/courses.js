import request from '../utils/request';

/**
 * 课程与分类领域 API (V6 智策版)
 */

// 获取所有课程
export function getCourseList(params) {
  return request({
    url: '/courses',
    method: 'get',
    params
  });
}

// 获取课程详情
export function getCourseDetail(id) {
  return request({
    url: `/courses/detail/${id}`,
    method: 'get'
  });
}

// 获取课程分类
export function getCategories() {
  return request({
    url: '/categories',
    method: 'get'
  });
}

// 新增课程分类
export function addCategory(data) {
  return request({
    url: '/categories',
    method: 'post',
    data
  });
}

// 删除课程分类
export function deleteCategory(id) {
  return request({
    url: `/categories/${id}`,
    method: 'delete'
  });
}
