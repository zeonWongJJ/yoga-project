import request from '../utils/request';

/**
 * 卡项模板领域 API (V6 智策版)
 */

// 获取所有卡项模板
export function getCardTemplates(params) {
  return request({
    url: '/cards',
    method: 'get',
    params
  });
}

// 获取模板详情
export function getCardTemplateDetail(id) {
  return request({
    url: `/cards/${id}`,
    method: 'get'
  });
}

// 创建卡项
export function createCardTemplate(data) {
  return request({
    url: '/cards',
    method: 'post',
    data
  });
}

// 更新卡项
export function updateCardTemplate(id, data) {
  return request({
    url: `/cards/${id}`,
    method: 'put',
    data
  });
}

// 删除卡项
export function deleteCardTemplate(id) {
  return request({
    url: `/cards/${id}`,
    method: 'delete'
  });
}
